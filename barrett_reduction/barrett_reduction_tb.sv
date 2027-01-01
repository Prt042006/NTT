`timescale 1ns / 1ps

////////////////////////////////////////////////////////////////////////////////
// SystemVerilog Testbench for Barrett_reminder (Barrett_reduction.v)
//
// Module contract (derived from Barrett_reduction.v):
//   - x  [63:0] : unsigned 64-bit dividend (0 <= x <= 2^64 - 1)
//   - q  [31:0] : unsigned 32-bit modulus
//   - mu [38:0] : precomputed Barrett constant, floor(2^64 / q)
//                 Fits in 39 bits iff q >= 32'h0200_0001 (2^25 + 1).
//   - r  [31:0] : unsigned remainder, x mod q (0 <= r < q)
//
// Notes:
//   - Exact mu = floor(2^64 / q) yields floor(x/q) - 1 <= q_bar <= floor(x/q),
//     so 0 <= r_temp < 2*q (at most 1 subtraction fires).
//   - Passing mu = floor(2^64 / q) - 1 can yield r_temp in [2*q, 3*q - 1],
//     exercising the second subtraction guard (if (r_sub1 >= q)).
////////////////////////////////////////////////////////////////////////////////

module barrett_reduction_tb;

  // Valid modulus range for 39-bit mu = floor(2^64 / q)
  localparam logic [31:0] Q_MIN_VALID = 32'h0200_0001; // 2^25 + 1 -> mu = 39'h7F_FFFF_C000
  localparam logic [31:0] Q_MAX_VALID = 32'hFFFF_FFFF; // 2^32 - 1 -> mu = 39'h01_0000_0001

  // Common NTT-friendly primes (q == 1 mod 512, matching N = 512 in DUT)
  localparam int NUM_NTT_PRIMES = 8;
  logic [31:0] ntt_primes [0:NUM_NTT_PRIMES-1];

  // Directed boundary q values
  localparam int NUM_EDGE_Q = 10;
  logic [31:0] edge_q [0:NUM_EDGE_Q-1];

  // Random test counts (overridable via simulator -G / -P if desired)
  parameter int NUM_RAND_FULL = 10000;
  parameter int NUM_RAND_MULT = 2000;
  parameter int NUM_RAND_NTT  = 5000;
  parameter int NUM_RAND_LOWQ = 2000;
  parameter int NUM_RAND_HIQ  = 1000;

  // DUT interface signals
  logic [63:0] x;
  logic [31:0] q;
  logic [38:0] mu;
  logic [31:0] r;

  // Testbench bookkeeping
  int unsigned total_tests = 0;
  int unsigned pass_count  = 0;
  int unsigned fail_count  = 0;
  bit          verbose     = 1'b0;

  // Coverage-style hit counters (predictor-side, portable across simulators)
  int unsigned cov_no_sub       = 0; // 0 <= r_temp < q
  int unsigned cov_one_sub      = 0; // q <= r_temp < 2*q
  int unsigned cov_two_sub      = 0; // 2*q <= r_temp < 3*q
  int unsigned cov_r_zero       = 0; // r == 0
  int unsigned cov_r_q_minus_1  = 0; // r == q - 1
  int unsigned cov_mu_msb_set   = 0; // mu[38] == 1
  int unsigned cov_x_zero       = 0; // x == 0
  int unsigned cov_x_max        = 0; // x == 64'hFFFF_FFFF_FFFF_FFFF
  int unsigned cov_q_min        = 0; // q == Q_MIN_VALID
  int unsigned cov_q_max        = 0; // q == Q_MAX_VALID

  // Instantiate DUT (preserves module name from Barrett_reduction.v)
  Barrett_reminder dut (
    .x  (x),
    .q  (q),
    .mu (mu),
    .r  (r)
  );

  // Compute full 40-bit floor(2^64 / q) so callers can check bit [39] for overflow
  function automatic logic [39:0] calc_mu_40(input logic [31:0] q_val);
    logic [64:0] dividend;
    logic [64:0] quotient;
    dividend = 65'd1 << 64;
    quotient = dividend / {33'd0, q_val};
    return quotient[39:0];
  endfunction

  // Compute 39-bit Barrett constant for valid q >= Q_MIN_VALID
  function automatic logic [38:0] calc_mu(input logic [31:0] q_val);
    logic [39:0] mu40;
    mu40 = calc_mu_40(q_val);
    return mu40[38:0];
  endfunction

  // Golden reference remainder: x mod q
  function automatic logic [31:0] calc_expected(
    input logic [63:0] x_val,
    input logic [31:0] q_val
  );
    logic [63:0] rem;
    rem = x_val % {32'd0, q_val};
    return rem[31:0];
  endfunction

  // Predict intermediate r_temp for coverage tracking
  function automatic logic [63:0] calc_r_temp_model(
    input logic [63:0] x_val,
    input logic [31:0] q_val,
    input logic [38:0] mu_val
  );
    logic [102:0] prod;
    logic [38:0]  qb;
    prod = {39'd0, x_val} * {64'd0, mu_val};
    qb   = prod[102:64];
    return x_val - ({32'd0, q_val} * {25'd0, qb});
  endfunction

  // Apply stimulus, wait for combinational settle, assert correctness, record coverage
  task automatic apply_and_check(
    input logic [63:0] x_val,
    input logic [31:0] q_val,
    input logic [38:0] mu_val,
    input string       tag
  );
    logic [31:0] exp_r;
    logic [63:0] r_temp_est;
    logic [63:0] q_ext;
    bit          has_err;

    x  = x_val;
    q  = q_val;
    mu = mu_val;
    #1;

    exp_r      = calc_expected(x_val, q_val);
    r_temp_est = calc_r_temp_model(x_val, q_val, mu_val);
    q_ext      = {32'd0, q_val};
    has_err    = 1'b0;

    total_tests++;

    // Update functional coverage counters
    if (r_temp_est < q_ext)
      cov_no_sub++;
    else if (r_temp_est < (q_ext << 1))
      cov_one_sub++;
    else
      cov_two_sub++;

    if (r === 32'd0)                  cov_r_zero++;
    if (r === (q_val - 32'd1))        cov_r_q_minus_1++;
    if (mu_val[38])                   cov_mu_msb_set++;
    if (x_val == 64'd0)               cov_x_zero++;
    if (x_val == 64'hFFFF_FFFF_FFFF_FFFF) cov_x_max++;
    if (q_val == Q_MIN_VALID)         cov_q_min++;
    if (q_val == Q_MAX_VALID)         cov_q_max++;

    // Check 1: No X/Z on output
    assert (!$isunknown(r)) else begin
      $error("[%s] X/Z detected on r! x=0x%016h q=0x%08h mu=0x%010h r=%b",
             tag, x_val, q_val, mu_val, r);
      has_err = 1'b1;
    end

    // Check 2: Output strictly less than modulus q
    assert (r < q_val) else begin
      $error("[%s] Range violation (r >= q)! x=0x%016h q=0x%08h mu=0x%010h r=0x%08h exp=0x%08h",
             tag, x_val, q_val, mu_val, r, exp_r);
      has_err = 1'b1;
    end

    // Check 3: Exact match with reference modulo (4-state compare)
    assert (r === exp_r) else begin
      $error("[%s] MISMATCH! x=0x%016h q=0x%08h mu=0x%010h r=0x%08h exp=0x%08h r_temp=0x%016h",
             tag, x_val, q_val, mu_val, r, exp_r, r_temp_est);
      has_err = 1'b1;
    end

    if (has_err) begin
      fail_count++;
    end else begin
      pass_count++;
      if (verbose) begin
        $display("[PASS][%s] x=0x%016h q=0x%08h mu=0x%010h r=0x%08h",
                 tag, x_val, q_val, mu_val, r);
      end
    end
  endtask

  // Helper to check a directed suite of corner x values for a given modulus q
  task automatic run_corner_x_for_q(input logic [31:0] q_val, input string prefix);
    logic [39:0] mu40;
    logic [38:0] mu_val;
    logic [63:0] q_ext;
    logic [63:0] max_k;
    logic [63:0] k_max_mult;

    mu40 = calc_mu_40(q_val);
    assert (mu40[39] === 1'b0) else
      $fatal(1, "Invalid test modulus q=0x%08h: mu=0x%010h overflows 39 bits", q_val, mu40);

    mu_val     = mu40[38:0];
    q_ext      = {32'd0, q_val};
    max_k      = 64'hFFFF_FFFF_FFFF_FFFF / q_ext;
    k_max_mult = max_k * q_ext;

    apply_and_check(64'd0,                     q_val, mu_val, {prefix, "_x0"});
    apply_and_check(64'd1,                     q_val, mu_val, {prefix, "_x1"});
    apply_and_check(q_ext - 64'd1,             q_val, mu_val, {prefix, "_qm1"});
    apply_and_check(q_ext,                     q_val, mu_val, {prefix, "_q"});
    apply_and_check(q_ext + 64'd1,             q_val, mu_val, {prefix, "_qp1"});
    apply_and_check((q_ext << 1) - 64'd1,      q_val, mu_val, {prefix, "_2qm1"});
    apply_and_check(q_ext << 1,                q_val, mu_val, {prefix, "_2q"});
    apply_and_check((q_ext << 1) + 64'd1,      q_val, mu_val, {prefix, "_2qp1"});
    apply_and_check(k_max_mult - 64'd1,        q_val, mu_val, {prefix, "_maxkqm1"});
    apply_and_check(k_max_mult,                q_val, mu_val, {prefix, "_maxkq"});
    apply_and_check(64'h7FFF_FFFF_FFFF_FFFF,   q_val, mu_val, {prefix, "_max63"});
    apply_and_check(64'h8000_0000_0000_0000,   q_val, mu_val, {prefix, "_msb64"});
    apply_and_check(64'hFFFF_FFFF_FFFF_FFFE,   q_val, mu_val, {prefix, "_max64m1"});
    apply_and_check(64'hFFFF_FFFF_FFFF_FFFF,   q_val, mu_val, {prefix, "_max64"});
  endtask

  // Main verification sequence
  initial begin
    logic [31:0] q_rand;
    logic [39:0] mu40;
    logic [38:0] mu_rand;
    logic [63:0] x_rand;
    logic [63:0] q_ext;
    logic [63:0] max_k;
    logic [63:0] k_val;
    logic [63:0] mult_val;
    logic [31:0] b_val, w_val;
    int unsigned prev_fails;

    if ($test$plusargs("VERBOSE"))
      verbose = 1'b1;

    if ($test$plusargs("DUMP_VCD")) begin
      $dumpfile("barrett_reduction_tb.vcd");
      $dumpvars(0, barrett_reduction_tb);
    end

    // Populate test modulus arrays (portable across SV simulators)
    ntt_primes[0] = 32'd104857601;  // 32'h0640_0001 (27-bit)
    ntt_primes[1] = 32'd167772161;  // 32'h0A00_0001 (28-bit)
    ntt_primes[2] = 32'd469762049;  // 32'h1C00_0001 (29-bit)
    ntt_primes[3] = 32'd998244353;  // 32'h3B80_0001 (30-bit)
    ntt_primes[4] = 32'd1004535809; // 32'h3BE0_0001 (30-bit)
    ntt_primes[5] = 32'd2013265921; // 32'h7800_0001 (31-bit)
    ntt_primes[6] = 32'd2281701377; // 32'h8800_0001 (32-bit)
    ntt_primes[7] = 32'd4194304001; // 32'hFA00_0001 (32-bit)

    edge_q[0] = 32'h0200_0001; // minimum valid q (uses mu[38] = 1)
    edge_q[1] = 32'h0200_0002;
    edge_q[2] = 32'h0400_0000; // lower bound from original testbench (mu = 2^38)
    edge_q[3] = 32'h0800_0000;
    edge_q[4] = 32'h1000_0000;
    edge_q[5] = 32'h4000_0000;
    edge_q[6] = 32'h7FFF_FFFF; // Mersenne prime 2^31 - 1
    edge_q[7] = 32'h8000_0000;
    edge_q[8] = 32'hFFFF_FFFB; // largest 32-bit prime
    edge_q[9] = 32'hFFFF_FFFF; // 2^32 - 1

    // Initialize inputs
    x  = 64'd0;
    q  = Q_MIN_VALID;
    mu = calc_mu(Q_MIN_VALID);

    $display("================================================================");
    $display("  Starting Barrett_reminder SystemVerilog Testbench");
    $display("  Valid modulus range for 39-bit mu: [0x%08h, 0x%08h]", Q_MIN_VALID, Q_MAX_VALID);
    $display("================================================================");

    // -------------------------------------------------------------------------
    // Test 1: Directed boundary & corner cases
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_EDGE_Q; i++) begin
      run_corner_x_for_q(edge_q[i], "DIR_EDGE");
    end
    $display("[INFO] Test 1 (Directed edge moduli)       done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Test 2: NTT-friendly primes & butterfly product corners (x = B * W)
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_NTT_PRIMES; i++) begin
      logic [31:0] p;
      logic [38:0] mu_p;
      p    = ntt_primes[i];
      mu_p = calc_mu(p);

      run_corner_x_for_q(p, "DIR_NTT");

      // Butterfly product corners: B, W in {0, 1, p/2, p-1}
      b_val = p - 32'd1;
      w_val = p - 32'd1;
      apply_and_check({32'd0, b_val} * {32'd0, w_val},     p, mu_p, "NTT_BW_MAX");
      apply_and_check({32'd0, b_val} * 64'd1,              p, mu_p, "NTT_BW_QM1x1");
      apply_and_check(64'd0          * {32'd0, w_val},     p, mu_p, "NTT_BW_0xQM1");
      apply_and_check({32'd0, p >> 1} * {32'd0, p >> 1},   p, mu_p, "NTT_BW_HALFxHALF");
      apply_and_check({32'd0, p >> 1} * {32'd0, p - 32'd1}, p, mu_p, "NTT_BW_HALFxQM1");
    end
    $display("[INFO] Test 2 (NTT primes & B*W corners)   done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Test 3: Exercise second subtraction guard (mu = floor(2^64 / q) - 1)
    //         Validates r_sub1 >= q branch executes and still yields exact mod
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_NTT_PRIMES; i++) begin
      logic [31:0] p;
      logic [38:0] mu_m1;
      logic [63:0] p_ext;
      logic [63:0] k_max;
      p     = ntt_primes[i];
      mu_m1 = calc_mu(p) - 39'd1;
      p_ext = {32'd0, p};
      k_max = 64'hFFFF_FFFF_FFFF_FFFF / p_ext;
      apply_and_check(k_max * p_ext,           p, mu_m1, "SUB2_MAXKQ");
      apply_and_check(64'hFFFF_FFFF_FFFF_FFFF, p, mu_m1, "SUB2_MAX64");
    end
    apply_and_check(64'hFFFF_FFFF_FFFF_FFFF, Q_MIN_VALID, calc_mu(Q_MIN_VALID) - 39'd1, "SUB2_QMIN");
    apply_and_check(64'hFFFF_FFFF_FFFF_FFFF, Q_MAX_VALID, calc_mu(Q_MAX_VALID) - 39'd1, "SUB2_QMAX");
    $display("[INFO] Test 3 (2nd-subtraction guard test) done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Test 4: Full-range randomized (x, q)
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_RAND_FULL; i++) begin
      q_rand  = $urandom_range(Q_MAX_VALID, Q_MIN_VALID);
      mu40    = calc_mu_40(q_rand);
      mu_rand = mu40[38:0];
      x_rand  = {$urandom, $urandom};
      apply_and_check(x_rand, q_rand, mu_rand, "RAND_FULL");
    end
    $display("[INFO] Test 4 (Random full-range x, q)     done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Test 5: Randomized multiples of q (k*q - 1, k*q, k*q + 1)
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_RAND_MULT; i++) begin
      q_rand   = $urandom_range(Q_MAX_VALID, Q_MIN_VALID);
      mu_rand  = calc_mu(q_rand);
      q_ext    = {32'd0, q_rand};
      max_k    = 64'hFFFF_FFFF_FFFF_FFFF / q_ext;
      k_val    = ({$urandom, $urandom}) % (max_k + 64'd1);
      mult_val = k_val * q_ext;

      if (mult_val > 64'd0)
        apply_and_check(mult_val - 64'd1, q_rand, mu_rand, "RAND_MULT_M1");
      apply_and_check(mult_val, q_rand, mu_rand, "RAND_MULT_0");
      if (mult_val < 64'hFFFF_FFFF_FFFF_FFFF)
        apply_and_check(mult_val + 64'd1, q_rand, mu_rand, "RAND_MULT_P1");
    end
    $display("[INFO] Test 5 (Random k*q +/- 1)           done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Test 6: Randomized NTT butterfly products (x = B * W, 0 <= B, W < q)
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_RAND_NTT; i++) begin
      if (i < (NUM_RAND_NTT / 2))
        q_rand = ntt_primes[$urandom_range(NUM_NTT_PRIMES - 1, 0)];
      else
        q_rand = $urandom_range(Q_MAX_VALID, Q_MIN_VALID);
      mu_rand = calc_mu(q_rand);
      b_val   = $urandom_range(q_rand - 32'd1, 32'd0);
      w_val   = $urandom_range(q_rand - 32'd1, 32'd0);
      x_rand  = {32'd0, b_val} * {32'd0, w_val};
      apply_and_check(x_rand, q_rand, mu_rand, "RAND_NTT_BW");
    end
    $display("[INFO] Test 6 (Random NTT B*W products)    done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Test 7: Edge-of-range random moduli (lower & upper extremes)
    // -------------------------------------------------------------------------
    prev_fails = fail_count;
    for (int i = 0; i < NUM_RAND_LOWQ; i++) begin
      q_rand  = $urandom_range(32'h0400_0000, Q_MIN_VALID);
      mu_rand = calc_mu(q_rand);
      x_rand  = {$urandom, $urandom};
      apply_and_check(x_rand, q_rand, mu_rand, "RAND_LOWQ");
    end
    for (int i = 0; i < NUM_RAND_HIQ; i++) begin
      q_rand  = $urandom_range(Q_MAX_VALID, 32'hFFFF_0000);
      mu_rand = calc_mu(q_rand);
      x_rand  = {$urandom, $urandom};
      apply_and_check(x_rand, q_rand, mu_rand, "RAND_HIQ");
    end
    $display("[INFO] Test 7 (Edge-range random moduli)   done | fails=%0d", fail_count - prev_fails);

    // -------------------------------------------------------------------------
    // Optional negative check demonstrating 39-bit mu overflow for q <= 2^25
    // Enable with: +SHOW_Q_UNDERFLOW
    // -------------------------------------------------------------------------
    if ($test$plusargs("SHOW_Q_UNDERFLOW")) begin
      logic [39:0] bad_mu;
      logic [31:0] bad_q;
      logic [63:0] bad_x;
      bad_q  = 32'h0200_0000; // 2^25 -> mu = 2^39 (needs 40 bits, truncated to 0)
      bad_mu = calc_mu_40(bad_q);
      bad_x  = 64'hFFFF_FFFF_FFFF_FFFF;
      x  = bad_x;
      q  = bad_q;
      mu = bad_mu[38:0];
      #1;
      $display("[INFO] Underflow demo: q=0x%08h needs mu=0x%010h (40b), truncated mu[38:0]=0x%010h -> r=0x%08h exp=0x%08h",
               bad_q, bad_mu, mu, r, calc_expected(bad_x, bad_q));
    end

    // -------------------------------------------------------------------------
    // Coverage & Summary Report
    // -------------------------------------------------------------------------
    $display("----------------------------------------------------------------");
    $display("  Functional Coverage Hits:");
    $display("    r_temp < q      (0 subtractions) : %0d", cov_no_sub);
    $display("    q <= r_temp<2q  (1 subtraction)  : %0d", cov_one_sub);
    $display("    r_temp >= 2q    (2 subtractions) : %0d", cov_two_sub);
    $display("    r == 0                           : %0d", cov_r_zero);
    $display("    r == q - 1                       : %0d", cov_r_q_minus_1);
    $display("    mu[38] == 1     (MSB of mu set)  : %0d", cov_mu_msb_set);
    $display("    x == 0                           : %0d", cov_x_zero);
    $display("    x == 64'hFFFF_FFFF_FFFF_FFFF     : %0d", cov_x_max);
    $display("    q == 32'h0200_0001 (min valid q) : %0d", cov_q_min);
    $display("    q == 32'hFFFF_FFFF (max valid q) : %0d", cov_q_max);
    $display("----------------------------------------------------------------");
    $display("  TOTAL TESTS : %0d", total_tests);
    $display("  PASSED      : %0d", pass_count);
    $display("  FAILED      : %0d", fail_count);
    $display("================================================================");

    if (fail_count != 0)
      $fatal(1, "Barrett_reminder verification FAILED with %0d error(s).", fail_count);
    else
      $display("  RESULT: ALL TESTS PASSED");

    $finish;
  end

endmodule
