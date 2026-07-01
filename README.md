# Real-Time Video Processing on FPGA

![HDL CI](https://github.com/YOUR_USERNAME/fpga-video-processing/actions/workflows/hdl-ci.yml/badge.svg)

A structured, from-scratch RTL implementation series covering the full
pipeline of real-time image/video processing on FPGA — from pixel-level
algorithms to a complete AXI4-Stream video pipeline.

> Written and verified while building toward FPGA Design & Verification
> roles in real-time video/vision systems.

---

## 🎯 Why This Repository Exists

Most "FPGA image processing" repos online are either:
- Toy examples with no verification, or
- Copy-pasted IP with no explanation of the design decisions.

This repo does neither. Every module here includes:
- ✅ Synthesizable RTL (Verilog/SystemVerilog)
- ✅ A self-checking testbench with a Python/MATLAB golden reference model
- ✅ Fixed-point math derivation (no floating point on hardware)
- ✅ Bit-width / overflow analysis, documented explicitly
- ✅ AXI4-Stream interface (drop-in compatible with Xilinx Video IP)

## 🧱 Pipeline Architecture

```
Camera → MIPI CSI-2 → Demosaic → RGB→Gray → Resize → Normalize
       → Frame Buffer → AI Accelerator → Display / Ethernet
```

This repo builds the pipeline stage by stage, module by module.

## 📂 Repository Structure

```
fpga-video-processing/
├── rtl/                  # Synthesizable RTL, one folder per module
│   └── 01_rgb_to_gray/
│       └── rgb_to_gray.v
├── tb/                   # Testbenches, mirrors rtl/ naming
│   └── 01_rgb_to_gray/
│       └── tb_rgb_to_gray.sv
├── docs/                 # Per-module theory + verification report
│   └── 01_rgb_to_gray/
│       └── README.md
├── sim/                  # Simulation scripts / waveform configs
├── scripts/              # Build, lint, and CI helper scripts
└── README.md             # You are here
```

## 📋 Module Index

| # | Module | Standard / Reference | Status |
|---|--------|----------------------|--------|
| 01 | [RGB → Grayscale](docs/01_rgb_to_gray/README.md) | ITU-R BT.601 / BT.709 | ✅ Verified (CI: lint + sim) |
| 02 | Brightness & Contrast | — | 🔜 In progress |
| 03 | Sobel Edge Detection | — | Planned |
| 04 | Resize (Bilinear) | — | Planned |
| 05 | AXI4-Stream Frame Buffer | — | Planned |

*(Updated as each episode of the "Real-Time Video Processing on FPGA" series is completed.)*

## 🛠️ Tools Used

- **Simulation:** Xilinx Vivado Simulator / Verilator
- **Synthesis target:** Xilinx Zynq-7000 (ZYBO Z7), AMD Kria KV260
- **Verification approach:** Golden Reference Model (Python) vs. RTL output (PSNR/MSE comparison)
- **Language:** Verilog / SystemVerilog (UVM testbenches introduced from Module 05 onward)

## ▶️ How to Simulate a Module

```bash
cd sim
vlog ../rtl/01_rgb_to_gray/rgb_to_gray.v
vlog ../tb/01_rgb_to_gray/tb_rgb_to_gray.sv
vsim tb_rgb_to_gray -do "run -all"
```

## ✅ Continuous Integration

Every push and pull request automatically runs through:

1. **Lint** — Verilator checks every RTL module for synthesizability issues
   (unintended latches, unused signals, width mismatches) before anything
   else runs.
2. **Simulate** — Each module's self-checking testbench is built and run
   against a golden reference model. A failing test blocks the PR.

Run the exact same checks locally before pushing (requires `verilator`):

```bash
./scripts/lint.sh
./scripts/simulate.sh 01_rgb_to_gray
```

> **Note:** Replace `YOUR_USERNAME` in the badge URL above with your actual
> GitHub username once you push this repo.

## 👤 About

**Ali Ahmad Rahmani** — FPGA & Computer Vision Engineer, M.Sc. Electrical
Engineering (IUST). Focused on real-time video pipelines and AI acceleration
on FPGA. Author of *The Evolution of Face Recognition: Tackling New
Challenges with Innovative Algorithms and Expanding Applications*.

[LinkedIn](#) · [Google Scholar](#)

## 📄 License

MIT — see [LICENSE](LICENSE)
