#!/bin/bash
# ==============================================================================
# Script: run_synth.sh
# Purpose: Execute Cadence Genus synthesis & scan insertion (Stage 7)
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================================="
echo " Starting Cadence Genus Synthesis & Scan Insertion (Stage 7)"
echo " Base Directory: $BASE_DIR"
echo "=========================================================="

mkdir -p reports outputs

csh -c "source /home/install/cshrc && cd '$SCRIPT_DIR' && genus -batch -files scripts/synth.tcl -log reports/genus_synth.log"

echo "=========================================================="
echo " Cadence Genus Synthesis & Scan Insertion Finished."
echo " Reports located in: reports/"
echo " Netlist: netlist_scan.v"
echo " Scandef: design.scandef"
echo "=========================================================="
