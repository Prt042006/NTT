`include "Barrett_reduction_pl.v"        
module test;
  reg [63:0] x;
  reg [31:0] q;
  reg [37:0] mu;
  wire [31:0] r;
  
  reg clk;
  reg rst_n;
  reg [31:0] rep;
  integer i;
  
  Barrett_reminder dut (
    .clk(clk),
    .rst_n(rst_n),
    .x(x),
    .r(r),
    .q(q),
    .mu(mu) );
  initial begin 
  	$fsdbDumpfile("bart_pl_test");
	$fsdbDumpvars(0,test);
  end
  always #5 clk <= ~clk;
  
  initial begin
  clk = 0;
  rst_n = 0;
  x= 0;
  mu=0;
  q= 0;
  repeat(2) @(posedge clk)
  rst_n = 1;
  
  q=$urandom_range(32'hFFFF_FFFF, 32'h0400_0000);
  
  mu=(65'd1 << 64)/q;
    for(i=0;i<=1;i++)
      begin
      	x = {$urandom,$urandom};
   	  	rep = x % q;
      	@(posedge clk)
      	
        if (rep==r) begin
          $display("x= %d , r= %d, r_exp=%d, mu=%d, q=%d ", x,r,rep,mu,q);
          $display("PASSsssssssssssssssssssssssssssssssssssssssssss");
        end
        else begin
          $display("x= %d , r= %d, r_exp=%d, mu=%d, q=%d ", x,r,rep,mu,q);
          $display("failllllllllllllllllllllllllllllllllllllllllllllll");
        end
      end
    #20;
    $finish;
  end
endmodule
