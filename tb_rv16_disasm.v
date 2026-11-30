`default_nettype none
`timescale 1ns/1ps
`include "rv16_defs.vh"

module tb_rv16_disasm;

    reg  [31:0] inst;
    reg  [15:0] pc;
    wire [255:0] text;

    integer errors;
    integer checks;
    integer asm_file;
    integer expected_file;

    rv16_disasm dut (
        .inst(inst),
        .pc(pc),
        .text(text)
    );

    // Add spaces after an expected string to make it 32 characters.
    function [255:0] pad_text;
        input [255:0] source;
        integer i;
        integer n;
        reg [7:0] ch;
        begin
            pad_text = {32{8'h20}};
            n = 0;
            for (i = 0; i < 32; i = i + 1) begin
                ch = source[255-(i*8) -: 8];
                if ((ch != 8'h00) && (n < 32)) begin
                    pad_text[255-(n*8) -: 8] = ch;
                    n = n + 1;
                end
            end
        end
    endfunction

    // Check the displayed text and save it for the assembler round-trip.
    // PC advances by four because each generated assembly line is one instruction.
    task check;
        input [31:0] word;
        input [255:0] expected;
        reg [255:0] expected_padded;
        begin
            inst = word;
            #1;
            expected_padded = pad_text(expected);

            checks = checks + 1;
            if (text !== expected_padded) begin
                $display("FAIL word=%08h expected='%s' got='%s'", word, expected_padded, text);
                errors = errors + 1;
            end

            if (asm_file != 0)
                $fdisplay(asm_file, "%s", text);
            if (expected_file != 0)
                $fdisplay(expected_file, "%08h", word);

            pc = pc + 16'd4;
        end
    endtask

    initial begin
        inst = 32'd0;
        pc = 16'd0;
        errors = 0;
        checks = 0;

        $dumpfile("tb_rv16_disasm.vcd");
        $dumpvars(0, tb_rv16_disasm);

        asm_file = $fopen("disasm_roundtrip.s", "w");
        expected_file = $fopen("disasm_expected.hex", "w");

        if ((asm_file == 0) || (expected_file == 0)) begin
            $display("FAIL: could not create round-trip files");
            errors = errors + 1;
        end else begin
            $fdisplay(asm_file, ".text");
        end

        $display("T03-9: disassemble all 53 instructions");

        // U-type, jump and branches
        check(32'h000010b7, "lui x1,0x00001");
        check(32'h00001097, "auipc x1,0x00001");
        check(32'h008000ef, "jal x1,0x0010");
        check(32'h005100e7, "jalr x1,5(x2)");
        check(32'h00310463, "beq x2,x3,0x0018");
        check(32'h00311463, "bne x2,x3,0x001c");
        check(32'h00314463, "blt x2,x3,0x0020");
        check(32'h00315463, "bge x2,x3,0x0024");
        check(32'h00316463, "bltu x2,x3,0x0028");
        check(32'h00317463, "bgeu x2,x3,0x002c");

        // Loads and stores
        check(32'h00510083, "lb x1,5(x2)");
        check(32'hffe11083, "lh x1,-2(x2)");
        check(32'h00514083, "lbu x1,5(x2)");
        check(32'h00310323, "sb x3,6(x2)");
        check(32'hfe311f23, "sh x3,-2(x2)");

        // Immediate arithmetic and shifts
        check(32'h00510093, "addi x1,x2,5");
        check(32'h00512093, "slti x1,x2,5");
        check(32'h00513093, "sltiu x1,x2,5");
        check(32'h00514093, "xori x1,x2,5");
        check(32'h00516093, "ori x1,x2,5");
        check(32'h00517093, "andi x1,x2,5");
        check(32'h00311093, "slli x1,x2,3");
        check(32'h40315093, "srai x1,x2,3");
        check(32'h00315093, "srli x1,x2,3");

        // Register-register arithmetic
        check(32'h003100b3, "add x1,x2,x3");
        check(32'h403100b3, "sub x1,x2,x3");
        check(32'h003110b3, "sll x1,x2,x3");
        check(32'h003120b3, "slt x1,x2,x3");
        check(32'h003130b3, "sltu x1,x2,x3");
        check(32'h003140b3, "xor x1,x2,x3");
        check(32'h003150b3, "srl x1,x2,x3");
        check(32'h403150b3, "sra x1,x2,x3");
        check(32'h003160b3, "or x1,x2,x3");
        check(32'h003170b3, "and x1,x2,x3");

        // System and CSR instructions
        check(32'h0000000f, "fence");
        check(32'h00000073, "ecall");
        check(32'h00100073, "ebreak");
        check(32'h30200073, "mret");
        check(32'h10500073, "wfi");
        check(32'h305110f3, "csrrw x1,mtvec,x2");
        check(32'h305120f3, "csrrs x1,mtvec,x2");
        check(32'h305130f3, "csrrc x1,mtvec,x2");
        check(32'h3051d0f3, "csrrwi x1,mtvec,3");
        check(32'h3051e0f3, "csrrsi x1,mtvec,3");
        check(32'h3051f0f3, "csrrci x1,mtvec,3");

        // M-extension
        check(32'h023100b3, "mul x1,x2,x3");
        check(32'h023110b3, "mulh x1,x2,x3");
        check(32'h023120b3, "mulhsu x1,x2,x3");
        check(32'h023130b3, "mulhu x1,x2,x3");
        check(32'h023140b3, "div x1,x2,x3");
        check(32'h023150b3, "divu x1,x2,x3");
        check(32'h023160b3, "rem x1,x2,x3");
        check(32'h023170b3, "remu x1,x2,x3");

        if (asm_file != 0)
            $fclose(asm_file);
        if (expected_file != 0)
            $fclose(expected_file);

        // Extra check: an unknown instruction must be shown as .word.
        inst = 32'hffffffff;
        #1;
        checks = checks + 1;
        if (text !== pad_text(".word 0xffffffff")) begin
            $display("FAIL unknown word: got '%s'", text);
            errors = errors + 1;
        end

        $display("Total checks: %0d", checks);
        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
    end

endmodule

`default_nettype wire
