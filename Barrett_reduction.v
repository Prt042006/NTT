
/////////////////////////////////////
//                                 //
//      input from B x W           //
//                                 //
/////////////////////////////////////


module Barrett_reminder (
  input [63:0] x, 
  input [31:0] q,
  input [38:0] mu,
  output reg [31:0] r);
  
  reg [102:0] x_mu;
  reg [38:0] q_bar;
  reg [33:0] r_temp;
  reg [32:0] r_sub1;
   
  // N = 512
  // k = 64
  // mod = q
  
  always @(*) begin 
    x_mu = x*mu;
    q_bar = x_mu[102:64]; 
    r_temp = x - (q * q_bar);
    
    
    if (r_temp >= q)
      r_sub1 = r_temp - q;
    else  
      r_sub1 = r_temp;
      
    if (r_sub1 >= q) 
      r = r_sub1 - q;
    else
      r = r_sub1;
      
  end
  
  endmodule 
