# Waveform Signal Checklist

Add these signals in GTKWave / ModelSim:
- `clk`, `reset`, `dut.pc`
- `dut.ifid_instr`, `dut.ifid_pc4`
- `dut.idex_rs`, `dut.idex_rt`, `dut.idex_rd`
- `dut.idex_memread`, `dut.idex_regwrite`
- `dut.load_use_stall`, `dut.stall`
- `dut.forward_a`, `dut.forward_b`
- `dut.alu_a`, `dut.alu_b_raw`, `dut.alu_result`
- `dut.exmem_alu`, `dut.exmem_dest`
- `dut.memwb_mem_data`, `dut.memwb_alu`, `dut.memwb_dest`
- `dut.memwb_regwrite`, `dut.wb_data`
- `dut.dmem[0]`

Expected observations:
1. A dependency between consecutive arithmetic instructions is resolved by
   forwarding rather than waiting for register-file writeback.
2. The `lw` followed immediately by an instruction using its destination causes
   one stall cycle.
3. Writeback values eventually match the expected register table in README.
