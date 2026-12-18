#!/bin/bash
# ==============================================================================
# Script: run_atpg.sh
# Purpose: Execute Cadence Modus ATPG (Stage 9)
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================================="
echo " Starting Cadence Modus ATPG Generation (Stage 9)"
echo " Base Directory: $BASE_DIR"
echo "=========================================================="

mkdir -p "$SCRIPT_DIR/modus_atpg"
mkdir -p "$SCRIPT_DIR/patterns"

# Combine standard cells, Tessent adk, and memory models into unified techlib
echo "Creating combined tech library..."
cat "$BASE_DIR/libraries/gsclib045_all_v4.8/GSCLIB045/verilog/slow_vdd1v0_basicCells.v" \
    "$BASE_DIR/libraries/standard_cells/verilog/adk.v" \
    "$BASE_DIR/libraries/memories/ram_256x16A.v" \
    > "$SCRIPT_DIR/modus_atpg/techlib_combined.v"

# Ensure test netlist matches synthesis netlist
cp -f "$BASE_DIR/05_synth/netlist_scan.v" "$SCRIPT_DIR/modus_atpg/uart_spi_bridge.test_netlist.v"

# Restore master runmodus.atpg.tcl (prevents Genus write_dft_atpg from overwriting techlib_combined.v)
cp -f "$SCRIPT_DIR/runmodus.atpg.tcl" "$SCRIPT_DIR/modus_atpg/runmodus.atpg.tcl"

# Run Cadence Modus ATPG (with < /dev/null to prevent interactive hanging)
cd "$SCRIPT_DIR/modus_atpg"
csh -c "source /home/install/cshrc && modus -file runmodus.atpg.tcl -log modus.log < /dev/null"

# Copy generated patterns if available
if [ -d "$SCRIPT_DIR/modus_atpg/testresults/verilog" ]; then
    cp -rf "$SCRIPT_DIR/modus_atpg/testresults/verilog/"* "$SCRIPT_DIR/patterns/" 2>/dev/null || true
fi

# Extract Coverage Report Summary
python3 -c "
import re
with open('modus.log', 'r') as f:
    text = f.read()
matches = re.findall(r'(\*{20,}\s+Testmode Statistics: FULLSCAN.*?\*{20,})', text, re.DOTALL)
if matches:
    with open('$SCRIPT_DIR/coverage_report.txt', 'w') as out:
        out.write(matches[-1] + '\n')
    print('Fault coverage report saved to $SCRIPT_DIR/coverage_report.txt')
"

echo "=========================================================="
echo " Cadence Modus ATPG Completed Successfully"
echo " Fault Coverage Report: $SCRIPT_DIR/coverage_report.txt"
echo " Generated Patterns:    $SCRIPT_DIR/patterns/"
echo "=========================================================="
