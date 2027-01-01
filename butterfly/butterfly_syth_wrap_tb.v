`include "butterfly_synth_wrap.v"

module buttery_test;

    wire [31:0] TOP;
    wire [31:0] BTM;

    reg [31:0] A, B, W, Q_tb;
    reg [37:0] M_U;
    reg        clk, rst_n;

    // 2-cycle delay pipeline to align expected outputs with wrapper latency
    reg [31:0] exp_TOP_pipe [0:1];
    reg [31:0] exp_BTM_pipe [0:1];
    reg        valid_pipe   [0:1];

    reg [63:0] exp_T;
    integer i;
    integer pass_cnt = 0;
    integer fail_cnt = 0;

    butterfly_syth_wrap dut (
        .clk   (clk),
        .rst_n (rst_n),
        .A     (A),
        .B     (B),
        .W     (W),
        .Q     (Q_tb),
        .M_U   (M_U),
        .TOPw  (TOP),
        .BTMw  (BTM)
    );

    always #5 clk = ~clk;

    initial begin 
        $fsdbDumpfile("butterfly_test.fsdb");
        $fsdbDumpvars(0, buttery_test);
    end

    // Shift expected golden values by 2 clock cycles
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            exp_TOP_pipe[0] <= 0; exp_TOP_pipe[1] <= 0;
            exp_BTM_pipe[0] <= 0; exp_BTM_pipe[1] <= 0;
            valid_pipe[0]   <= 0; valid_pipe[1]   <= 0;
        end else begin
            exp_T           = (64'(W) * 64'(B)) % Q_tb;
            exp_TOP_pipe[0] <= (64'(A) + exp_T) % Q_tb;
            exp_BTM_pipe[0] <= (64'(A) + 64'(Q_tb) - exp_T) % Q_tb;
            valid_pipe[0]   <= (Q_tb != 0);

            exp_TOP_pipe[1] <= exp_TOP_pipe[0];
            exp_BTM_pipe[1] <= exp_BTM_pipe[0];
            valid_pipe[1]   <= valid_pipe[0];
        end
    end

    // Check output every cycle once pipeline is filled
    always @(posedge clk) begin
        if (rst_n && valid_pipe[1]) begin
            if ((TOP === exp_TOP_pipe[1]) && (BTM === exp_BTM_pipe[1])) begin
                pass_cnt = pass_cnt + 1;
            end else begin
                fail_cnt = fail_cnt + 1;
                $display("[FAIL] TOP: got=%h exp=%h | BTM: got=%h exp=%h",
                         TOP, exp_TOP_pipe[1], BTM, exp_BTM_pipe[1]);
            end
        end
    end

    initial begin 
        clk = 0;
        rst_n = 0;
        A = 0; B = 0; W = 0;
        Q_tb = 0; M_U = 0;

        repeat(2) @(posedge clk);
        @(negedge clk) rst_n = 1; // Release reset!

        for (i = 0; i <= 400; i = i + 1) begin 
            @(negedge clk);
            Q_tb = $urandom_range(32'hFFFF_FFFF, 32'h0400_0001);
            M_U  = (65'd1 << 64) / Q_tb;

            if (i == 0) begin 
                A = 0; B = 0; W = 0;
            end else if (i == 1) begin
                A = Q_tb - 1; B = Q_tb - 1; W = Q_tb - 1;
            end else begin
                A = $urandom_range(Q_tb - 1, 0);
                B = $urandom_range(Q_tb - 1, 0);
                W = $urandom_range(Q_tb - 1, 0);
            end
        end

        // Drain the 2-cycle pipeline
        @(negedge clk);
        Q_tb = 0; A = 0; B = 0; W = 0;
        repeat(3) @(posedge clk);

        $display("========================================");
        $display("Simulation Complete: %0d PASSED, %0d FAILED", pass_cnt, fail_cnt);
        $display("========================================");
        $finish;
    end

endmodule

