# Cadence Genus Synthesis & Scan Insertion (`05_synth`)

**Design:** Synchronous UART-to-SPI Bridge (`uart_spi_bridge`)  
**Target Libraries:** Cadence `gsclib045` (`slow_vdd1v0_basicCells.lib`), `ram_256x16A_slow_syn.lib`, and `adk.lib` (`PVT_0P9V_125C`)  
**Clocks:** `50 MHz` (`clk`, 20.0 ns period) and `10 MHz` (`ijtag_tck`, 100.0 ns period)

---

## 1. Pre-MBIST Baseline vs. Post-MBIST & Scan Synthesis Metrics

Metrics extracted directly from [`reports/pre_mbist/qor.rpt`](reports/pre_mbist/qor.rpt), [`reports/qor.rpt`](reports/qor.rpt), [`reports/gates.rpt`](reports/gates.rpt), [`reports/dft_rules.rpt`](reports/dft_rules.rpt), and [`reports/scan_chain_summary.rpt`](reports/scan_chain_summary.rpt):

| Metric | Pre-MBIST Baseline (`reports/pre_mbist/`) | Post-MBIST + Scan (`reports/`) | Notes / Delta |
| :--- | :---: | :---: | :--- |
| **Total Leaf Instances** | **1,921** | **3,800** | +1,879 cells (MBIST, IJTAG, scan muxes & clock-gating/fix buffers) |
| **Sequential Instance Count (`qor.rpt`)** | **473** | **731** | Includes 720 scan DFFs, 2 SIB latches, SRAM macros & timing models |
| **Combinational Instance Count (`qor.rpt`)** | **1,448** | **3,069** | +1,621 combinational cells |
| **Total Cell Area (`area.rpt`)** | **82,877.047 µm²** | **87,546.179 µm²** | +4,669.13 µm² (+5.63% total area incl. 77,866.28 µm² dual SRAMs) |
| **Setup Timing Slack (Functional, 50 MHz)** | **+13.707 ns** | **+7.024 ns** | 0 violating paths (`TNS = 0.0 ps`) |
| **DFT Rule Violations (`dft_rules.rpt`)** | N/A | **0 violations** | Resolved via `fix_dft_violations` prior to `syn_generic` |
| **Scan Flip-Flops Stitched** | 0 | **720 / 720 (100%)** | `sff` (277), `sffr` (406), `sffs` (6), `nck_sff` (3), `nck_sffr` (27), `nck_sffs` (1) |

---

## 2. Scan Chain Topology (`design.scandef` & `scan_chain_summary.rpt`)

| Chain | Scan In / Scan Out | Clock Domain & Edge | Length |
| :---: | :--- | :--- | :---: |
| `AutoChain_1` | `DFT_sdi_1` → `DFT_sdo_1` | `clk` (rising) | **670** |
| `AutoChain_2` | `DFT_sdi_2` → `DFT_sdo_2` | `ijtag_tck` (falling) | **29** |
| `AutoChain_3` | `DFT_sdi_3` → `DFT_sdo_3` | `ijtag_tck` (rising) | **21** |
| **Total** | **3 Chains** | **Muxed Scan (`SE` active-high)** | **720** |

---

## 3. Multi-Mode SDC Timing Closure

Evaluated via [`scripts/report_timing_modes.tcl`](scripts/report_timing_modes.tcl) (`genus_modes.log`):

1. **Functional Mode (`sdc/func.sdc`, 50 MHz / 20.0 ns):** Worst slack **+7,024 ps (+7.024 ns)**, `0` violating paths ([`reports/timing_func.rpt`](reports/timing_func.rpt)).
2. **Scan Shift Mode (`sdc/shift.sdc`, 20 MHz / 50.0 ns, `SE=1`, `TM=1`):** Worst slack **+21,478 ps (+21.478 ns)**, `0` violating paths ([`reports/timing_shift.rpt`](reports/timing_shift.rpt)).
3. **Scan Capture Mode (`sdc/capture.sdc`, 50 MHz / 20.0 ns, `SE=0`, `TM=1`):** Worst slack **+7,024 ps (+7.024 ns)**, `0` violating paths ([`reports/timing_capture.rpt`](reports/timing_capture.rpt)).

---

## 4. Reproduction

```bash
cd 05_synth
./run_synth.sh
./run_timing_modes.sh
```
