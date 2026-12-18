#!/bin/bash
# ==============================================================================
# Script: run_gatesim.sh
# Purpose: Execute Gate-Level Vector Simulation on Scan Netlist (Stage 9)
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================================="
echo " Starting Gate-Level Vector Simulation (Stage 9)"
echo " Base Directory: $BASE_DIR"
echo "=========================================================="

WORKDIR="$BASE_DIR/06_atpg/modus_atpg"

# Execute Cadence Xcelium Gate-Level Simulation
csh -c "source /home/install/cshrc && \
    /home/install/XCELIUM2009/tools/bin/xrun \
       +access+rwc \
       +xmstatus \
       +xm64bit \
       +TESTFILE1=$WORKDIR/testresults/verilog/VER.FULLSCAN.uart_spi_bridge_atpg.data.scan.ex1.ts1.verilog \
       +TESTFILE2=$WORKDIR/testresults/verilog/VER.FULLSCAN.uart_spi_bridge_atpg.data.logic.ex1.ts2.verilog \
       +HEARTBEAT \
       +FAILSET \
       +xmtimescale+1ns/1ps \
       +xmoverride_timescale \
       +xmseq_udp_delay+2ps \
       +libext+.v+.V+.z+.Z+.gz \
       +xmlibdirname=$WORKDIR/Inca_libs_gatesim \
       -l $SCRIPT_DIR/gatesim.log \
       -v $WORKDIR/techlib_combined.v \
       $WORKDIR/uart_spi_bridge.test_netlist.v \
       $WORKDIR/testresults/verilog/VER.FULLSCAN.uart_spi_bridge_atpg.mainsim.v"

echo "=========================================================="
echo " Gate-Level Simulation Complete"
echo " Log output: $SCRIPT_DIR/gatesim.log"
echo " Check for zero miscompares in gatesim.log"
echo "=========================================================="
