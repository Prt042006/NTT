
/////////////////////////////////////
//                                 //
//      input from B x W           //
//                                 //
/////////////////////////////////////


module Barrett_reminder (
  input [63:0] x, 
  input [31:0] q,
  input [37:0] mu,
  output reg [31:0] r);
  
  reg [101:0] x_mu;
  reg [37:0] q_bar;
  reg [32:0] r_temp;
   
  // N = 512
  // k = 64
  // mod = q
  
  always @(*) begin 
    x_mu = x*mu;
    q_bar = x_mu[101:64]; 
    r_temp = x - (q * q_bar);
    
    
    if (r_temp >= q)
      r = r_temp - q;
    else  
      r = r_temp;
      
  end
  
  endmodule 
