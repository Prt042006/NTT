
module butterfly (
  input [31:0] A,B,
  input [31:0] W,
  input [31:0] Q,
  output[63:0] W_B_out,   // give input to 64bit barrett reduction
  input [31:0] T,         // output of 64bit barrett reduction
  output reg [31:0] top,   
  output[31:0] btm       );
  
  wire [32:0] t1;  
  
assign W_B_out = W * B;  
assign t1 = A + T;
assign btm = (A>=T) ? A - T : A - T + Q;
  

always @(*) begin
   if (t1 >= Q)
      top = t1 - Q;
   else
      top = t1;
end
  
endmodule
    
    
