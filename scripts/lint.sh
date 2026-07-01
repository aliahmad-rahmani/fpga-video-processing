#!/usr/bin/env bash
#=============================================================================
# scripts/lint.sh
#
# Lints every synthesizable RTL module in rtl/*/*.v using Verilator's
# --lint-only mode. This catches width mismatches, unused signals,
# latches from incomplete case/if, and other synthesizability issues
# WITHOUT running a simulation.
#
# Usage:
#   ./scripts/lint.sh
#
# Exit code: 0 if all modules pass, 1 if any module has lint errors.
#=============================================================================
set -uo pipefail

status=0
shopt -s nullglob
files=(rtl/*/*.v rtl/*/*.sv)

if [ ${#files[@]} -eq 0 ]; then
    echo "No RTL files found under rtl/*/*.v"
    exit 1
fi

for f in "${files[@]}"; do
    echo "== Linting: $f =="
    # -Wall        : enable all warnings (style + synthesizability)
    # --timing     : allow #delay constructs (used in some modules' comments/sim-only code)
    # --lint-only  : parse & check only, do not build a simulation binary
    verilator --lint-only -Wall --timing "$f"
    if [ $? -ne 0 ]; then
        echo "❌ Lint FAILED: $f"
        status=1
    else
        echo "✅ Lint OK: $f"
    fi
    echo ""
done

exit $status
