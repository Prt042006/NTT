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
`include "Barrett_reduction.v"
`include "Butterfly.v"
module butterfly_syth_wrap (
	
	output reg [31:0] TOPw,
	output reg [31:0] BTMw,
	
	input  wire        clk,
  	input  wire        rst_n,
	input wire [31:0] A,B,W,Q,
	input wire [37:0] M_U );
	
	reg [31:0] A_reg;
	reg [31:0] B_reg;
	reg [31:0] W_reg;
	reg [31:0] Q_reg;
	reg [37:0] M_U_reg;
	
	wire [63:0] W_B;
	wire [31:0] T_wire;
	
	wire [31:0] A_wire;
	wire [31:0] B_wire;
	wire [31:0] W_wire;
	wire [31:0] Q_wire;
	wire [37:0] M_U_wire;
	wire [31:0] top_wire;
	wire [31:0] btm_wire;
	
butterfly bt (
	.A(A_wire),
	.B(B_wire),
	.W(W_wire),
  	.Q(Q_wire),
  	.W_B_out(W_B),   
  	.T(T_wire),        
  	.top(top_wire),   
  	.btm(btm_wire)    );
  	
 
Barrett_reminder br (
	.x(W_B), 
 	.q(Q_wire),
	.mu(M_U_wire),
	.r(T_wire)     );
	


assign A_wire = A_reg;
assign B_wire = B_reg;
assign W_wire = W_reg;
assign Q_wire = Q_reg;
assign M_U_wire = M_U_reg;
	
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      A_reg  <= 32'd0;
      B_reg  <= 32'd0;
      W_reg <= 32'd0;
      Q_reg <= 32'd0;
      M_U_reg <= 38'd0;
      
    end else begin
      A_reg  <= A;
      B_reg  <= B;
      W_reg <= W;
      Q_reg <= Q;
      M_U_reg <= M_U;
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      TOPw <= 32'd0;
      BTMw <= 32'd0;
    end else begin
      TOPw <= top_wire;
      BTMw <= btm_wire;
    end
end

endmodule
