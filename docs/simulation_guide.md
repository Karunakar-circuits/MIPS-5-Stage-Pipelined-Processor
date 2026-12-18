# Simulation Guide

## Icarus Verilog
1. Install Icarus Verilog and GTKWave.
2. Open a terminal in the project root.
3. Compile:
   `iverilog -g2012 -o mips_sim rtl/mips_pipeline.v sim/tb_mips_pipeline.v`
4. Run:
   `vvp mips_sim`
5. Open waveform:
   `gtkwave mips_pipeline.vcd`

## ModelSim / Questa
```tcl
vlog rtl/mips_pipeline.v sim/tb_mips_pipeline.v
vsim -voptargs=+acc work.tb_mips_pipeline
add wave -r /*
run -all
```

## What to capture for the report
- Full waveform showing PC and the four pipeline register groups.
- Forwarding select signals `forward_a` and `forward_b`.
- `load_use_stall` / `stall` during the `lw` → dependent `add`.
- Writeback enable, destination and data.
- Console output showing the writeback trace.

Take screenshots directly from your simulator after running the design; do not
present illustrative screenshots as actual tool output.
