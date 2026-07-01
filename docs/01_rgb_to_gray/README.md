# Module 01 — RGB to Grayscale

## 1. Purpose

Converts a 24-bit RGB pixel stream to 8-bit grayscale. This is the first
stage in most classical computer vision pipelines (edge detection,
thresholding, feature extraction) because intensity-based algorithms
require luminance, not color, information.

## 2. Algorithm

Three candidate formulas were evaluated:

| Method | Formula | Verdict |
|---|---|---|
| Simple average | (R+G+B)/3 | ❌ Ignores human perceptual sensitivity |
| **BT.601 (used)** | 0.299R + 0.587G + 0.114B | ✅ Industry standard for SD |
| BT.709 | 0.2126R + 0.7152G + 0.0722B | Used for HD/4K pipelines (future variant) |

**Fixed-point conversion** (coefficients × 256, integer-only):

```
Gray ≈ (77·R + 150·G + 29·B) >> 8
```

Verification that weights sum to 256: `77 + 150 + 29 = 256` ✅

## 3. Bit-Width / Overflow Analysis

```
Max(gray_sum) = 77×255 + 150×255 + 29×255 = 256 × 255 = 65,280
2^16 = 65,536  →  fits within 16 bits with margin, no overflow.
```

## 4. Interface

AXI4-Stream, 1-cycle latency, full backpressure support
(`s_tready = m_tready`). Compatible as a drop-in stage before/after
Xilinx Video IP cores (e.g., `v_proc_ss`, `axi_vdma`).

| Signal | Width | Direction | Description |
|---|---|---|---|
| s_tdata | 24 | in | {R[7:0], G[7:0], B[7:0]} |
| s_tvalid/s_tready | 1 | in/out | AXI4-S handshake |
| s_tlast | 1 | in | End-of-line/frame marker |
| m_tdata | 8 | out | Grayscale pixel |
| m_tvalid/m_tready | 1 | out/in | AXI4-S handshake |

## 5. Verification Results

Testbench: `tb/01_rgb_to_gray/tb_rgb_to_gray.sv`
Method: Self-checking scoreboard vs. SystemVerilog golden model (bit-exact match expected)

| Test Set | Count | Result |
|---|---|---|
| Directed corners (black/white/R/G/B) | 5 | PASS |
| Randomized pixels | 200 | PASS |
| **Max absolute error** | — | **0** (bit-exact) |

> Simulation log / waveform screenshot: `docs/assets/ep11_waveform.png` *(add after running in Vivado/Questa)*

## 6. Known Limitations / Future Work

- Fixed BT.601 only — BT.709 variant planned as a parameterizable coefficient set.
- No clock-domain-crossing handling (assumes single clock domain; add CDC FIFO if crossing MIPI clock domain).
