# ==============================================================================
# Makefile: Capstone Edition 4 Master Build and Verification Flow
# Design: T02_uart_spi_bridge (Synchronous UART-to-SPI Bridge)
# Deliverables: make rtl-sim | mbist | lec | synth | atpg | gatesim
# ==============================================================================

RTL_SRCS = 02_rtl/mem_wrapper.v 02_rtl/sync_fifo.v 02_rtl/uart_rx.v 02_rtl/uart_tx.v 02_rtl/spi_master.v 02_rtl/uart_spi_bridge.v
TB_SRCS  = 03_tb/ram_256x16A.v 03_tb/tb_uart_spi_bridge.v
SIM_DIR  = out/T02
SIM_BIN  = $(SIM_DIR)/tb.vvp
LOCAL_BIN = sim_bridge

.PHONY: all sim rtl-sim questa golden-ref mbist lec synth atpg gatesim clean help

# Default target runs stage 3 RTL simulation and writes 03_tb/sim.log
all: rtl-sim

# Stage 3 RTL Simulation (Required target: rtl-sim; uses Icarus if present, else QuestaSim)
rtl-sim:
	@if command -v iverilog >/dev/null 2>&1; then \
		mkdir -p $(SIM_DIR) 2>/dev/null || true; \
		iverilog -o $(SIM_BIN) $(RTL_SRCS) $(TB_SRCS); \
		cp $(SIM_BIN) $(LOCAL_BIN) 2>/dev/null || true; \
		vvp $(SIM_BIN) | tee 03_tb/sim.log; \
	elif command -v vsim >/dev/null 2>&1; then \
		vsim -c -do 03_tb/run.do | tee 03_tb/sim.log; \
	elif [ -f "/home/mentor/test.cshrc" ]; then \
		csh -c "source /home/mentor/test.cshrc && vsim -c -do 03_tb/run.do" | tee 03_tb/sim.log; \
	else \
		echo "ERROR: Neither iverilog nor QuestaSim (vsim) found."; exit 1; \
	fi

sim: rtl-sim

# Regenerate Golden Reference Vectors (Stage 1)
golden-ref:
	@if command -v python3 >/dev/null 2>&1; then \
		python3 01_spec/golden_ref.py; \
	else \
		python 01_spec/golden_ref.py; \
	fi

# QuestaSim / ModelSim Batch Simulation
questa:
	@if command -v vsim >/dev/null 2>&1; then \
		vsim -c -do 03_tb/run.do; \
	elif [ -f "/home/mentor/test.cshrc" ]; then \
		csh -c "source /home/mentor/test.cshrc && vsim -c -do 03_tb/run.do"; \
	else \
		echo "ERROR: QuestaSim (vsim) not found."; exit 1; \
	fi

# Stage 5 MBIST (Tessent MemoryBIST)
mbist:
	cd 04_mbist && ./run_mbist.sh

# Stage 6 Logic Equivalence Check (Conformal LEC)
lec:
	cd 04_mbist && ./run_lec.sh

# Stage 7 Synthesis with Scan Insertion (Cadence Genus)
synth:
	cd 05_synth && ./run_synth.sh && ./run_timing_modes.sh

# Stage 9 ATPG & Fault Coverage (Cadence Modus)
atpg:
	cd 06_atpg && ./run_atpg.sh

# Stage 9 Gate-Level Simulation (Cadence Xcelium / QuestaSim)
gatesim:
	cd 07_gatesim && ./run_gatesim.sh

clean:
	rm -rf out work transcript vsim.wlf $(LOCAL_BIN) $(LOCAL_BIN).exe dump.vcd sim.vcd 03_tb/sim.log
