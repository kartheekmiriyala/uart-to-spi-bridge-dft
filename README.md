# Synchronous UART-to-SPI Bridge with Dual SRAM FIFOs & Full DFT Signoff

Synthesizable RTL implementation, self-checking verification environment, and complete ASIC/DFT signoff flow (**Tessent MBIST -> Conformal LEC -> Genus Scan Insertion -> Multi-Mode SDC Timing -> Modus ATPG -> Xcelium Gate-Level Simulation**) for a parameterizable **Synchronous UART-to-SPI Protocol Bridge** (`uart_spi_bridge`).

> **Preparing for a technical walkthrough or interview?** See [`DESIGN_WALKTHROUGH.md`](DESIGN_WALKTHROUGH.md) for a module-by-module hardware guide, protocol packet trace, SRAM FIFO skid-buffer explanation, and DFT debugging breakdown, plus [`DESIGN_NOTES.md`](DESIGN_NOTES.md) for formal verification constraints and undetected-fault binning.

---

## Architecture & Key Capabilities

- **Parameterizable Bridge Core ([`02_rtl/uart_spi_bridge.v`](02_rtl/uart_spi_bridge.v)):**
  - `CLK_FREQ = 50_000_000`, `BAUD_RATE = 115_200` (`16x` oversampled UART RX with dual-flop CDC synchronizer + 8-N-1 UART TX), `SPI_CLK_DIV = 4` (SPI Mode 0 Master), `FIFO_ADDR_WIDTH = 7`.
  - Packetized framing (`0xA5` request sync / `0x5A` response sync) supporting `WRITE` (`0x01`), `READ` (`0x02`), `TRANSCEIVE` (`0x03`), and `STATUS` (`0x04`) commands (1–16 byte payloads) with modular 8-bit checksum validation (`0xEE` checksum error / `0xFE` invalid command responses).
- **Dual Synchronous SRAM FIFOs ([`02_rtl/sync_fifo.v`](02_rtl/sync_fifo.v), [`02_rtl/mem_wrapper.v`](02_rtl/mem_wrapper.v)):**
  - Maps 128x8 RX and TX FIFOs onto two `ram_256x16A` single-port (1RW) SRAM macros with a 2-stage First-Word Fall-Through (FWFT) staging buffer and write-priority arbitration to absorb 1-cycle synchronous read latency.
- **Independent Python Golden Reference ([`01_spec/golden_ref.py`](01_spec/golden_ref.py)):**
  - Generates directed + randomized stimulus (`stim.hex`, 237 bytes across 26 transactions) and expected responses (`exp.hex`, 206 bytes) verified cycle-independently against a mock SPI slave.

![Block Diagram](01_spec/block_diagram.svg)

---

## Verified Signoff Metrics

All metrics below match the committed tool reports and simulation logs verbatim:

| Stage | Tool / Artifact | Verified Result |
| :--- | :--- | :--- |
| **RTL Verification** | Icarus Verilog / QuestaSim ([`03_tb/sim.log`](03_tb/sim.log)) | **206 / 206 UART bytes**, **126 / 126 SPI MOSI transfers**, **26 `done` pulses**, **0 errors (`PASS`)** |
| **Memory BIST** | Siemens Tessent 2022.4 ([`04_mbist/sim.log`](04_mbist/sim.log)) | Dual `ram_256x16A` wrapped via IEEE 1687 IJTAG BAP/SIBs; **`pass 3 fail 0`** signoff simulation |
| **Post-MBIST Sim** | QuestaSim ([`04_mbist/post_mbist_sim.log`](04_mbist/post_mbist_sim.log)) | **206 / 206 UART bytes**, **126 / 126 SPI MOSI transfers**, **0 errors (`PASS`)** |
| **Formal Equivalence** | Cadence Conformal 20.20 ([`04_mbist/lec.log`](04_mbist/lec.log)) | **543 / 543 Equivalent** (`6` PO, `535` DFF, `2` BBOX), **`0` Non-equivalent**, **`0` Aborts** |
| **Baseline Synthesis** | Cadence Genus 20.11 ([`05_synth/reports/pre_mbist/qor.rpt`](05_synth/reports/pre_mbist/qor.rpt)) | `1,921` leaf cells (`473` seq, `1,448` comb), `82,877.05 µm²` cell area, `+13.707 ns` setup slack |
| **Scan Synthesis & DRC** | Cadence Genus 20.11 ([`05_synth/reports/qor.rpt`](05_synth/reports/qor.rpt), [`dft_rules.rpt`](05_synth/reports/dft_rules.rpt), [`scan_chain_summary.rpt`](05_synth/reports/scan_chain_summary.rpt)) | **`0` DFT violations** (`fix_dft_violations`), `3,800` leaf cells, `87,546.18 µm²` cell area, **720 scan flops** across **3 chains** (`670` / `29` / `21`) |
| **Multi-Mode Timing** | Cadence Genus SDC ([`timing_func.rpt`](05_synth/reports/timing_func.rpt), [`timing_shift.rpt`](05_synth/reports/timing_shift.rpt), [`timing_capture.rpt`](05_synth/reports/timing_capture.rpt)) | **Func (50 MHz):** `+7.024 ns` · **Shift (20 MHz):** `+21.478 ns` · **Capture (50 MHz):** `+7.024 ns` (`0` violating paths) |
| **ATPG Coverage** | Cadence Modus 20.12 ([`06_atpg/coverage_report.txt`](06_atpg/coverage_report.txt)) | **309 patterns** (1 scan + 308 logic), **29,124 / 29,610** active faults (**98.36% `%TCov`**, **98.49% `%ATCov`**) |
| **Gate-Level Sim** | Cadence Xcelium 20.09 ([`07_gatesim/gatesim.log`](07_gatesim/gatesim.log)) | **309 / 309 tests**, `1,239` cycles, **222,881 / 222,881 good compares**, **`0` miscompares (`PASS`)** |

---

## Repository Structure

```text
uart-to-spi-bridge-dft/
├── README.md                  # Architecture, signoff summary & reproduction guide
├── DESIGN_WALKTHROUGH.md      # Deep-dive RTL, protocol, FIFO & DFT walkthrough + Q&A
├── DESIGN_NOTES.md            # Memory architecture, LEC constraints, sequential accounting & fault binning
├── Makefile                   # Master build & EDA flow targets
├── run_sim.bat                # Windows one-command Icarus Verilog simulation
├── run_sim.sh                 # Linux/macOS/WSL one-command Icarus Verilog simulation
│
├── 01_spec/                   # Architecture spec, flop budget, SVG diagram, golden_ref.py, stim.hex, exp.hex
├── 02_rtl/                    # Synthesizable Verilog RTL (uart_rx, uart_tx, spi_master, sync_fifo, mem_wrapper, uart_spi_bridge)
├── 03_tb/                     # Self-checking testbench, standalone ram_256x16A behavioral model & verified sim.log
├── 04_mbist/                  # Tessent MBIST script, post-MBIST RTL/ICL/SDC, Conformal LEC script & logs
├── 05_synth/                  # Genus synthesis/scan TCL, func/shift/capture SDCs, design.scandef, netlist_scan.v & reports
├── 06_atpg/                   # Modus ATPG script, pinassign, 309 test patterns, coverage_report.txt & undetected_analysis.md
└── 07_gatesim/                # Xcelium/QuestaSim ATPG vector simulation scripts & 0-miscompare gatesim.log
```

---

## Quick Start (Local RTL Simulation)

### Windows (PowerShell / CMD with Icarus Verilog)
```powershell
.\run_sim.bat
```

### Linux / macOS / WSL
```bash
# Regenerate golden reference vectors (optional)
python3 01_spec/golden_ref.py

# Compile & run RTL verification (Icarus Verilog or QuestaSim)
./run_sim.sh
# or: make rtl-sim
```

### Full ASIC / DFT Flow (EDA Workstation)
```bash
cd 04_mbist   && ./run_mbist.sh && ./run_post_mbist_tb.sh && ./run_lec.sh
cd ../05_synth && ./run_synth.sh && ./run_timing_modes.sh
cd ../06_atpg  && ./run_atpg.sh
cd ../07_gatesim && ./run_gatesim.sh
```

> **Library Note:** Proprietary standard-cell `.lib` / `.gds` files are excluded via `.gitignore`. A standalone behavioral [`03_tb/ram_256x16A.v`](03_tb/ram_256x16A.v) model is included so Stage 3 RTL simulation runs cleanly on any machine without foundry packages.

---

## Authors
- **Kartheek Miriyala** & **Jaswanth** (Team T02)
