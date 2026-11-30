`default_nettype none
`timescale 1ns/1ps
`include "rv16_defs.vh"

module tb_decoder;

    reg  [31:0] inst;
    wire [5:0] inst_id;
    wire [3:0] rd;
    wire [3:0] rs1;
    wire [3:0] rs2;
    wire illegal;

    reg [4:0] rd_t, rs1_t, rs2_t;
    reg [31:0] random_word, system_word;
    reg known_opcode;
    integer errors, checks;
    integer i, j;
    reg [5:0] expected_id;

    decoder dut (
        .inst(inst),
        .inst_id(inst_id),
        .rd(rd),
        .rs1(rs1),
        .rs2(rs2),
        .illegal(illegal)
    );

    
    task choose_regs;
        begin
            rd_t  = $random & 32'h0000000F;
            rs1_t = $random & 32'h0000000F;
            rs2_t = $random & 32'h0000000F;
        end
    endtask

    
    task check;
        input [31:0] word;
        input [5:0] expected;
        begin
            inst = word;
            #1;
            checks = checks + 1;

            if (inst_id !== expected ||
                rd !== word[10:7] ||
                rs1 !== word[18:15] ||
                rs2 !== word[23:20] ||
                illegal !== (expected == `I_ILLEGAL)) begin
                $display("FAIL word=%08h expected=%0d got=%0d", word, expected, inst_id);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        inst = 0;
        errors = 0;
        checks = 0;
        $dumpfile("tb_decoder.vcd");
        $dumpvars(0, tb_decoder);

       
        // T03-1: All 53 instructions, using random legal register fields.
        
        $display("T03-1: all 53 legal instructions");

        choose_regs; check({20'h12345, rd_t, `OP_LUI}, `I_LUI);
        choose_regs; check({20'h12345, rd_t, `OP_AUIPC}, `I_AUIPC);
        choose_regs; check({1'b0, 10'b0000000001, 1'b0, 8'b0, rd_t, `OP_JAL}, `I_JAL);
        choose_regs; check({12'h123, rs1_t, 3'b000, rd_t, `OP_JALR}, `I_JALR);

        choose_regs; check({1'b0, 6'b0, rs2_t, rs1_t, 3'b000, 4'b0001, 1'b0, `OP_BRANCH}, `I_BEQ);
        choose_regs; check({1'b0, 6'b0, rs2_t, rs1_t, 3'b001, 4'b0001, 1'b0, `OP_BRANCH}, `I_BNE);
        choose_regs; check({1'b0, 6'b0, rs2_t, rs1_t, 3'b100, 4'b0001, 1'b0, `OP_BRANCH}, `I_BLT);
        choose_regs; check({1'b0, 6'b0, rs2_t, rs1_t, 3'b101, 4'b0001, 1'b0, `OP_BRANCH}, `I_BGE);
        choose_regs; check({1'b0, 6'b0, rs2_t, rs1_t, 3'b110, 4'b0001, 1'b0, `OP_BRANCH}, `I_BLTU);
        choose_regs; check({1'b0, 6'b0, rs2_t, rs1_t, 3'b111, 4'b0001, 1'b0, `OP_BRANCH}, `I_BGEU);

        choose_regs; check({12'h123, rs1_t, 3'b000, rd_t, `OP_LOAD}, `I_LB);
        choose_regs; check({12'h123, rs1_t, 3'b001, rd_t, `OP_LOAD}, `I_LH);
        choose_regs; check({12'h123, rs1_t, 3'b100, rd_t, `OP_LOAD}, `I_LBU);
        choose_regs; check({7'h09, rs2_t, rs1_t, 3'b000, 5'h03, `OP_STORE}, `I_SB);
        choose_regs; check({7'h09, rs2_t, rs1_t, 3'b001, 5'h03, `OP_STORE}, `I_SH);

        choose_regs; check({12'h123, rs1_t, 3'b000, rd_t, `OP_IMM}, `I_ADDI);
        choose_regs; check({12'h123, rs1_t, 3'b010, rd_t, `OP_IMM}, `I_SLTI);
        choose_regs; check({12'h123, rs1_t, 3'b011, rd_t, `OP_IMM}, `I_SLTIU);
        choose_regs; check({12'h123, rs1_t, 3'b100, rd_t, `OP_IMM}, `I_XORI);
        choose_regs; check({12'h123, rs1_t, 3'b110, rd_t, `OP_IMM}, `I_ORI);
        choose_regs; check({12'h123, rs1_t, 3'b111, rd_t, `OP_IMM}, `I_ANDI);
        choose_regs; check({12'h003, rs1_t, 3'b001, rd_t, `OP_IMM}, `I_SLLI);
        choose_regs; check({12'h003, rs1_t, 3'b101, rd_t, `OP_IMM}, `I_SRLI);
        choose_regs; check({12'h403, rs1_t, 3'b101, rd_t, `OP_IMM}, `I_SRAI);

        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b000, rd_t, `OP_OP}, `I_ADD);
        choose_regs; check({7'b0100000, rs2_t, rs1_t, 3'b000, rd_t, `OP_OP}, `I_SUB);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b001, rd_t, `OP_OP}, `I_SLL);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b010, rd_t, `OP_OP}, `I_SLT);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b011, rd_t, `OP_OP}, `I_SLTU);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b100, rd_t, `OP_OP}, `I_XOR);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b101, rd_t, `OP_OP}, `I_SRL);
        choose_regs; check({7'b0100000, rs2_t, rs1_t, 3'b101, rd_t, `OP_OP}, `I_SRA);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b110, rd_t, `OP_OP}, `I_OR);
        choose_regs; check({7'b0000000, rs2_t, rs1_t, 3'b111, rd_t, `OP_OP}, `I_AND);

        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b000, rd_t, `OP_OP}, `I_MUL);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b001, rd_t, `OP_OP}, `I_MULH);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b010, rd_t, `OP_OP}, `I_MULHSU);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b011, rd_t, `OP_OP}, `I_MULHU);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b100, rd_t, `OP_OP}, `I_DIV);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b101, rd_t, `OP_OP}, `I_DIVU);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b110, rd_t, `OP_OP}, `I_REM);
        choose_regs; check({7'b0000001, rs2_t, rs1_t, 3'b111, rd_t, `OP_OP}, `I_REMU);

        check({12'hFFF, 5'h1F, 3'b000, 5'h1F, `OP_FENCE}, `I_FENCE);
        check(`INST_ECALL, `I_ECALL);
        check(`INST_EBREAK, `I_EBREAK);
        check(`INST_MRET, `I_MRET);
        check(`INST_WFI, `I_WFI);

        choose_regs; check({12'h300, rs1_t, 3'b001, rd_t, `OP_SYSTEM}, `I_CSRRW);
        choose_regs; check({12'h300, rs1_t, 3'b010, rd_t, `OP_SYSTEM}, `I_CSRRS);
        choose_regs; check({12'h300, rs1_t, 3'b011, rd_t, `OP_SYSTEM}, `I_CSRRC);
        choose_regs; check({12'h300, 5'h1F, 3'b101, rd_t, `OP_SYSTEM}, `I_CSRRWI);
        choose_regs; check({12'h300, 5'h1F, 3'b110, rd_t, `OP_SYSTEM}, `I_CSRRSI);
        choose_regs; check({12'h300, 5'h1F, 3'b111, rd_t, `OP_SYSTEM}, `I_CSRRCI);

        
        // T03-2: Used register fields with bit 4 set are illegal.
        
        $display("T03-2: register bit-4 checks and unused fields");
        choose_regs;
        check({20'h12345, 1'b1, rd_t[3:0], `OP_LUI}, `I_ILLEGAL); // U: rd
        check({1'b0, 10'b1, 1'b0, 8'b0, 1'b1, rd_t[3:0], `OP_JAL}, `I_ILLEGAL); // J: rd
        check({12'h123, rs1_t, 3'b000, 1'b1, rd_t[3:0], `OP_IMM}, `I_ILLEGAL); // I: rd
        check({12'h123, 1'b1, rs1_t[3:0], 3'b000, rd_t, `OP_IMM}, `I_ILLEGAL); // I: rs1
        check({7'h09, 1'b1, rs2_t[3:0], rs1_t, 3'b000, 5'h03, `OP_STORE}, `I_ILLEGAL); // S: rs2
        check({7'h09, rs2_t, 1'b1, rs1_t[3:0], 3'b000, 5'h03, `OP_STORE}, `I_ILLEGAL); // S: rs1
        check({1'b0, 6'b0, 1'b1, rs2_t[3:0], rs1_t, 3'b000, 4'b0001, 1'b0, `OP_BRANCH}, `I_ILLEGAL); // B: rs2
        check({1'b0, 6'b0, rs2_t, 1'b1, rs1_t[3:0], 3'b000, 4'b0001, 1'b0, `OP_BRANCH}, `I_ILLEGAL); // B: rs1
        check({7'b0000000, rs2_t, rs1_t, 3'b000, 1'b1, rd_t[3:0], `OP_OP}, `I_ILLEGAL); // R: rd
        check({7'b0000000, rs2_t, 1'b1, rs1_t[3:0], 3'b000, rd_t, `OP_OP}, `I_ILLEGAL); // R: rs1
        check({7'b0000000, 1'b1, rs2_t[3:0], rs1_t, 3'b000, rd_t, `OP_OP}, `I_ILLEGAL); // R: rs2
        check({12'h300, rs1_t, 3'b001, 1'b1, rd_t[3:0], `OP_SYSTEM}, `I_ILLEGAL); // CSR reg: rd
        check({12'h300, 1'b1, rs1_t[3:0], 3'b001, rd_t, `OP_SYSTEM}, `I_ILLEGAL); // CSR reg: rs1
        check({12'h300, 5'h1F, 3'b101, 1'b1, rd_t[3:0], `OP_SYSTEM}, `I_ILLEGAL); // CSR imm: rd

        check({12'h010, rs1_t, 3'b000, rd_t, `OP_IMM}, `I_ADDI); // immediate bit 4 is not rs2
        check({12'h300, 5'b10000, 3'b101, rd_t, `OP_SYSTEM}, `I_CSRRWI); // zimm bit 4 may be 1
        check({1'b0, 6'b0, rs2_t, rs1_t, 3'b000, 4'b1000, 1'b0, `OP_BRANCH}, `I_BEQ); // B: rd position is immediate
        check({7'h09, rs2_t, rs1_t, 3'b000, 5'h13, `OP_STORE}, `I_SB); // S: rd position is immediate
        check({12'hFFF, 5'h1F, 3'b000, 5'h1F, `OP_FENCE}, `I_FENCE); // FENCE ignores fields

        
        // T03-3: All 128 opcodes with random remaining bits.
        
        $display("T03-3: all 128 opcodes");
        for (i = 0; i < 128; i = i + 1) begin
            random_word = $random;
            inst = random_word;
            inst[6:0] = i[6:0];
            #1;
            checks = checks + 1;
            if ((^inst_id === 1'bx) || (^rd === 1'bx) ||
                (^rs1 === 1'bx) || (^rs2 === 1'bx) || (illegal === 1'bx)) begin
                $display("FAIL T03-3 opcode=%0d produced X", i);
                errors = errors + 1;
            end
            case (i[6:0])
                `OP_LUI, `OP_AUIPC, `OP_JAL, `OP_JALR, `OP_BRANCH,
                `OP_LOAD, `OP_STORE, `OP_IMM, `OP_OP, `OP_FENCE, `OP_SYSTEM:
                    known_opcode = 1'b1;
                default: known_opcode = 1'b0;
            endcase
            if (!known_opcode && illegal !== 1'b1) begin
                $display("FAIL T03-3 undefined opcode=%0d was not illegal", i);
                errors = errors + 1;
            end
        end

        
        // T03-4: Illegal LOAD, STORE, BRANCH and SYSTEM funct3 values.
        
        $display("T03-4: unused funct3 values and LW/LHU/SW");
        choose_regs;
        for (i = 0; i < 8; i = i + 1) begin
            if (i != 0 && i != 1 && i != 4)
                check({12'h123, rs1_t, i[2:0], rd_t, `OP_LOAD}, `I_ILLEGAL);
            if (i != 0 && i != 1)
                check({7'h09, rs2_t, rs1_t, i[2:0], 5'h03, `OP_STORE}, `I_ILLEGAL);
            if (i == 2 || i == 3)
                check({1'b0, 6'b0, rs2_t, rs1_t, i[2:0], 4'b0001, 1'b0, `OP_BRANCH}, `I_ILLEGAL);
        end
        check({12'h300, rs1_t, 3'b100, rd_t, `OP_SYSTEM}, `I_ILLEGAL); // unused SYSTEM funct3
        for (i = 0; i < 8; i = i + 1)
            if (i != 0 && i != 5)
                check({7'b0100000, rs2_t, rs1_t, i[2:0], rd_t, `OP_OP}, `I_ILLEGAL);

        
        // T03-5: Check every funct7 value for shift-immediates and
     
        
        $display("T03-5: shift-immediate and R-type funct7 checks");

        // Check all 128 funct7 values for SLLI.
        // Only funct7=0000000 with inst[24]=0 is legal.
        for (i = 0; i < 128; i = i + 1) begin
            expected_id = `I_ILLEGAL;
            if (i == 0)
                expected_id = `I_SLLI;
            check({i[6:0], 1'b0, 4'd3, rs1_t, 3'b001, rd_t, `OP_IMM}, expected_id);

            // SRLI and SRAI share funct3=101.
            expected_id = `I_ILLEGAL;
            if (i == 0)
                expected_id = `I_SRLI;
            else if (i == 32)
                expected_id = `I_SRAI;
            check({i[6:0], 1'b0, 4'd3, rs1_t, 3'b101, rd_t, `OP_IMM}, expected_id);
        end

        // inst[24]=1 is illegal for all three shift-immediate forms.
        check({7'b0000000, 1'b1, 4'd3, rs1_t, 3'b001, rd_t, `OP_IMM}, `I_ILLEGAL);
        check({7'b0000000, 1'b1, 4'd3, rs1_t, 3'b101, rd_t, `OP_IMM}, `I_ILLEGAL);
        check({7'b0100000, 1'b1, 4'd3, rs1_t, 3'b101, rd_t, `OP_IMM}, `I_ILLEGAL);

        // Check every possible funct7/funct3 pair for R-type.
        // Legal funct7 values are 0000000, 0100000 and 0000001.
        for (i = 0; i < 128; i = i + 1) begin
            for (j = 0; j < 8; j = j + 1) begin
                expected_id = `I_ILLEGAL;

                case (i[6:0])
                    7'b0000000: begin
                        case (j[2:0])
                            3'b000: expected_id = `I_ADD;
                            3'b001: expected_id = `I_SLL;
                            3'b010: expected_id = `I_SLT;
                            3'b011: expected_id = `I_SLTU;
                            3'b100: expected_id = `I_XOR;
                            3'b101: expected_id = `I_SRL;
                            3'b110: expected_id = `I_OR;
                            3'b111: expected_id = `I_AND;
                        endcase
                    end

                    7'b0100000: begin
                        if (j == 0)
                            expected_id = `I_SUB;
                        else if (j == 5)
                            expected_id = `I_SRA;
                    end

                    7'b0000001: begin
                        case (j[2:0])
                            3'b000: expected_id = `I_MUL;
                            3'b001: expected_id = `I_MULH;
                            3'b010: expected_id = `I_MULHSU;
                            3'b011: expected_id = `I_MULHU;
                            3'b100: expected_id = `I_DIV;
                            3'b101: expected_id = `I_DIVU;
                            3'b110: expected_id = `I_REM;
                            3'b111: expected_id = `I_REMU;
                        endcase
                    end
                endcase

                check({i[6:0], rs2_t, rs1_t, j[2:0], rd_t, `OP_OP}, expected_id);
            end
        end


        // T03-6: Check every one-bit change to the four exact SYSTEM words.
      
        $display("T03-6: one-bit changes to ECALL/EBREAK/MRET/WFI");
        for (j = 0; j < 4; j = j + 1) begin
            case (j)
                0: system_word = `INST_ECALL;
                1: system_word = `INST_EBREAK;
                2: system_word = `INST_MRET;
                default: system_word = `INST_WFI;
            endcase

            for (i = 0; i < 32; i = i + 1) begin
                expected_id = `I_ILLEGAL;

                // Bit 4 changes the word into BEQ.
                if (i == 4)
                    expected_id = `I_BEQ;
                // Bits 12 and 13 change funct3 into CSR register forms.
                else if (i == 12)
                    expected_id = `I_CSRRW;
                else if (i == 13)
                    expected_id = `I_CSRRS;
                // Changing bit 6 changes ECALL/EBREAK into ADD.
                else if ((i == 6) && (j < 2))
                    expected_id = `I_ADD;
                // Changing bit 20 swaps ECALL and EBREAK.
                else if ((i == 20) && (j == 0))
                    expected_id = `I_EBREAK;
                else if ((i == 20) && (j == 1))
                    expected_id = `I_ECALL;

                check(system_word ^ (32'h00000001 << i), expected_id);
            end
        end


        // T03-7: Compressed encodings are illegal.
 
        $display("T03-7: inst[1:0] != 2'b11");
        check(32'h00000000, `I_ILLEGAL);
        check(32'h00000001, `I_ILLEGAL);
        check(32'h00000002, `I_ILLEGAL);

        // T03-8 is intentionally deferred for now.

        $display("Total checks: %0d", checks);
        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);
        $finish;
    end

endmodule

`default_nettype wire
