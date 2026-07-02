//=============================================================================
// Testbench   : tb_rgb_to_gray
// Description : Self-checking testbench for rgb_to_gray.v
//               - Drives randomized + directed RGB pixels via AXI4-Stream
//               - Computes golden grayscale value in SystemVerilog
//               - Compares DUT output cycle-by-cycle: DATA and TLAST
//               - Reports PASS/FAIL count and max error at the end
//=============================================================================
`timescale 1ns/1ps

module tb_rgb_to_gray;

    logic        clk;
    logic        rst_n;
    logic [23:0] s_tdata;
    logic        s_tvalid;
    logic        s_tlast;
    logic        s_tready;
    logic [7:0]  m_tdata;
    logic        m_tvalid;
    logic        m_tlast;
    logic        m_tready;

    int          pass_count    = 0;
    int          fail_count    = 0;
    int          tlast_errors  = 0;
    int          max_abs_error = 0;

    // ------------------------------------------------------------------
    // DUT instantiation
    // ------------------------------------------------------------------
    rgb_to_gray dut (
        .clk(clk), .rst_n(rst_n),
        .s_tdata(s_tdata), .s_tvalid(s_tvalid), .s_tlast(s_tlast), .s_tready(s_tready),
        .m_tdata(m_tdata), .m_tvalid(m_tvalid), .m_tlast(m_tlast), .m_tready(m_tready)
    );

    // ------------------------------------------------------------------
    // Clock generation: 100 MHz
    // Uses initial + forever (NOT a clocked always block), so this is
    // simulation-only timing control, not sequential hardware logic --
    // the linter won't flag it as needing non-blocking assignment.
    // ------------------------------------------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------------------------
    // Golden reference model (BT.601, fixed-point, matches DUT exactly)
    // Sum and truncating shift combined into ONE expression -- same
    // principle applied in rgb_to_gray.v: no intermediate signal with
    // unused low bits, so there is nothing for a linter to flag.
    // ------------------------------------------------------------------
    function automatic [7:0] golden_gray(input [7:0] r, g, b);
        return ((77 * r) + (150 * g) + (29 * b)) >> 8;
    endfunction

    // Queues holding expected values, matching the DUT's 1-cycle latency
    byte expected_gray_q[$];
    bit  expected_last_q[$];

    // ------------------------------------------------------------------
    // Stimulus: directed corner cases + randomized pixels
    // $urandom_range returns a 32-bit value; explicitly cast to 8 bits
    // (8'(...)) so the truncation is intentional and documented, not
    // an implicit conversion the tool has to guess about.
    // ------------------------------------------------------------------
    task automatic send_pixel(input [7:0] r, g, b, input bit last);
        @(posedge clk);
        s_tdata  = {r, g, b};
        s_tvalid = 1'b1;
        s_tlast  = last;
        expected_gray_q.push_back(golden_gray(r, g, b));
        expected_last_q.push_back(last);
        wait (s_tready);
    endtask

    initial begin
        rst_n    = 0;
        s_tvalid = 0;
        s_tdata  = 0;
        s_tlast  = 0;
        m_tready = 1;
        repeat (3) @(posedge clk);
        rst_n = 1;

        // Directed corner cases
        send_pixel(8'd0,   8'd0,   8'd0,   0); // Black
        send_pixel(8'd255, 8'd255, 8'd255, 0); // White
        send_pixel(8'd255, 8'd0,   8'd0,   0); // Pure Red
        send_pixel(8'd0,   8'd255, 8'd0,   0); // Pure Green
        send_pixel(8'd0,   8'd0,   8'd255, 1); // Pure Blue (end of line)

        // Randomized pixels
        for (int i = 0; i < 200; i++) begin
            send_pixel(8'($urandom_range(0, 255)),
                       8'($urandom_range(0, 255)),
                       8'($urandom_range(0, 255)),
                       (i == 199));
        end

        @(posedge clk);
        s_tvalid = 0;

        // Allow pipeline to drain
        repeat (5) @(posedge clk);

        $display("\n===== TEST SUMMARY =====");
        $display("PASS: %0d  FAIL: %0d  TLAST ERRORS: %0d  MAX ABS ERROR: %0d",
                  pass_count, fail_count, tlast_errors, max_abs_error);
        if (fail_count == 0 && tlast_errors == 0)
            $display("RESULT: ALL TESTS PASSED (data + tlast)");
        else
            $display("RESULT: TEST FAILED");
        $finish;
    end

    // ------------------------------------------------------------------
    // Scoreboard: check DUT output (data AND tlast) against golden model.
    // This is a clocked (sequential) always block, so every state
    // update uses non-blocking '<=' -- consistent with real hardware
    // description style, even though this code never gets synthesized.
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (m_tvalid && m_tready) begin
            byte exp_gray;
            bit  exp_last;
            int  err;

            exp_gray = expected_gray_q.pop_front();
            exp_last = expected_last_q.pop_front();

            // Explicit int casts on both sides of the subtraction so the
            // operation is fully 32-bit on both operands -- no implicit
            // width expansion for the tool to warn about.
            err = (m_tdata > exp_gray) ? (int'(m_tdata) - int'(exp_gray))
                                        : (int'(exp_gray) - int'(m_tdata));
            if (err > max_abs_error) max_abs_error <= err;

            if (m_tdata === exp_gray) begin
                pass_count <= pass_count + 1;
            end else begin
                fail_count <= fail_count + 1;
                $display("[%0t] DATA MISMATCH: DUT=%0d EXPECTED=%0d", $time, m_tdata, exp_gray);
            end

            if (m_tlast !== exp_last) begin
                tlast_errors <= tlast_errors + 1;
                $display("[%0t] TLAST MISMATCH: DUT=%0b EXPECTED=%0b", $time, m_tlast, exp_last);
            end
        end
    end

endmodule
