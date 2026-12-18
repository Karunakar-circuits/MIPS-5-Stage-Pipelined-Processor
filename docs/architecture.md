# Architecture and Design Notes

## Datapath stages
1. **IF — Instruction Fetch:** reads `imem[PC]`, computes `PC+4`.
2. **ID — Instruction Decode/Register Read:** decodes opcode/function and reads `rs`/`rt`.
3. **EX — Execute:** performs ALU operation, selects destination register, calculates BEQ target.
4. **MEM — Memory Access:** performs data-memory read or write for `lw`/`sw`.
5. **WB — Write Back:** selects ALU or loaded data and writes the destination register.

## Pipeline registers
| Register | Main contents |
|---|---|
| IF/ID | fetched instruction, PC+4 |
| ID/EX | operands, sign-extended immediate, register IDs, controls |
| EX/MEM | ALU result, store data, destination, memory/writeback controls |
| MEM/WB | memory data, ALU result, destination, writeback controls |

## Data hazards
### Forwarding
The forwarding unit compares the source registers in ID/EX against destination
registers in EX/MEM and MEM/WB. EX/MEM has priority because it contains the
newer result. The ALU input mux selects:
- `00`: value read from register file
- `10`: EX/MEM result
- `01`: MEM/WB writeback value

### Load-use interlock
When ID/EX is a load and its target register matches a source register of the
instruction in IF/ID, the PC and IF/ID register are held and a bubble is inserted
into ID/EX for one cycle. The dependent instruction then proceeds using the
loaded value from MEM/WB forwarding.

## Control hazards
BEQ compares operands in EX. When taken, the PC is redirected to
`ID/EX.PC+4 + (sign_extended_immediate << 2)`, and younger instructions are
flushed from IF/ID and ID/EX.

## Timing overview
Each instruction advances one stage per clock in the absence of stalls. A
load-use dependency adds one bubble. A taken branch flushes younger instructions.
