# 5-Stage Pipelined MIPS Processor (Verilog)

A synthesizable educational 32-bit MIPS-like processor demonstrating the classic
**IF → ID → EX → MEM → WB** pipeline, load-use hazard detection, forwarding,
and branch flushing.

## Features
- 32-bit datapath and 32 general-purpose registers (`$0` hardwired to zero).
- Five pipeline stages with IF/ID, ID/EX, EX/MEM and MEM/WB registers.
- Forwarding from EX/MEM and MEM/WB to the EX stage.
- One-cycle stall for a load-use dependency.
- BEQ branch decision in EX with wrong-path instruction flushing.
- Instruction and data memories initialized for the demonstration program.
- Testbench writes `mips_pipeline.vcd` for GTKWave.

## Supported instruction subset
| Instruction | Function |
|---|---|
| `add rd,rs,rt` | R-type addition |
| `sub rd,rs,rt` | R-type subtraction |
| `and`, `or`, `slt` | R-type logical/compare |
| `addi rt,rs,imm` | Add immediate |
| `lw rt,offset(rs)` | Load word |
| `sw rt,offset(rs)` | Store word |
| `beq rs,rt,offset` | Branch if equal |

This is a teaching core, not a complete MIPS ISA implementation. No exceptions,
interrupts, byte/halfword operations, jump instruction, cache, or memory bus.

## Project structure
- `rtl/mips_pipeline.v` — processor RTL (datapath, decode, hazard and forwarding logic).
- `sim/tb_mips_pipeline.v` — self-check/trace testbench and VCD dump.
- `docs/architecture.md` — pipeline and hazard explanation.
- `docs/instruction_program.md` — demonstration program and expected register values.
- `docs/simulation_guide.md` — run instructions for Icarus Verilog and ModelSim.
- `docs/waveform_signals.md` — signals to inspect in GTKWave.
- `scripts/run_iverilog.sh` — Linux/macOS simulation helper.
- `scripts/run_iverilog.bat` — Windows simulation helper.

## Run simulation

### Icarus Verilog (Windows PowerShell / CMD)
Install Icarus Verilog and GTKWave, then from the project root:

```bat
scripts\run_iverilog.bat
```

Or manually:
```bash
iverilog -g2012 -o mips_sim rtl/mips_pipeline.v sim/tb_mips_pipeline.v
vvp mips_sim
gtkwave mips_pipeline.vcd
```

### Linux / macOS
```bash
chmod +x scripts/run_iverilog.sh
./scripts/run_iverilog.sh
```

### ModelSim / Questa
Create a project, add `rtl/mips_pipeline.v` and `sim/tb_mips_pipeline.v`,
compile, then run:
```tcl
vlog rtl/mips_pipeline.v sim/tb_mips_pipeline.v
vsim -voptargs=+acc work.tb_mips_pipeline
run -all
```

## Expected demonstration results
After the program retires, the intended register values are:
- `$1 = 5`, `$2 = 10`, `$3 = 15`, `$4 = 10`
- `$5 = 10`, `$6 = 15`, `$7 = 11`, `$8 = 15`
- Data memory word 0 contains `10`.

The testbench prints a writeback trace and produces a VCD file. Use the waveform
guide to inspect the stall and forwarding paths. The program includes a load-use
dependency (`lw $5` followed by `add $6,$5,$1`) to exercise the interlock.

## Notes / limitations
The code uses a compact educational implementation and a fixed demonstration
instruction image. For a lab submission, include screenshots from your own
simulator run. Verify synthesis and timing in the target FPGA/ASIC toolchain
before hardware use.
