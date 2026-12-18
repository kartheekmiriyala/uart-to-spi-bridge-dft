# Stage 07 & 09: Gate-Level Vector Simulation (Cadence Xcelium & QuestaSim)

**Design:** `uart_spi_bridge` (Team T02 — Approved Design #07)  
**Simulator:** Cadence Xcelium Simulator (Version 20.09-s012) & Mentor QuestaSim  
**Execution Host:** `l210.vlsilab.iiitdm.ac.in`  

---

## 1. Deliverables Summary

- **Simulation Execution Script:** [`run_gatesim.sh`](run_gatesim.sh)
- **QuestaSim DO Script:** [`run.do`](run.do)
- **Full Simulation Log:** [`gatesim.log`](gatesim.log) (Proves **0 mismatches across 222,881 compares**)

---

## 2. Gate-Level Simulation Signoff Results

Simulated on the final scan-stitched gate-level netlist (`05_synth/netlist_scan.v`) using TSMC 45nm `gsclib045`, Mentor ADK, and synchronous SRAM models:

```text
================================================================================
INFO (TVE-209): Cumulative Results: 
                      Number of Files Simulated:  2 
                      Total Number of Cycles:     1239 
                      Total Number of Tests:      309 
                        - Total Passed Tests:     309 
                        - Total Failed Tests:     0 
                      Total Number of Compares:   222881 
                        - Total Good Compares:    222881 
                        - Total Miscompares:      0 

Simulation complete via $finish(1) at time 99120 NS + 0
================================================================================
VERDICT: 100% PASS (Zero Mismatches)
```

---

## 3. How to Reproduce

On the lab server (`l210.vlsilab.iiitdm.ac.in`):

```bash
cd 07_gatesim
chmod +x run_gatesim.sh && ./run_gatesim.sh
```

Or via master Makefile:
```bash
make gatesim
```
