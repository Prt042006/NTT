`include "Barrett_reduction.v"
`include "Butterfly.v"

module buttery_test;

wire [63:0] W_B;
wire [31:0] T_tb;

wire [31:0] TOP;
wire [31:0] BTM;

reg [31:0] A,B,W,Q_tb;
reg [37:0] M_U;

reg [63:0] exp_T;
reg [63:0] exp_TOP;
reg [63:0] exp_BTM;

integer i;
integer pass_cnt = 0;
integer fail_cnt = 0;

butterfly bt (
	.A(A),
	.B(B),
	.W(W),
  	.Q(Q_tb),
  	.W_B_out(W_B),   
  	.T(T_tb),        
  	.top(TOP),   
  	.btm(BTM)    );
  	
 
Barrett_reminder br (
	.x(W_B), 
 	.q(Q_tb),
	.mu(M_U),
	.r(T_tb)     );
	

initial begin 
	$fsdbDumpfile("buterfly_test");
	$fsdbDumpvars (0,buttery_test);
end

	
initial begin 

	A = 0; B = 0; W = 0;
        Q_tb = 32'h0400_0001;
        M_U  = (65'd1 << 64) / Q_tb;
        #10;
	
	for (i=0;i<=200;i++) begin 
		Q_tb  = $urandom_range(32'hFFFF_FFFF, 32'h0400_0001);	
		M_U = (65'd1 << 64) / Q_tb;
		
		if (i==0) begin 
			A=0;
			B=0;
			W=0;
		end
		else if (i==1) begin
			A=Q_tb-1;
			B=Q_tb-1;
			W=Q_tb-1;
		end
		else begin
			A  = $urandom_range(Q_tb-1, 0);
			B  = $urandom_range(Q_tb-1, 0);
			W  = $urandom_range(Q_tb-1, 0);
		end
	    	#10;


           	 // Golden Reference Calculation (Cooley-Tukey)
            	exp_T   = (64'(W) * 64'(B)) % Q_tb;
            	exp_TOP = (64'(A) + exp_T) % Q_tb;
            	exp_BTM = (64'(A) + 64'(Q_tb) - exp_T) % Q_tb;

            	// Self-Check Comparison
            	if ((T_tb === exp_T[31:0]) && (TOP === exp_TOP[31:0]) && (BTM === exp_BTM[31:0])) begin
              	  	pass_cnt = pass_cnt + 1;
            	end else begin
                	fail_cnt = fail_cnt + 1;
                	$display("[FAIL] Iter %0d | Q=%h A=%h B=%h W=%h", i, Q_tb, A, B, W);
                	$display("       T  : got=%h, exp=%h", T_tb, exp_T[31:0]);
                	$display("       TOP: got=%h, exp=%h", TOP,  exp_TOP[31:0]);
                	$display("       BTM: got=%h, exp=%h", BTM,  exp_BTM[31:0]);
            	end
        end
        
        $display("========================================");
        $display("Simulation Complete: %0d PASSED, %0d FAILED", pass_cnt, fail_cnt);
        $display("========================================");
        $finish;
end

endmodule
        


























	
