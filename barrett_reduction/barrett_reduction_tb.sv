`timescale 1ns / 1ps

////////////////////////////////////////////////////////////////////////////////
// Simple SystemVerilog Testbench for Barrett_reminder (Barrett_reduction.v)
//
// Updated DUT widths:
//   x  [63:0] : 64-bit unsigned dividend
//   q  [31:0] : 32-bit unsigned modulus (27-bit to 32-bit prime: >= 2^26 + 1)
//   mu [37:0] : 38-bit Barrett constant = floor(2^64 / q)
//   r  [31:0] : 32-bit remainder = x mod q
////////////////////////////////////////////////////////////////////////////////

module barrett_reduction_tb;

  // Easy-to-edit test settings
  localparam logic [31:0] Q_MIN          = 32'h0400_0001; // 2^26 + 1 (smallest q for 38-bit mu)
  localparam logic [31:0] Q_MAX          = 32'hFFFF_FFFF; // 2^32 - 1 (largest 32-bit q)
  localparam int          NUM_RAND_TESTS = 5000;          // change this to run more/fewer random tests

  // DUT signals
  logic [63:0] x;
  logic [31:0] q;
  logic [37:0] mu;
  logic [31:0] r;

  // Pass / fail counters
  int pass_count = 0;
  int fail_count = 0;

  // Instantiate DUT
  Barrett_reminder dut (
    .x  (x),
    .q  (q),
    .mu (mu),
    .r  (r)
  );

  // Helper function: compute mu = floor(2^64 / q)
  function automatic logic [37:0] calc_mu(input logic [31:0] q_val);
    logic [64:0] tmp;
    tmp = (65'd1 << 64) / {33'd0, q_val};
    return tmp[37:0];
  endfunction

  // Helper task: drive one test case and compare DUT output against (x % q)
  task automatic check_case(
    input logic [63:0] x_val,
    input logic [31:0] q_val,
    input string       name
  );
    logic [31:0] expected;

    x  = x_val;
    q  = q_val;
    mu = calc_mu(q_val);
    #5; // wait for combinational logic to settle

    expected = 32'(x_val % {32'd0, q_val});

    if (r === expected && r < q_val) begin
      pass_count++;
    end else begin
      fail_count++;
      $display("FAIL [%s]: x=%0d (0x%016h), q=%0d (0x%08h), mu=0x%010h, got r=0x%08h, expected=0x%08h",
               name, x_val, x_val, q_val, q_val, mu, r, expected);
    end
  endtask

  // Helper task: test common corner values for one modulus q
  task automatic check_corners(input logic [31:0] q_val, input string label);
    logic [63:0] q64;
    q64 = {32'd0, q_val};

    check_case(64'd0,                   q_val, {label, " x=0"});
    check_case(64'd1,                   q_val, {label, " x=1"});
    check_case(q64 - 64'd1,             q_val, {label, " x=q-1"});
    check_case(q64,                     q_val, {label, " x=q"});
    check_case(q64 + 64'd1,             q_val, {label, " x=q+1"});
    check_case((q64 << 1) - 64'd1,      q_val, {label, " x=2q-1"});
    check_case((q64 - 64'd1) * (q64 - 64'd1), q_val, {label, " x=(q-1)^2"});
    check_case(64'hFFFF_FFFF_FFFF_FFFF, q_val, {label, " x=max64"});
  endtask

  initial begin
    logic [31:0] q_rand, b_rand, w_rand;
    logic [63:0] x_rand;

    // Uncomment these two lines if you want to generate a waveform (.vcd) file:
    // $dumpfile("barrett_reduction_tb.vcd");
    // $dumpvars(0, barrett_reduction_tb);

    // -------------------------------------------------------------------------
    // 1. Directed boundary & NTT prime corner tests
    //    (Add or edit your own test vectors here!)
    // -------------------------------------------------------------------------
    check_corners(Q_MIN,          "Q_MIN");      // 2^26 + 1
    check_corners(32'd104857601,  "NTT_27b");    // 27-bit NTT prime
    check_corners(32'd167772161,  "NTT_28b");    // 28-bit NTT prime
    check_corners(32'd469762049,  "NTT_29b");    // 29-bit NTT prime
    check_corners(32'd998244353,  "NTT_30b");    // 30-bit NTT prime
    check_corners(32'd2013265921, "NTT_31b");    // 31-bit NTT prime
    check_corners(32'd4194304001, "NTT_32b");    // 32-bit NTT prime
    check_corners(Q_MAX,          "Q_MAX");      // 2^32 - 1

    // -------------------------------------------------------------------------
    // 2. Random full-range 64-bit x tests
    // -------------------------------------------------------------------------
    for (int i = 0; i < NUM_RAND_TESTS; i++) begin
      q_rand = $urandom_range(Q_MAX, Q_MIN);
      x_rand = {$urandom, $urandom};
      check_case(x_rand, q_rand, "RAND_FULL");
    end

    // -------------------------------------------------------------------------
    // 3. Random NTT butterfly product tests: x = B * W (where 0 <= B, W < q)
    // -------------------------------------------------------------------------
    for (int i = 0; i < NUM_RAND_TESTS; i++) begin
      q_rand = $urandom_range(Q_MAX, Q_MIN);
      b_rand = $urandom_range(q_rand - 32'd1, 32'd0);
      w_rand = $urandom_range(q_rand - 32'd1, 32'd0);
      x_rand = {32'd0, b_rand} * {32'd0, w_rand};
      check_case(x_rand, q_rand, "RAND_BW");
    end

    // -------------------------------------------------------------------------
    // Summary
    // -------------------------------------------------------------------------
    $display("====================================");
    $display("  TOTAL  : %0d", pass_count + fail_count);
    $display("  PASSED : %0d", pass_count);
    $display("  FAILED : %0d", fail_count);
    $display("====================================");

    if (fail_count == 0)
      $display("  RESULT : ALL TESTS PASSED");
    else
      $fatal(1, "  RESULT : %0d TEST(S) FAILED", fail_count);

    $finish;
  end

endmodule
