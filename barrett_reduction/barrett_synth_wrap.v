////////////////////////////////////////////////////////////////////////////////
// Synthesis / STA Wrapper for Barrett_reminder (Barrett_reduction.v)
//
// Registers all inputs and the output so synthesis / STA measures a clean
// register-to-register path:
//   x_reg / q_reg / mu_reg  --->  Barrett_reminder  --->  r_reg
//
// Usage (example):
//   - Read both Barrett_reduction.v and barrett_synth_wrap.v
//   - Set top module: barrett_synth_wrap
//   - Constrain clock: create_clock -name clk -period <T_clk_ns> [get_ports clk]
//   - Check reg-to-reg slack (target <= 0.6–0.7 * T_clk for margin) and area
////////////////////////////////////////////////////////////////////////////////

module barrett_synth_wrap (
  input  wire        clk,
  input  wire        rst_n,
  input  wire [63:0] x,
  input  wire [31:0] q,
  input  wire [37:0] mu,
  output reg  [31:0] r
);

  // Input registers
  reg [63:0] x_reg;
  reg [31:0] q_reg;
  reg [37:0] mu_reg;

  // Combinational DUT output
  wire [31:0] r_comb;

  // Register inputs
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      x_reg  <= 64'd0;
      q_reg  <= 32'd0;
      mu_reg <= 38'd0;
    end else begin
      x_reg  <= x;
      q_reg  <= q;
      mu_reg <= mu;
    end
  end

  // Combinational Barrett reduction DUT
  Barrett_reminder u_dut (
    .x  (x_reg),
    .q  (q_reg),
    .mu (mu_reg),
    .r  (r_comb)
  );

  // Output register
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      r <= 32'd0;
    else
      r <= r_comb;
  end

endmodule
