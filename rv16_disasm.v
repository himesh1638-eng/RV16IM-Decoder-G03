`default_nettype none
`include "rv16_defs.vh"

// Simulation-only RV16I+M instruction disassembler.
module rv16_disasm (
    input  wire [31:0] inst,
    input  wire [15:0] pc,
    output reg  [255:0] text
);

    // Use the decoder to identify legal instructions.
    wire [5:0] inst_id;
    wire [3:0] rd, rs1, rs2;
    wire illegal;

    decoder u_decoder (
        .inst(inst),
        .inst_id(inst_id),
        .rd(rd),
        .rs1(rs1),
        .rs2(rs2),
        .illegal(illegal)
    );

    reg [287:0] formatted;
    reg [127:0] prefix;
    reg [95:0] csr;
    reg [63:0] suffix;
    reg [15:0] target;
    integer imm_i, imm_s, imm_b, imm_j;

    // Return the name of a CSR listed in Section 9.
    function [95:0] csr_name;
        input [11:0] address;
        begin
            case (address)
                `CSR_MSTATUS:   csr_name = {"mstatus", 40'd0};
                `CSR_MISA:      csr_name = {"misa", 64'd0};
                `CSR_MIE:       csr_name = {"mie", 72'd0};
                `CSR_MTVEC:     csr_name = {"mtvec", 56'd0};
                `CSR_MSCRATCH:  csr_name = {"mscratch", 32'd0};
                `CSR_MEPC:      csr_name = {"mepc", 64'd0};
                `CSR_MCAUSE:    csr_name = {"mcause", 48'd0};
                `CSR_MTVAL:     csr_name = {"mtval", 56'd0};
                `CSR_MIP:       csr_name = {"mip", 72'd0};
                `CSR_MCYCLE:    csr_name = {"mcycle", 48'd0};
                `CSR_MINSTRET:  csr_name = {"minstret", 32'd0};
                `CSR_MCYCLEH:   csr_name = {"mcycleh", 40'd0};
                `CSR_MINSTRETH: csr_name = {"minstreth", 24'd0};
                `CSR_MHARTID:   csr_name = {"mhartid", 40'd0};
                default:        csr_name = 96'd0;
            endcase
        end
    endfunction

    // Remove zero padding between string pieces and pad text on the right.
    // formatted is 36 bytes so separate CSR pieces can be joined safely.
    task put_text;
        input [287:0] source_text;
        integer i, count;
        reg [7:0] ch;
        begin
            text = {32{8'h20}};
            count = 0;
            for (i = 0; i < 36; i = i + 1) begin
                ch = source_text[287-(i*8) -: 8];
                if ((ch != 8'h00) && (count < 32)) begin
                    text[255-(count*8) -: 8] = ch;
                    count = count + 1;
                end
            end
        end
    endtask

    always @* begin
        // Sign-extended immediates from the RV32 instruction formats.
        imm_i = {{20{inst[31]}}, inst[31:20]};
        imm_s = {{20{inst[31]}}, inst[31:25], inst[11:7]};
        imm_b = {{19{inst[31]}}, inst[31], inst[7],
                 inst[30:25], inst[11:8], 1'b0};
        imm_j = {{11{inst[31]}}, inst[31], inst[19:12],
                 inst[20], inst[30:21], 1'b0};

        target = 16'd0;
        formatted = 288'd0;
        prefix = 128'd0;
        csr = csr_name(inst[31:20]);
        suffix = 64'd0;

        if (illegal) begin
            $swrite(formatted, ".word 0x%08h", inst);
        end else begin
            case (inst_id)
                // U-type
                `I_LUI:   $swrite(formatted, "lui x%0d,0x%05h", rd, inst[31:12]);
                `I_AUIPC: $swrite(formatted, "auipc x%0d,0x%05h", rd, inst[31:12]);

                // Jumps and branches use absolute target addresses.
                `I_JAL: begin
                    target = pc + imm_j;
                    $swrite(formatted, "jal x%0d,0x%04h", rd, target);
                end
                `I_JALR: $swrite(formatted, "jalr x%0d,%0d(x%0d)", rd, imm_i, rs1);

                `I_BEQ: begin
                    target = pc + imm_b;
                    $swrite(formatted, "beq x%0d,x%0d,0x%04h", rs1, rs2, target);
                end
                `I_BNE: begin
                    target = pc + imm_b;
                    $swrite(formatted, "bne x%0d,x%0d,0x%04h", rs1, rs2, target);
                end
                `I_BLT: begin
                    target = pc + imm_b;
                    $swrite(formatted, "blt x%0d,x%0d,0x%04h", rs1, rs2, target);
                end
                `I_BGE: begin
                    target = pc + imm_b;
                    $swrite(formatted, "bge x%0d,x%0d,0x%04h", rs1, rs2, target);
                end
                `I_BLTU: begin
                    target = pc + imm_b;
                    $swrite(formatted, "bltu x%0d,x%0d,0x%04h", rs1, rs2, target);
                end
                `I_BGEU: begin
                    target = pc + imm_b;
                    $swrite(formatted, "bgeu x%0d,x%0d,0x%04h", rs1, rs2, target);
                end

                // Loads and stores
                `I_LB:  $swrite(formatted, "lb x%0d,%0d(x%0d)", rd, imm_i, rs1);
                `I_LH:  $swrite(formatted, "lh x%0d,%0d(x%0d)", rd, imm_i, rs1);
                `I_LBU: $swrite(formatted, "lbu x%0d,%0d(x%0d)", rd, imm_i, rs1);
                `I_SB:  $swrite(formatted, "sb x%0d,%0d(x%0d)", rs2, imm_s, rs1);
                `I_SH:  $swrite(formatted, "sh x%0d,%0d(x%0d)", rs2, imm_s, rs1);

                // Immediate arithmetic
                `I_ADDI:  $swrite(formatted, "addi x%0d,x%0d,%0d", rd, rs1, imm_i);
                `I_SLTI:  $swrite(formatted, "slti x%0d,x%0d,%0d", rd, rs1, imm_i);
                `I_SLTIU: $swrite(formatted, "sltiu x%0d,x%0d,%0d", rd, rs1, imm_i);
                `I_XORI:  $swrite(formatted, "xori x%0d,x%0d,%0d", rd, rs1, imm_i);
                `I_ORI:   $swrite(formatted, "ori x%0d,x%0d,%0d", rd, rs1, imm_i);
                `I_ANDI:  $swrite(formatted, "andi x%0d,x%0d,%0d", rd, rs1, imm_i);
                `I_SLLI:  $swrite(formatted, "slli x%0d,x%0d,%0d", rd, rs1, inst[23:20]);
                `I_SRLI:  $swrite(formatted, "srli x%0d,x%0d,%0d", rd, rs1, inst[23:20]);
                `I_SRAI:  $swrite(formatted, "srai x%0d,x%0d,%0d", rd, rs1, inst[23:20]);

                // Register-register arithmetic
                `I_ADD:  $swrite(formatted, "add x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_SUB:  $swrite(formatted, "sub x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_SLL:  $swrite(formatted, "sll x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_SLT:  $swrite(formatted, "slt x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_SLTU: $swrite(formatted, "sltu x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_XOR:  $swrite(formatted, "xor x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_SRL:  $swrite(formatted, "srl x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_SRA:  $swrite(formatted, "sra x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_OR:   $swrite(formatted, "or x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_AND:  $swrite(formatted, "and x%0d,x%0d,x%0d", rd, rs1, rs2);

                // System instructions
                `I_FENCE:  $swrite(formatted, "fence");
                `I_ECALL:  $swrite(formatted, "ecall");
                `I_EBREAK: $swrite(formatted, "ebreak");
                `I_MRET:   $swrite(formatted, "mret");
                `I_WFI:    $swrite(formatted, "wfi");

                // CSR register forms: prefix + CSR name + suffix.
                `I_CSRRW, `I_CSRRS, `I_CSRRC: begin
                    if (csr == 96'd0)
                        $swrite(csr, "0x%03h", inst[31:20]);

                    case (inst_id)
                        `I_CSRRW: $swrite(prefix, "csrrw x%0d,", rd);
                        `I_CSRRS: $swrite(prefix, "csrrs x%0d,", rd);
                        `I_CSRRC: $swrite(prefix, "csrrc x%0d,", rd);
                        default:  prefix = 128'd0;
                    endcase
                    $swrite(suffix, ",x%0d", rs1);
                    formatted = {prefix, csr, suffix};
                end

                // CSR immediate forms
                `I_CSRRWI, `I_CSRRSI, `I_CSRRCI: begin
                    if (csr == 96'd0)
                        $swrite(csr, "0x%03h", inst[31:20]);

                    case (inst_id)
                        `I_CSRRWI: $swrite(prefix, "csrrwi x%0d,", rd);
                        `I_CSRRSI: $swrite(prefix, "csrrsi x%0d,", rd);
                        `I_CSRRCI: $swrite(prefix, "csrrci x%0d,", rd);
                        default:   prefix = 128'd0;
                    endcase
                    $swrite(suffix, ",%0d", inst[19:15]);
                    formatted = {prefix, csr, suffix};
                end

                // M-extension
                `I_MUL:    $swrite(formatted, "mul x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_MULH:   $swrite(formatted, "mulh x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_MULHSU: $swrite(formatted, "mulhsu x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_MULHU:  $swrite(formatted, "mulhu x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_DIV:    $swrite(formatted, "div x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_DIVU:   $swrite(formatted, "divu x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_REM:    $swrite(formatted, "rem x%0d,x%0d,x%0d", rd, rs1, rs2);
                `I_REMU:   $swrite(formatted, "remu x%0d,x%0d,x%0d", rd, rs1, rs2);

                default: $swrite(formatted, ".word 0x%08h", inst);
            endcase
        end

        put_text(formatted);
    end

endmodule

`default_nettype wire
