`timescale 1ns/1ps
module tb_mips_pipeline;
  reg clk=0, reset=1;
  wire [31:0] pc, wb_data;
  wire wb_we; wire [4:0] wb_rd;
  mips_pipeline dut(.clk(clk),.reset(reset),.debug_pc(pc),
    .debug_wb_data(wb_data),.debug_wb_regwrite(wb_we),.debug_wb_rd(wb_rd));
  always #5 clk=~clk;
  initial begin
    $dumpfile("mips_pipeline.vcd");
    $dumpvars(0,tb_mips_pipeline);
    $display("time  PC   WB_WE WB_RD WB_DATA");
    #12 reset=0;
    repeat(22) begin
      @(posedge clk); #1;
      $display("%0t  %h   %b     %0d     %0d",$time,pc,wb_we,wb_rd,wb_data);
    end
    $display("Simulation finished. Expected: r1=5 r2=10 r3=15 r4=10 r5=10 r6=15 r7=11 r8=15");
    $finish;
  end
endmodule
