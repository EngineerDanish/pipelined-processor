# timing.xdc
# Single-cycle CPU, Step 10 synthesis/timing only (no pin constraints, board deferred)
# Relaxed 100 ns target; Fmax = 1 / (T - WNS)

create_clock -name clk -period 100.000 [get_ports clk]
