// instr_mem.sv
// 256 x 32-bit instruction memory (read-only), implemented as distributed ROM.
// - Asynchronous read (needed so fetch completes within the single cycle).
// - Byte address input (the PC); the word index is addr[9:2].
// - Contents are loaded from INIT_FILE (program.mem produced by the assembler).

module instr_mem #(
    parameter INIT_FILE = ""
) (
    input  logic [31:0] addr,
    output logic [31:0] instr
);

    (* rom_style = "distributed" *) logic [31:0] mem [0:255];

    initial begin
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
        else
            for (int i = 0; i < 256; i++)
                mem[i] = 32'hFC00_0000;   // HALT
    end

    assign instr = mem[addr[9:2]];

endmodule