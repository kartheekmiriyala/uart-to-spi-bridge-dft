#!/bin/bash
set -e
# One-Command Testbench Execution for Linux / macOS / WSL (Numbered Directory Layout)
# Capstone Edition 4 Deliverable (Stage 4 Memory Integration)

mkdir -p out/T02

# Auto-locate foundry memory model (ram_256x16A.v) or use standalone model in 03_tb/
MEM_SRC=""
for p in "03_tb/ram_256x16A.v" "../libraries/memories/ram_256x16A.v" "../library/memories/ram_256x16A.v" "libraries/memories/ram_256x16A.v" "library/memories/ram_256x16A.v" "/home/mentor/adk/memories/ram_256x16A.v"; do
    if [ -f "$p" ]; then
        MEM_SRC="$p"
        break
    fi
done

echo "Compiling UART-to-SPI Bridge with Icarus Verilog..."
if [ -n "$MEM_SRC" ]; then
    echo "Including SRAM macro model: $MEM_SRC"
    iverilog -o out/T02/tb.vvp "$MEM_SRC" 02_rtl/mem_wrapper.v 02_rtl/sync_fifo.v 02_rtl/uart_rx.v 02_rtl/uart_tx.v 02_rtl/spi_master.v 02_rtl/uart_spi_bridge.v 03_tb/tb_uart_spi_bridge.v
else
    iverilog -o out/T02/tb.vvp 02_rtl/mem_wrapper.v 02_rtl/sync_fifo.v 02_rtl/uart_rx.v 02_rtl/uart_tx.v 02_rtl/spi_master.v 02_rtl/uart_spi_bridge.v 03_tb/tb_uart_spi_bridge.v
fi

cp out/T02/tb.vvp sim_bridge 2>/dev/null || true
echo "Running verification testbench in vvp..."
vvp out/T02/tb.vvp | tee 03_tb/sim.log
