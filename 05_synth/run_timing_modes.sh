#!/bin/bash
# ==============================================================================
# Script: run_timing_modes.sh
# Purpose: Execute Multi-Mode Timing Audit in Cadence Genus (Func, Shift, Capture)
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================================="
echo " Starting Genus Multi-Mode Timing Audit (func, shift, capture)"
echo " Base Directory: $BASE_DIR"
echo "=========================================================="

mkdir -p reports

csh -c "source /home/install/cshrc && cd '$SCRIPT_DIR' && genus -batch -files scripts/report_timing_modes.tcl -log reports/genus_modes.log"

echo "=========================================================="
echo " Multi-Mode Timing Audit Complete."
echo " Functional Timing : reports/timing_func.rpt"
echo " Shift Timing      : reports/timing_shift.rpt"
echo " Capture Timing    : reports/timing_capture.rpt"
echo "=========================================================="
