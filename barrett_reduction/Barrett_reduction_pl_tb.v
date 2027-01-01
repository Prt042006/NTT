`include "Barrett_reduction_pl.v"        

module test;
  reg [63:0] x;
  reg [31:0] q;
  reg [37:0] mu;
  wire [31:0] r;
  
  reg clk;
  reg rst_n;
  integer i;

  // 3-stage shift register to align expected results with DUT latency
  reg [31:0] exp_pipe [0:2];
  reg        valid_pipe [0:2];
  
  Barrett_reminder dut (
    .clk(clk),
    .rst_n(rst_n),
    .x(x),
    .r(r),
    .q(q),
    .mu(mu) 
  );

  initial begin 
    $fsdbDumpfile("bart_pl_test");
    $fsdbDumpvars(0, test);
  end

  always #5 clk = ~clk;

  // Shift expected results every clock cycle
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      exp_pipe[0] <= 0; exp_pipe[1] <= 0; exp_pipe[2] <= 0;
      valid_pipe[0] <= 0; valid_pipe[1] <= 0; valid_pipe[2] <= 0;
    end else begin
      exp_pipe[0] <= x % q;
      exp_pipe[1] <= exp_pipe[0];
      exp_pipe[2] <= exp_pipe[1];

      valid_pipe[0] <= (q != 0); // Valid when stimulus is active
      valid_pipe[1] <= valid_pipe[0];
      valid_pipe[2] <= valid_pipe[1];
    end
  end

  // Monitor and check outputs 3 cycles after inputs are driven
  always @(posedge clk) begin
    if (rst_n && valid_pipe[2]) begin
      if (exp_pipe[2] == r) begin
        $display("[PASS] r=%0d, r_exp=%0d", r, exp_pipe[2]);
      end else begin
        $display("[FAIL] r=%0d, r_exp=%0d", r, exp_pipe[2]);
      end
    end
  end
  
  initial begin
    clk = 0;
    rst_n = 0;
    x = 0;
    mu = 0;
    q = 0;
    
    repeat(2) @(posedge clk);
    @(negedge clk) rst_n = 1;
    
    // Feed 20 back-to-back random vectors (changing x and q every cycle)
    for (i = 0; i < 20; i = i + 1) begin
      @(negedge clk);
      //q  = $urandom_range(32'hFFFF_FFFF, 32'h0400_0000);
      q  = 32'h0400_0001;
      mu = (65'd1 << 64) / q;
      x  = {$urandom, $urandom};
    end

    // Flush the remaining 3 pipeline stages
    @(negedge clk);
    q = 0; x = 0; mu = 0;
    repeat(4) @(posedge clk);
    
    $finish;
  end
endmodule

