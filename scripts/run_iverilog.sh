#!/bin/sh
set -e
iverilog -g2012 -o mips_sim rtl/mips_pipeline.v sim/tb_mips_pipeline.v
vvp mips_sim
echo "Open waveform with: gtkwave mips_pipeline.vcd"
