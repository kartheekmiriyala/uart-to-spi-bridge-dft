# Stage 06 & 09: Automatic Test Pattern Generation (Cadence Modus)

**Design:** `uart_spi_bridge` (Team T02 — Approved Design #07)  
**ATPG Tool:** Cadence Modus DFT Software Solution (Version 20.12-s002_1)  
**Execution Host:** `l210.vlsilab.iiitdm.ac.in`  

---

## Deliverables Summary

- **Master Modus Script:** [`runmodus.atpg.tcl`](runmodus.atpg.tcl) (synced to `modus_atpg/runmodus.atpg.tcl` by `run_atpg.sh`)
- **One-Command Runner:** [`run_atpg.sh`](run_atpg.sh)
- **Coverage Report:** [`coverage_report.txt`](coverage_report.txt)
- **Binned Undetected Fault Analysis:** [`undetected_analysis.md`](undetected_analysis.md)
- **Generated Test Patterns:** [`patterns/`](patterns/)
  - `VER.FULLSCAN.uart_spi_bridge_atpg.mainsim.v` (Main Verilog testbench)
  - `VER.FULLSCAN.uart_spi_bridge_atpg.data.scan.ex1.ts1.verilog` (Scan chain integrity test)
  - `VER.FULLSCAN.uart_spi_bridge_atpg.data.logic.ex1.ts2.verilog` (Static logic stuck-at test vectors)
  - `cycleMap.FULLSCAN.uart_spi_bridge_atpg` (Cycle mapping database)

---

## Key ATPG Metrics

| Metric | Result |
| :--- | :--- |
| **Fault Model** | Stuck-At (Fullscan static logic test) |
| **Total Active Faults (FULLSCAN)** | **29,610** |
| **Tested Faults** | **29,124** |
| **Test Coverage (%TCov)** | **98.36%** |
| **Adjusted Test Coverage (%ATCov)** | **98.49%** |
| **Scan Flop Coverage** | **720 / 720 registers (100.0%)** |
| **Total Test Patterns** | **309 test sequences** (1 scan chain integrity + 308 logic) |
| **Total Simulation Cycles** | **1,239 cycles** |
| **Gate-Level Simulation Result** | **PASS — 222,881 compares, 0 mismatches, 0 errors** |

---

## How to Reproduce

On the lab server (`l210.vlsilab.iiitdm.ac.in`):

```bash
cd 06_atpg
chmod +x run_atpg.sh && ./run_atpg.sh
```

Or via Makefile:
```bash
make atpg
```
