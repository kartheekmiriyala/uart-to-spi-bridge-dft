# Design Notes, DFT Accounting & Constraints

This document records the architectural choices, formal verification setup, sequential register reconciliation, and static protocol boundaries of `uart_spi_bridge`.

---

## 1. Memory Architecture (`ram_256x16A` vs. Register Buffers)

- **Physical SRAM Macros:** Both the 128x8 RX FIFO (`u_rx_fifo/u_mem/u_sram_macro`) and 128x8 TX FIFO (`u_tx_fifo/u_mem/u_sram_macro`) map to synchronous single-port `ram_256x16A` macros and are wrapped with Tessent MemoryBIST collars and a shared controller (`uart_spi_bridge_rtl1_tessent_mbist_c1_controller`).
- **Small Staging Arrays:** The 16-byte transaction staging arrays (`payload[0:15]` and `spi_result[0:15]`, 128 bits each) inside `uart_spi_bridge.v` are synthesized as standard-cell flip-flops and stitched onto scan chain `AutoChain_1`, avoiding the area/routing overhead of compiling tiny dedicated SRAM macros.

---

## 2. Formal Equivalence Checking Setup (`04_mbist/lec.do`)

- **Reference vs. Revised:** Pre-MBIST RTL (`02_rtl/*.v`) compared against post-MBIST RTL (`04_mbist/post_mbist_rtl/*.v`) in Cadence Conformal 20.20.
- **Black-Boxing:** `add notranslate modules ram_256x16A -both` treats the SRAM macro boundary (`CEN`, `WEN`, `A[7:0]`, `D[15:0]`, `Q[15:0]`) as identical black-box compare points.
- **Test Constraints:** Only IEEE 1687 IJTAG test pins (`ijtag_reset`, `ijtag_tck`, `ijtag_si`, `ijtag_ce`, `ijtag_se`, `ijtag_ue`, and SIB select registers) are held inactive on `-revised`. Zero functional ports are constrained or ignored.
- **Result:** **543 / 543 Equivalent** (`6` PO, `535` DFF, `2` BBOX), `0` Non-equivalent, `0` Aborts ([`04_mbist/lec.log`](04_mbist/lec.log)).

---

## 3. Post-Synthesis Sequential Accounting & Scan Chains

Cross-referencing [`05_synth/reports/qor.rpt`](05_synth/reports/qor.rpt), [`gates.rpt`](05_synth/reports/gates.rpt), [`dft_rules.rpt`](05_synth/reports/dft_rules.rpt), and [`scan_registers.rpt`](05_synth/reports/scan_registers.rpt):

- **Total Leaf Cells:** `3,800` (`adk_typ`: `3,224`, `slow_vdd1v0` / `gsclib045`: `574`, `ram_256x16_slow`: `2`).
- **DFT Rule Check:** **`0` violations** (`fix_dft_violations -async_set -async_reset -clock -test_control TM -scan_clock_pin [get_ports clk] -rise`).
- **Scan Flip-Flops (`720` total = `100%` of DFT-eligible registers):**
  - Cell types (`gates.rpt`): `sff` (`277`), `sffr` (`406`), `sffs` (`6`), `nck_sff` (`3`), `nck_sffr` (`27`), `nck_sffs` (`1`).
  - Scan chains (`scan_chain_summary.rpt` & `design.scandef`):
    - `AutoChain_1` (`DFT_sdi_1 -> DFT_sdo_1`): **670** flops (`clk` rising edge)
    - `AutoChain_2` (`DFT_sdi_2 -> DFT_sdo_2`): **29** flops (`ijtag_tck` falling edge)
    - `AutoChain_3` (`DFT_sdi_3 -> DFT_sdo_3`): **21** flops (`ijtag_tck` rising edge)
- **Non-Scan / Special Elements (`scan_registers.rpt`):**
  - `2` level-sensitive IJTAG SIB retiming latches (`nlatch`: `sib_mbist_inst_retiming_so_reg`, `sib_sti_inst_retiming_so_reg`).
  - `2` `ram_256x16A` SRAM macros (tested via MBIST).
  - `4` integrated clock-gating cells (`cgand`) and `3` reset synchronizer cells (`sync_cell_rst`).

---

## 4. ATPG Coverage & Protocol Boundaries

- **Fault Coverage Breakdown:** `29,124` tested, `87` possibly tested, `40` redundant, `359` untested out of `29,610` active FULLSCAN faults (**98.36% `%TCov`**, **98.49% `%ATCov`**). See [`06_atpg/undetected_analysis.md`](06_atpg/undetected_analysis.md) for the itemized fault-bin breakdown.
- **SPI Mode:** Hardware SPI master implements **Mode 0** (`CPOL = 0`, `CPHA = 0`, MSB-first). Modes 1–3 are not implemented.
- **UART Flow Control:** Hardware RTS/CTS signals are omitted; host transfers rely on the 128-byte RX FIFO depth and 16-byte max packet payload limit.
