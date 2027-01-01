
/////////////////////////////////////
//                                 //
//      input from B x W           //
//                                 //
/////////////////////////////////////


module Barrett_reminder (
  input clk, rst_n,
  input [63:0] x, 
  input [31:0] q,
  input [37:0] mu,
  output reg [31:0] r);
  
  
 // #########################################################      S1
  wire [101:0] x_mu;
  reg  [37:0] q_bar_s1;
  reg  [32:0]  x_s1;       // Only lower 33 bits needed for final subtraction
  reg  [31:0]  q_s1;
  
  
  assign x_mu = x*mu ;
  
  always @(posedge clk or negedge rst_n) begin 
    if (!rst_n) begin 
  	q_bar_s1 <= 0;
  	x_s1 <= 0;
  	q_s1 <= 0;
    end 
    else begin 
    	q_bar_s1 <= x_mu[101:64]; 
    	x_s1     <= x;              // Delay x by 1 cycle
        q_s1     <= q;   
    end
  end  
  
  
//  ##########################################################        S2
  wire [69:0] q_prod_w;             // saving qbar reg bits
  reg  [32:0] q_bar_s2; 
  reg  [32:0]  x_s2;
  reg  [31:0]  q_s2;
  
  assign q_prod_w = q_s1 * q_bar_s1;
  
  always @(posedge clk or negedge rst_n) begin 
    if (!rst_n) begin 
    	q_bar_s2 <= 0;
  	x_s2 <= 0;
  	q_s2 <= 0;
    end 
    else begin   
    	q_bar_s2 <= q_prod_w [32:0];
      	x_s2      <= x_s1;          // Delay x by 2 cycles total
      	q_s2      <= q_s1;        
    end
  end
  
  
  
//  ############################################################         S3
  wire [32:0] r_temp_w;
    assign r_temp_w = x_s2 - q_bar_s2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r <= 32'd0;
        end else begin
            if (r_temp_w >= {1'b0, q_s2})
                r <= r_temp_w - {1'b0, q_s2};
            else
                r <= r_temp_w[31:0];
        end
    end
  endmodule 
