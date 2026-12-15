// divider_iter.sv
// Iterative 32-bit signed divider (restoring division, one quotient bit per cycle).
// Quotient is rounded toward zero; the remainder is discarded.
// Latency: start is seen in cycle 0, 32 RUN cycles, 1 FINISH cycle;
// quotient is valid and done = 1 in cycle 34.
// Special cases from the ISA spec are detected directly:
//   divisor = 0      -> 0xFFFFFFFF
//   0x80000000 / -1  -> 0x80000000

module divider_iter (
    input  logic        clk,
    input  logic        rst,
    input  logic        start,      // one-cycle pulse, only accepted when idle
    input  logic [31:0] dividend,
    input  logic [31:0] divisor,
    output logic        busy,       // high from the cycle after start until done
    output logic        done,       // one-cycle pulse, quotient valid
    output logic [31:0] quotient
);

    typedef enum logic [1:0] {IDLE, RUN, FINISH} state_t;
    state_t state;

    logic [31:0] q;           // dividend bits shift out, quotient bits shift in
    logic [31:0] b_mag;       // divisor magnitude
    logic [32:0] rem;         // partial remainder
    logic [5:0]  count;
    logic        negate, div_zero, overflow;

    logic [32:0] rem_shift, diff;
    assign rem_shift = {rem[31:0], q[31]};
    assign diff      = rem_shift - {1'b0, b_mag};   // diff[32] = 1 means rem_shift < b_mag

    always_ff @(posedge clk) begin
        if (rst) begin
            state    <= IDLE;
            done     <= 1'b0;
            quotient <= 32'd0;
        end else begin
            done <= 1'b0;
            case (state)
                IDLE: if (start) begin
                    q        <= dividend[31] ? (~dividend + 32'd1) : dividend;
                    b_mag    <= divisor[31]  ? (~divisor  + 32'd1) : divisor;
                    negate   <= dividend[31] ^ divisor[31];
                    div_zero <= (divisor == 32'd0);
                    overflow <= (dividend == 32'h8000_0000) && (divisor == 32'hFFFF_FFFF);
                    rem      <= 33'd0;
                    count    <= 6'd32;
                    state    <= RUN;
                end

                RUN: begin
                    if (!diff[32]) begin
                        rem <= diff;
                        q   <= {q[30:0], 1'b1};
                    end else begin
                        rem <= rem_shift;
                        q   <= {q[30:0], 1'b0};
                    end
                    count <= count - 6'd1;
                    if (count == 6'd1)
                        state <= FINISH;
                end

                FINISH: begin
                    if (div_zero)
                        quotient <= 32'hFFFF_FFFF;
                    else if (overflow)
                        quotient <= 32'h8000_0000;
                    else if (negate)
                        quotient <= ~q + 32'd1;
                    else
                        quotient <= q;
                    done  <= 1'b1;
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

    assign busy = (state != IDLE);

endmodule
