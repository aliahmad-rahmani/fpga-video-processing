//=============================================================================
// Testbench   : tb_rgb_to_gray
// Description : Self-checking testbench for rgb_to_gray.v
//               - Drives randomized + directed RGB pixels via AXI4-Stream
//               - Computes golden grayscale value in SystemVerilog
//               - Compares DUT output cycle-by-cycle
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

    int          pass_count = 0;
    int          fail_count = 0;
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
    // ------------------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    // ------------------------------------------------------------------
    // Golden reference model (BT.601, fixed-point, matches DUT exactly)
    // ------------------------------------------------------------------
    function automatic [7:0] golden_gray(input [7:0] r, g, b);
        logic [15:0] sum;
        sum = (77*r) + (150*g) + (29*b);
        return sum[15:8];
    endfunction

    // Queue to hold expected values, matching DUT's 1-cycle latency
    byte expected_q[$];

    // ------------------------------------------------------------------
    // Stimulus: directed corner cases + randomized pixels
    // ------------------------------------------------------------------
    task automatic send_pixel(input [7:0] r, g, b, input bit last);
        @(posedge clk);
        s_tdata  = {r, g, b};
        s_tvalid = 1'b1;
        s_tlast  = last;
        expected_q.push_back(golden_gray(r, g, b));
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
            send_pixel($urandom_range(0,255), $urandom_range(0,255),
                       $urandom_range(0,255), (i == 199));
        end

        @(posedge clk);
        s_tvalid = 0;

        // Allow pipeline to drain
        repeat (5) @(posedge clk);

        $display("\n===== TEST SUMMARY =====");
        $display("PASS: %0d  FAIL: %0d  MAX ABS ERROR: %0d", pass_count, fail_count, max_abs_error);
        if (fail_count == 0)
            $display("RESULT: ALL TESTS PASSED ✅");
        else
            $display("RESULT: TEST FAILED ❌");
        $finish;
    end

    // ------------------------------------------------------------------
    // Scoreboard: check DUT output against golden model
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (m_tvalid && m_tready) begin
            byte exp;
            int  err;
            exp = expected_q.pop_front();
            err = (m_tdata > exp) ? (m_tdata - exp) : (exp - m_tdata);
            if (err > max_abs_error) max_abs_error = err;

            if (m_tdata === exp) begin
                pass_count++;
            end else begin
                fail_count++;
                $display("[%0t] MISMATCH: DUT=%0d EXPECTED=%0d", $time, m_tdata, exp);
            end
        end
    end

endmodule
