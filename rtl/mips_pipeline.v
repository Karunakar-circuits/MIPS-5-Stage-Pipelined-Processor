`timescale 1ns/1ps
// Educational 32-bit, classic 5-stage MIPS-like pipeline.
// Supported: R-type ADD/SUB/AND/OR/SLT, ADDI, LW, SW, BEQ.
// Branch decision is made in EX; taken branches flush IF/ID and ID/EX.
module mips_pipeline(
    input wire clk, input wire reset,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_wb_data,
    output wire debug_wb_regwrite,
    output wire [4:0] debug_wb_rd
);
    reg [31:0] pc;
    reg [31:0] imem [0:63];
    reg [31:0] dmem [0:63];
    integer i;

    initial begin
        for (i=0; i<64; i=i+1) begin imem[i]=32'h00000000; dmem[i]=0; end
        // Program demonstrates forwarding, load-use stall, store and branch.
        imem[0] = 32'h20010005; // addi $1,$0,5
        imem[1] = 32'h2002000A; // addi $2,$0,10
        imem[2] = 32'h00221820; // add  $3,$1,$2
        imem[3] = 32'h00612022; // sub  $4,$3,$1
        imem[4] = 32'hAC040000; // sw   $4,0($0)
        imem[5] = 32'h8C050000; // lw   $5,0($0)
        imem[6] = 32'h00A13020; // add  $6,$5,$1 (load-use hazard)
        imem[7] = 32'h10A60001; // beq  $5,$6,+1 (not taken)
        imem[8] = 32'h20A70001; // addi $7,$5,1
        imem[9] = 32'h00E14025; // or   $8,$7,$1
        imem[10]= 32'h00000000; // nop
    end

    // IF/ID
    reg [31:0] ifid_instr, ifid_pc4;
    // ID/EX
    reg [31:0] idex_pc4, idex_rd1, idex_rd2, idex_imm;
    reg [4:0] idex_rs, idex_rt, idex_rd;
    reg idex_regwrite, idex_memtoreg, idex_memread, idex_memwrite;
    reg idex_branch, idex_alusrc, idex_regdst;
    reg [3:0] idex_alucontrol;
    // EX/MEM
    reg [31:0] exmem_alu, exmem_store_data;
    reg [4:0] exmem_dest;
    reg exmem_regwrite, exmem_memtoreg, exmem_memread, exmem_memwrite;
    // MEM/WB
    reg [31:0] memwb_mem_data, memwb_alu;
    reg [4:0] memwb_dest;
    reg memwb_regwrite, memwb_memtoreg;

    wire [5:0] opcode = ifid_instr[31:26];
    wire [4:0] rs = ifid_instr[25:21], rt = ifid_instr[20:16], rd = ifid_instr[15:11];
    wire [31:0] reg_data1, reg_data2, wb_data;
    reg [31:0] regs [0:31];
    assign wb_data = memwb_memtoreg ? memwb_mem_data : memwb_alu;
    assign debug_pc = pc;
    assign debug_wb_data = wb_data;
    assign debug_wb_regwrite = memwb_regwrite;
    assign debug_wb_rd = memwb_dest;

    assign reg_data1 = (rs==0) ? 0 : regs[rs];
    assign reg_data2 = (rt==0) ? 0 : regs[rt];

    wire [1:0] forward_a, forward_b;
    wire [31:0] alu_a, alu_b_raw, alu_b;
    wire [31:0] alu_result;
    wire zero;
    wire [4:0] ex_dest = idex_regdst ? idex_rd : idex_rt;
    wire branch_taken = idex_branch && zero;
    wire [31:0] branch_target = idex_pc4 + (idex_imm << 2);

    // Decode controls
    reg dec_regwrite, dec_memtoreg, dec_memread, dec_memwrite;
    reg dec_branch, dec_alusrc, dec_regdst;
    reg [3:0] dec_alucontrol;
    always @* begin
        dec_regwrite=0; dec_memtoreg=0; dec_memread=0; dec_memwrite=0;
        dec_branch=0; dec_alusrc=0; dec_regdst=0; dec_alucontrol=4'b0010;
        case(opcode)
          6'b000000: begin
            dec_regwrite=1; dec_regdst=1;
            case(ifid_instr[5:0])
              6'b100000: dec_alucontrol=4'b0010; // ADD
              6'b100010: dec_alucontrol=4'b0110; // SUB
              6'b100100: dec_alucontrol=4'b0000; // AND
              6'b100101: dec_alucontrol=4'b0001; // OR
              6'b101010: dec_alucontrol=4'b0111; // SLT
              default: begin dec_regwrite=0; dec_regdst=0; end
            endcase
          end
          6'b001000: begin dec_regwrite=1; dec_alusrc=1; dec_alucontrol=4'b0010; end // ADDI
          6'b100011: begin dec_regwrite=1; dec_memtoreg=1; dec_memread=1; dec_alusrc=1; dec_alucontrol=4'b0010; end // LW
          6'b101011: begin dec_memwrite=1; dec_alusrc=1; dec_alucontrol=4'b0010; end // SW
          6'b000100: begin dec_branch=1; dec_alucontrol=4'b0110; end // BEQ
          default: begin end
        endcase
    end

    wire load_use_stall = idex_memread &&
                         ((idex_rt == rs) || (idex_rt == rt)) &&
                         (ifid_instr != 0);
    wire stall = load_use_stall;

    // Forwarding: EX/MEM has priority over MEM/WB.
    assign forward_a = (exmem_regwrite && exmem_dest!=0 && exmem_dest==idex_rs) ? 2'b10 :
                       (memwb_regwrite && memwb_dest!=0 && memwb_dest==idex_rs) ? 2'b01 : 2'b00;
    assign forward_b = (exmem_regwrite && exmem_dest!=0 && exmem_dest==idex_rt) ? 2'b10 :
                       (memwb_regwrite && memwb_dest!=0 && memwb_dest==idex_rt) ? 2'b01 : 2'b00;
    assign alu_a = (forward_a==2'b10) ? exmem_alu :
                   (forward_a==2'b01) ? wb_data : idex_rd1;
    assign alu_b_raw = (forward_b==2'b10) ? exmem_alu :
                       (forward_b==2'b01) ? wb_data : idex_rd2;
    assign alu_b = idex_alusrc ? idex_imm : alu_b_raw;

    reg [31:0] alu_tmp;
    assign alu_result = alu_tmp;
    assign zero = (alu_a == alu_b_raw);
    always @* begin
        case(idex_alucontrol)
          4'b0000: alu_tmp = alu_a & alu_b;
          4'b0001: alu_tmp = alu_a | alu_b;
          4'b0110: alu_tmp = alu_a - alu_b_raw;
          4'b0111: alu_tmp = ($signed(alu_a) < $signed(alu_b)) ? 1 : 0;
          default: alu_tmp = alu_a + alu_b;
        endcase
    end

    // Sequential pipeline
    always @(posedge clk) begin
      if (reset) begin
        pc<=0; ifid_instr<=0; ifid_pc4<=0;
        idex_pc4<=0; idex_rd1<=0; idex_rd2<=0; idex_imm<=0;
        idex_rs<=0; idex_rt<=0; idex_rd<=0;
        idex_regwrite<=0; idex_memtoreg<=0; idex_memread<=0; idex_memwrite<=0;
        idex_branch<=0; idex_alusrc<=0; idex_regdst<=0; idex_alucontrol<=0;
        exmem_alu<=0; exmem_store_data<=0; exmem_dest<=0;
        exmem_regwrite<=0; exmem_memtoreg<=0; exmem_memread<=0; exmem_memwrite<=0;
        memwb_mem_data<=0; memwb_alu<=0; memwb_dest<=0; memwb_regwrite<=0; memwb_memtoreg<=0;
        for (i=0;i<32;i=i+1) regs[i]<=0;
      end else begin
        regs[0]<=0;
        if (memwb_regwrite && memwb_dest!=0)
          regs[memwb_dest] <= wb_data;

        // MEM stage
        if (exmem_memwrite) dmem[exmem_alu[7:2]] <= exmem_store_data;
        memwb_mem_data <= exmem_memread ? dmem[exmem_alu[7:2]] : 0;
        memwb_alu <= exmem_alu; memwb_dest <= exmem_dest;
        memwb_regwrite <= exmem_regwrite; memwb_memtoreg <= exmem_memtoreg;

        // EX stage
        exmem_alu <= alu_result;
        exmem_store_data <= alu_b_raw;
        exmem_dest <= ex_dest;
        exmem_regwrite <= idex_regwrite; exmem_memtoreg <= idex_memtoreg;
        exmem_memread <= idex_memread; exmem_memwrite <= idex_memwrite;

        // ID stage: inject bubble on load-use stall or taken branch.
        if (branch_taken || stall) begin
          idex_regwrite<=0; idex_memtoreg<=0; idex_memread<=0; idex_memwrite<=0;
          idex_branch<=0; idex_alusrc<=0; idex_regdst<=0; idex_alucontrol<=0;
          idex_rd1<=0; idex_rd2<=0; idex_imm<=0; idex_rs<=0; idex_rt<=0; idex_rd<=0;
          idex_pc4<=0;
        end else begin
          idex_pc4<=ifid_pc4; idex_rd1<=reg_data1; idex_rd2<=reg_data2;
          idex_imm<={{16{ifid_instr[15]}},ifid_instr[15:0]};
          idex_rs<=rs; idex_rt<=rt; idex_rd<=rd;
          idex_regwrite<=dec_regwrite; idex_memtoreg<=dec_memtoreg;
          idex_memread<=dec_memread; idex_memwrite<=dec_memwrite;
          idex_branch<=dec_branch; idex_alusrc<=dec_alusrc;
          idex_regdst<=dec_regdst; idex_alucontrol<=dec_alucontrol;
        end

        // IF stage: hold PC and IF/ID during stall; flush on taken branch.
        if (branch_taken) begin
          pc<=branch_target; ifid_instr<=0; ifid_pc4<=0;
        end else if (!stall) begin
          ifid_instr<=imem[pc[7:2]];
          ifid_pc4<=pc+4;
          pc<=pc+4;
        end
      end
    end
endmodule
