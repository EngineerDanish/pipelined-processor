// data_mem.sv
// 256 x 32-bit data memory in distributed RAM.
// - Asynchronous read (needed so LOAD completes in a single cycle).
// - Synchronous write on the rising clock edge.
// - Byte address input; the word index is addr[9:2]. addr[1:0] and addr[31:10]
//   are ignored (ISA spec section 2).
// - Contents are loaded from INIT_FILE at configuration and are NOT cleared by reset.

module data_mem #(
    parameter INIT_FILE = ""
) (
    input  logic        clk,
    input  logic        we,
    input  logic [31:0] addr,
    input  logic [31:0] wdata,
    output logic [31:0] rdata
);

    (* ram_style = "distributed" *) logic [31:0] mem [0:255];

    initial begin
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
        else
            for (int i = 0; i < 256; i++)
                mem[i] = 32'd0;
    end

    always_ff @(posedge clk) begin
        if (we)
            mem[addr[9:2]] <= wdata;
    end

    assign rdata = mem[addr[9:2]];

endmodule