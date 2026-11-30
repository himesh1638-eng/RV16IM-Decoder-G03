# G03 — T03: RV16I+M Instruction Decoder and Disassembler

**Course:** Digital VLSI Circuits (EE2102H)  
**Group No.:** 03 (G03)  
**Task No.:** 03

**Group members:**

- Himesh Yadav
- Keshav Mali
- Kushal Katekar
- Shivdayal Singh Yadav
- Indrajit Timung

## 1. Files

| File | Description |
|---|---|
| `decoder.v` | Combinational RV16I+M instruction decoder. |
| `rv16_disasm.v` | Simulation-only disassembler; produces a 32-character assembly string. |
| `rv16_defs.vh` | Shared project definitions supplied by the coordinator. |
| `tb_decoder.v` | Self-checking decoder testbench for T03-1 through T03-7. |
| `tb_rv16_disasm.v` | Self-checking disassembler formatting testbench. |
| `Makefile` | Compiles and runs both testbenches using `make test`. |
| `README_G03.md` | Task documentation and verification/synthesis results. |
| `doc/G03_wave.png` | Decoder behavioral simulation waveform. |
| `doc/G03_post_synth_wave.png` | Decoder post-synthesis timing simulation waveform. |
| `doc/G03_disasm_wave.png` | Disassembler simulation waveform. |
| `doc/G03_timing_summary.png` | Final ZCU104 Vivado timing summary screenshot. |
| `doc/G03_utilization.png` | Final ZCU104 Vivado resource utilization screenshot. |
| `doc/G03_asic_layout.png` | Nangate45 ASIC GDS layout screenshot. |

## 2. Ports

### `decoder`

| Port | Direction | Width | Description |
|---|---|---:|---|
| `inst` | Input | 32 | Instruction word. |
| `inst_id` | Output | 6 | Instruction ID (`I_xxx`), or `I_ILLEGAL`. |
| `rd` | Output | 4 | Low four bits of `inst[10:7]`. |
| `rs1` | Output | 4 | Low four bits of `inst[18:15]`. |
| `rs2` | Output | 4 | Low four bits of `inst[23:20]`. |
| `illegal` | Output | 1 | Asserted when `inst_id == I_ILLEGAL`. |

### `rv16_disasm` — simulation only

| Port | Direction | Width | Description |
|---|---|---:|---|
| `inst` | Input | 32 | Instruction word. |
| `pc` | Input | 16 | Instruction address, used to calculate branch/jump targets. |
| `text` | Output | 256 | 32 ASCII characters, left-aligned and padded with spaces. |

## 3. Design

### Decoder

The decoder is purely combinational and supports the 53 instructions in the RV16I+M instruction table. It defaults `inst_id` to `I_ILLEGAL` and assigns a legal instruction ID only when the encoding satisfies the instruction-table constraints. These checks include:

- `inst[1:0] == 2'b11` and the required opcode, `funct3`, and (where specified) `funct7` values.
- Shift-immediate encodings use the exact required `funct7` value and require `inst[24] == 0`.
- ECALL, EBREAK, MRET, and WFI must match their complete 32-bit encodings.
- Every register field used by an instruction must have bit 4 clear. CSR immediate instructions treat `inst[19:15]` as `zimm`, so its bit 4 is allowed to be set. FENCE ignores fields other than its opcode and `funct3`.

The RTL uses shared field extraction (opcode `inst[6:0]`, `funct3` `inst[14:12]`, `funct7` `inst[31:25]`) and shared project constants to keep decoding consistent and avoid duplicated logic. The format check, opcode selection, function-field checks and register legality checks are combinational operations, not clocked pipeline stages.

The `rd`, `rs1`, and `rs2` outputs are always driven from the low four bits of their respective instruction fields, including when a field is unused.

### Disassembler

`rv16_disasm` is intended for simulation and is excluded from synthesis. It uses the decoder's instruction identification to format the supported instructions in the project assembler syntax. Branch and jump operands are displayed as absolute target addresses. Unrecognized words are printed as `.word 0x........`. The output is exactly 32 characters, left-aligned and space-padded.

## 4. Verification

Run both self-checking testbenches from the project directory:

```bash
make test
```

The decoder testbench reported **1,634 checks and PASS**. The disassembler testbench reported **54 checks and PASS**. Both testbenches generate VCD files. The decoder testbench compares instruction IDs, register outputs and the illegal flag against expected values. The disassembler testbench checks assembly formatting, register names, signed offsets, absolute targets, alignment and padding.

| Test ID | What it checks | Result |
|---|---|---|
| T03-1 | All 53 legal instructions with legal register fields; checks `inst_id`, `rd`, `rs1`, `rs2`, and `illegal`. | PASS |
| T03-2 | Used register fields with bit 4 set are rejected; unused fields, CSR `zimm`, and ignored FENCE fields are accepted as specified. | PASS |
| T03-3 | All 128 opcode values; checks that outputs do not contain unknown values and undefined opcodes are illegal. | PASS |
| T03-4 | Illegal LOAD, STORE, BRANCH, and SYSTEM `funct3` combinations, including LW, LHU, and SW encodings. | PASS |
| T03-5 | Shift-immediate legality and all R-type `funct7`/`funct3` combinations. | PASS |
| T03-6 | Single-bit mutations of ECALL, EBREAK, MRET, and WFI. Mutations that overlap another legal instruction in the Section 6.4 table are checked against that legal instruction ID; see Section 6. | PASS with the documented ISA-table interpretation |
| T03-7 | Compressed encodings (`inst[1:0] != 2'b11`) are rejected. | PASS |
| T03-8 | One million random words compared against the external G23 reference-vector file. | NOT RUN — reference vector file was not available. |
| T03-9 | Disassembly formatting for all 53 instructions, plus an unknown-word `.word` case. | PASS — 54 checks |
| T03-9 round-trip | Reassemble disassembled output and compare it with the original instruction words. | NOT RUN — external `rv16as.py` assembler was not available. |

### 4.1 Decoder behavioral simulation

![Decoder behavioral simulation waveform](doc/G03_wave.png)

The waveform shows the instruction input, decoded instruction ID, register outputs, and `illegal` flag.

### 4.2 Decoder post-synthesis timing simulation

![Decoder post-synthesis timing simulation waveform](doc/G03_post_synth_wave.png)

The waveform shows the same decoder signals in the Vivado post-synthesis timing simulation.

### 4.3 Disassembler simulation

![Disassembler simulation waveform](doc/G03_disasm_wave.png)

The screenshot shows `inst`, `pc`, the formatted `text` output, and the testbench counters. At the displayed endpoint, `checks = 0x36` (54) and `errors = 0`.

## 5. FPGA synthesis and timing analysis (ZCU104, 50 MHz)

The final presentation reports the decoder synthesized for the **ZCU104 FPGA** in Vivado. Only `decoder.v` is synthesizable; `rv16_disasm.v` is simulation-only and excluded from FPGA synthesis. The timing requirement is 20 ns (equivalent to a 50 MHz clock period). The decoder itself is purely combinational.

### 5.1 Resource utilization

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| LUT | 68 | 230,400 | 0.03% |
| I/O | 51 | 360 | 14.17% |

![Vivado resource utilization summary](doc/G03_utilization.png)

The decoder uses 68 LUTs for its combinational logic. The final presentation does not report separate FF, LUTRAM, BRAM or DSP utilization counts.

### 5.2 Timing summary

| Timing parameter | Result |
|---|---:|
| Timing requirement | 20.000 ns |
| Worst Negative Slack (WNS) | +16.269 ns |
| Total Negative Slack (TNS) | 0.000 ns |
| Worst Hold Slack (WHS) | +1.116 ns |
| Total Hold Slack (THS) | 0.000 ns |
| Failing setup endpoints | 0 |
| Failing hold endpoints | 0 |
| Total setup endpoints | 19 |
| Total hold endpoints | 19 |

![Vivado design timing summary](doc/G03_timing_summary.png)

All user-specified timing constraints are met in the reported run.

### 5.3 Critical timing path

```text
inst[13] → INBUF → IBUFCTRL → 5 × LUT6 → OBUF → illegal
```

| Critical-path parameter | Result |
|---|---:|
| Data path delay | 3.706 ns |
| Logic delay | 1.955 ns |
| Routing delay | 1.751 ns |
| Logic levels | 8 |

The critical path begins at instruction input `inst[13]` and ends at the `illegal` output. Its reported setup slack is +16.269 ns against the 20 ns requirement. These are the final FPGA figures from the group presentation (slides 9–10), replacing the earlier Basys 3 figures. The presentation does not specify the exact Vivado version, external I/O delays or implementation stage for this final timing report.

## 6. Task-specific items

**T03-6 ambiguity:** The task sheet says every one-bit mutation of ECALL, EBREAK, MRET, and WFI must be illegal. However, certain mutations also encode valid instructions in the Section 6.4 instruction table. The testbench follows the instruction-table legality for those overlapping encodings and expects `I_ILLEGAL` for the remaining mutations.

**Synthesis:** The final ZCU104 run reports 68 LUTs, 8 logic levels on the critical path and a data path delay of 3.706 ns. The RTL is designed to avoid inferred latches.

## 7. Known issues

- T03-8 was not run because the external G23 reference-vector file was unavailable. No claim is made that the million-word reference comparison passed.
- The T03-9 assembler round-trip was not run because the external G23 `rv16as.py` assembler was unavailable. The local disassembler formatting test did pass for all 53 supported instructions and the unknown-word case.
- The presentation lists T03-8 in the verification methodology but does not provide an execution result; the earlier README’s NOT RUN status is therefore retained.
- Member roll numbers were not supplied.

## 8. ASIC physical layout (Nangate45)

![Decoder Nangate45 GDS layout](doc/G03_asic_layout.png)

The supplied GDS layout screenshot shows the `decoder` cell in `decoder_nangate45.gds`, with physical geometry, routing layers and pin labels. This is a separate ASIC implementation, not the FPGA synthesis described in Section 5. The screenshot alone does not establish DRC or timing sign-off.
