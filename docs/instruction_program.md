# Demonstration Instruction Program

The instruction ROM is initialized in `rtl/mips_pipeline.v`.

| Address | Assembly | Purpose |
|---:|---|---|
| 0x00 | `addi $1,$0,5` | Initialize register 1 |
| 0x04 | `addi $2,$0,10` | Initialize register 2 |
| 0x08 | `add $3,$1,$2` | ALU forwarding demonstration |
| 0x0C | `sub $4,$3,$1` | Dependent ALU operation |
| 0x10 | `sw $4,0($0)` | Store value 10 |
| 0x14 | `lw $5,0($0)` | Load value 10 |
| 0x18 | `add $6,$5,$1` | Load-use hazard; one stall |
| 0x1C | `beq $5,$6,1` | Not taken (10 != 15) |
| 0x20 | `addi $7,$5,1` | Compute 11 |
| 0x24 | `or $8,$7,$1` | Compute 15 |

Expected final state: `$1=5`, `$2=10`, `$3=15`, `$4=10`, `$5=10`,
`$6=15`, `$7=11`, `$8=15`, and `dmem[0]=10`.

The program is intended to make forwarding and the load-use interlock observable.
The branch instruction is included to exercise BEQ decode/compare logic; this
particular branch is not taken.
