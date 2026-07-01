#!/usr/bin/env bash
#=============================================================================
# scripts/simulate.sh
#
# Builds and runs the self-checking testbench for a given module using
# Verilator's --binary mode (compiles RTL + testbench into a standalone
# executable — no separate C++ wrapper needed since our testbenches are
# self-contained SystemVerilog with their own clock generation).
#
# Usage:
#   ./scripts/simulate.sh 01_rgb_to_gray
#
# Exit code: 0 if the testbench printed "ALL TESTS PASSED", 1 otherwise.
#=============================================================================
set -uo pipefail

if [ $# -ne 1 ]; then
    echo "Usage: $0 <module_dir_name>   e.g. 01_rgb_to_gray"
    exit 1
fi

MODULE="$1"
RTL_DIR="rtl/${MODULE}"
TB_DIR="tb/${MODULE}"
BUILD_DIR="build/${MODULE}"

if [ ! -d "$RTL_DIR" ] || [ ! -d "$TB_DIR" ]; then
    echo "❌ Could not find rtl/${MODULE} or tb/${MODULE}"
    exit 1
fi

mkdir -p "$BUILD_DIR"

echo "== Building simulation for module: ${MODULE} =="
# --binary    : build a runnable executable directly (no manual C++ needed)
# --timing    : required because our testbenches use '#5 clk = ~clk;' style delays
# -Wall       : catch warnings during the build too
# --Mdir      : keep generated build artifacts organized per-module
verilator --binary --timing -Wall \
    --Mdir "$BUILD_DIR" \
    -o "sim_${MODULE}" \
    "${RTL_DIR}"/*.v \
    "${TB_DIR}"/*.sv

BINARY="${BUILD_DIR}/sim_${MODULE}"
LOG="${BUILD_DIR}/sim_result.log"

echo "== Running simulation =="
"${BINARY}" | tee "${LOG}"

echo ""
if grep -q "ALL TESTS PASSED" "${LOG}"; then
    echo "✅ Module ${MODULE}: SIMULATION PASSED"
    exit 0
else
    echo "❌ Module ${MODULE}: SIMULATION FAILED (see ${LOG})"
    exit 1
fi
