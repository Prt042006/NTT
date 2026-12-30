`include "Barrett_reduction.v"        
module test;
  reg [63:0] x;
  reg [31:0] q;
  reg [38:0] mu;
  wire [31:0] r;
  
  reg [31:0] rep;
  integer i;
  
  Barrett_reminder dut (
    .x(x),
    .r(r),
    .q(q),
    .mu(mu) );
  
  initial begin 
  q=$urandom_range(32'hFFFF_FFFF, 32'h0400_0000);
  
  mu=(65'd1 << 64)/q;
    for(i=0;i<=1;i++)
      begin
      	x = {$urandom,$urandom};
   	  	rep = x % q;
      	#20;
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
