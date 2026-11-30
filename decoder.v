`default_nettype none
`include "rv16_defs.vh"
module decoder (
    input  wire [31:0] inst,
    output reg  [5:0] inst_id,
    output wire [3:0] rd,
    output wire [3:0] rs1,
    output wire [3:0] rs2,
    output wire illegal
);

    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;

    wire rd_valid;
    wire rs1_valid;
    wire rs2_valid;

    assign opcode = inst[6:0];
    assign funct3 = inst[14:12];
    assign funct7 = inst[31:25];

    // Always extract these fields, even when an instruction
    // does not use the corresponding register.
    assign rd  = inst[10:7];
    assign rs1 = inst[18:15];
    assign rs2 = inst[23:20];

    // RV16 has registers x0 through x15.
    // Check these signals only when the field is a register.
    assign rd_valid  = ~inst[11];
    assign rs1_valid = ~inst[19];
    assign rs2_valid = ~inst[24];

    assign illegal = (inst_id == `I_ILLEGAL);

    always @(*) begin

        // Default for every unrecognized or invalid encoding.
        inst_id = `I_ILLEGAL;

        if (inst[1:0] == 2'b11) begin

            case (opcode)

                // U-type
                
                `OP_LUI: begin
                    if (rd_valid)
                        inst_id = `I_LUI;
                end

                `OP_AUIPC: begin
                    if (rd_valid)
                        inst_id = `I_AUIPC;
                end

                
                // J-type
                
                `OP_JAL: begin
                    if (rd_valid)
                        inst_id = `I_JAL;
                end

                
                // JALR
                
                `OP_JALR: begin
                    if (rd_valid && rs1_valid &&
                        funct3 == 3'b000)
                        inst_id = `I_JALR;
                end

                
                // B-type: rs1 and rs2 are used; rd is not.
                
                `OP_BRANCH: begin
                    if (rs1_valid && rs2_valid) begin
                        case (funct3)
                            3'b000: inst_id = `I_BEQ;
                            3'b001: inst_id = `I_BNE;
                            3'b100: inst_id = `I_BLT;
                            3'b101: inst_id = `I_BGE;
                            3'b110: inst_id = `I_BLTU;
                            3'b111: inst_id = `I_BGEU;
                            default: inst_id = `I_ILLEGAL;
                        endcase
                    end
                end

                
                // Loads: rd and rs1 are used.
                
                `OP_LOAD: begin
                    if (rd_valid && rs1_valid) begin
                        case (funct3)
                            3'b000: inst_id = `I_LB;
                            3'b001: inst_id = `I_LH;
                            3'b100: inst_id = `I_LBU;
                            default: inst_id = `I_ILLEGAL;
                        endcase
                    end
                end

                
                // Stores: rs1 and rs2 are used; rd is not.
                
                `OP_STORE: begin
                    if (rs1_valid && rs2_valid) begin
                        case (funct3)
                            3'b000: inst_id = `I_SB;
                            3'b001: inst_id = `I_SH;
                            default: inst_id = `I_ILLEGAL;
                        endcase
                    end
                end

                
                // I-type arithmetic and shifts
                
                `OP_IMM: begin
                    if (rd_valid && rs1_valid) begin
                        case (funct3)

                            3'b000: inst_id = `I_ADDI;
                            3'b010: inst_id = `I_SLTI;
                            3'b011: inst_id = `I_SLTIU;
                            3'b100: inst_id = `I_XORI;
                            3'b110: inst_id = `I_ORI;
                            3'b111: inst_id = `I_ANDI;

                            // RV16 shift amount must be 0-15.
                            3'b001: begin
                                if (funct7 == 7'b0000000 &&
                                    inst[24] == 1'b0)
                                    inst_id = `I_SLLI;
                            end

                            3'b101: begin
                                if (inst[24] == 1'b0) begin
                                    case (funct7)
                                        7'b0000000:
                                            inst_id = `I_SRLI;
                                        7'b0100000:
                                            inst_id = `I_SRAI;
                                        default:
                                            inst_id = `I_ILLEGAL;
                                    endcase
                                end
                            end

                            default: inst_id = `I_ILLEGAL;
                        endcase
                    end
                end

                
                // R-type arithmetic and M extension
                
                `OP_OP: begin
                    if (rd_valid && rs1_valid && rs2_valid) begin
                        case (funct7)

                            7'b0000000: begin
                                case (funct3)
                                    3'b000: inst_id = `I_ADD;
                                    3'b001: inst_id = `I_SLL;
                                    3'b010: inst_id = `I_SLT;
                                    3'b011: inst_id = `I_SLTU;
                                    3'b100: inst_id = `I_XOR;
                                    3'b101: inst_id = `I_SRL;
                                    3'b110: inst_id = `I_OR;
                                    3'b111: inst_id = `I_AND;
                                    default: inst_id = `I_ILLEGAL;
                                endcase
                            end

                            7'b0100000: begin
                                case (funct3)
                                    3'b000: inst_id = `I_SUB;
                                    3'b101: inst_id = `I_SRA;
                                    default: inst_id = `I_ILLEGAL;
                                endcase
                            end

                            7'b0000001: begin
                                case (funct3)
                                    3'b000: inst_id = `I_MUL;
                                    3'b001: inst_id = `I_MULH;
                                    3'b010: inst_id = `I_MULHSU;
                                    3'b011: inst_id = `I_MULHU;
                                    3'b100: inst_id = `I_DIV;
                                    3'b101: inst_id = `I_DIVU;
                                    3'b110: inst_id = `I_REM;
                                    3'b111: inst_id = `I_REMU;
                                    default: inst_id = `I_ILLEGAL;
                                endcase
                            end

                            default: inst_id = `I_ILLEGAL;
                        endcase
                    end
                end

                
                // FENCE: ignore all fields except
                // opcode and funct3.
                
                `OP_FENCE: begin
                    if (funct3 == 3'b000)
                        inst_id = `I_FENCE;
                end

                
                // SYSTEM and CSR instructions
                
                `OP_SYSTEM: begin
                    case (funct3)

                        // These must match the full word.
                        3'b000: begin
                            case (inst)
                                `INST_ECALL:
                                    inst_id = `I_ECALL;
                                `INST_EBREAK:
                                    inst_id = `I_EBREAK;
                                `INST_MRET:
                                    inst_id = `I_MRET;
                                `INST_WFI:
                                    inst_id = `I_WFI;
                                default:
                                    inst_id = `I_ILLEGAL;
                            endcase
                        end

                        // Register CSR forms use rd and rs1.
                        3'b001: begin
                            if (rd_valid && rs1_valid)
                                inst_id = `I_CSRRW;
                        end

                        3'b010: begin
                            if (rd_valid && rs1_valid)
                                inst_id = `I_CSRRS;
                        end

                        3'b011: begin
                            if (rd_valid && rs1_valid)
                                inst_id = `I_CSRRC;
                        end

                        // Immediate CSR forms use rd.
                        // inst[19:15] is zimm, not rs1;
                        // therefore inst[19] may be 1.
                        3'b101: begin
                            if (rd_valid)
                                inst_id = `I_CSRRWI;
                        end

                        3'b110: begin
                            if (rd_valid)
                                inst_id = `I_CSRRSI;
                        end

                        3'b111: begin
                            if (rd_valid)
                                inst_id = `I_CSRRCI;
                        end

                        default: inst_id = `I_ILLEGAL;
                    endcase
                end

                default: inst_id = `I_ILLEGAL;

            endcase
        end
    end

endmodule

`default_nettype wire
