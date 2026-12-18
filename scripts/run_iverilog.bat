@echo off
iverilog -g2012 -o mips_sim rtl/mips_pipeline.v sim/tb_mips_pipeline.v
if errorlevel 1 exit /b 1
vvp mips_sim
echo Open waveform with: gtkwave mips_pipeline.vcd
