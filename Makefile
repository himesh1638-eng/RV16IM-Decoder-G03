IVERILOG = iverilog
VVP = vvp

.PHONY: test decoder-test disasm-test clean

test: decoder-test disasm-test

decoder-test:
	$(IVERILOG) -g2005 -I. -s tb_decoder -o sim_decoder tb_decoder.v decoder.v
	$(VVP) sim_decoder

disasm-test:
	$(IVERILOG) -g2005 -I. -s tb_rv16_disasm -o sim_disasm tb_rv16_disasm.v rv16_disasm.v decoder.v
	$(VVP) sim_disasm

clean:
	rm -f sim_decoder sim_disasm tb_decoder.vcd tb_rv16_disasm.vcd disasm_roundtrip.s disasm_expected.hex
