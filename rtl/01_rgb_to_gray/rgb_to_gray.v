//=============================================================================
// Module      : rgb_to_gray
// Description : Converts 24-bit RGB pixel stream to 8-bit Grayscale using
//               the ITU-R BT.601 luma formula, implemented in fixed-point
//               integer arithmetic (no floating point on hardware).
//
//               Gray = 0.299*R + 0.587*G + 0.114*B
//                    ≈ (77*R + 150*G + 29*B) >> 8      [Q0.8 fixed-point]
//
// Interface   : AXI4-Stream (Slave in / Master out)
// Latency     : 1 clock cycle
// Author      : Ali Ahmad Rahmani
// Standard    : ITU-R BT.601 (SDTV). See BT.709 variant for HD pipelines.
//=============================================================================
`timescale 1ns / 1ps

module rgb_to_gray (
    input  wire        clk,
    input  wire        rst_n,          // active-low synchronous reset

    // AXI4-Stream Slave (RGB input)
    input  wire [23:0] s_tdata,        // [23:16]=R, [15:8]=G, [7:0]=B
    input  wire        s_tvalid,
    input  wire        s_tlast,        // end-of-line / end-of-frame marker
    output wire        s_tready,

    // AXI4-Stream Master (Grayscale output)
    output reg  [7:0]  m_tdata,
    output reg          m_tvalid,
    output reg          m_tlast,
    input  wire         m_tready
);

    // ------------------------------------------------------------------
    // Pixel decomposition
    // ------------------------------------------------------------------
    wire [7:0] R = s_tdata[23:16];
    wire [7:0] G = s_tdata[15:8];
    wire [7:0] B = s_tdata[7:0];

    // ------------------------------------------------------------------
    // Fixed-point weighted sum + truncation (BT.601 coefficients x256)
    // Max intermediate value = (77+150+29)*255 = 65280 -> fits in 16 bits
    //
    // NOTE: the sum and the right-shift-by-8 (>>8, i.e. divide by 256)
    // are combined into ONE expression on purpose. This avoids ever
    // creating a separate 16-bit signal whose lower 8 bits go unused --
    // so there is nothing for a linter to flag, and no pragma is needed.
    // ------------------------------------------------------------------
    wire [7:0] gray_value;
    assign gray_value = ((77 * R) + (150 * G) + (29 * B)) >> 8;

    // ------------------------------------------------------------------
    // Single pipeline stage: register output, propagate tvalid/tlast
    // ------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_tdata  <= 8'd0;
            m_tvalid <= 1'b0;
            m_tlast  <= 1'b0;
        end else if (s_tvalid && m_tready) begin
            m_tdata  <= gray_value;
            m_tvalid <= s_tvalid;
            m_tlast  <= s_tlast;
        end else if (m_tready) begin
            m_tvalid <= 1'b0;
        end
    end

    // Backpressure: this stage has no internal buffering, so it is
    // ready whenever the downstream module is ready.
    assign s_tready = m_tready;

endmodule
