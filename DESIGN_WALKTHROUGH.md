# Design Walkthrough & Interview Guide: Synchronous UART-to-SPI Bridge

This walkthrough explains the **Synchronous UART-to-SPI Bridge** (`uart_spi_bridge`) end-to-end—covering the protocol framing, dual-SRAM FIFO design, and every DFT transformation from RTL (`496` core flops) to ATPG (`98.36%` stuck-at coverage, `0` gate-level miscompares).

---

## 1. System Dataflow & Protocol Architecture

The bridge translates asynchronous host serial commands (`uart_rx_i`) into synchronous **SPI Mode 0** transactions (`spi_cs_n`, `spi_sclk`, `spi_mosi`, `spi_miso`) and streams framed status/readback packets back over `uart_tx_o`.

```text
  Host UART                     UART-to-SPI Bridge (50 MHz Single Clock)                     SPI Slave
 ───────────     ┌──────────────────────────────────────────────────────────────────┐      ────────────
  uart_rx_i ───► │ uart_rx (16x oversample + 2-FF CDC) ─► RX FIFO (ram_256x16A)     │
                 │                                              │                   │
                 │                                              ▼                   │
                 │               12-State Packet Controller FSM & Checksum ALU      │ ───► spi_cs_n
                 │               • CMD_WRITE (0x01) / READ (0x02)                   │ ───► spi_sclk
                 │               • CMD_TRANSCEIVE (0x03) / STATUS (0x04)            │ ───► spi_mosi
                 │                                              │                   │ ◄─── spi_miso
                 │                                              ▼                   │
  uart_tx_o ◄─── │ uart_tx (8-N-1 framing) ◄──────────── TX FIFO (ram_256x16A)      │
                 └──────────────────────────────────────────────────────────────────┘
```

### Request & Response Framing
- **Host Request (`uart_rx_i`):** `[SYNC: 0xA5] [CMD] [LEN (1..16)] [DATA_0..DATA_{N-1}] [CHKSUM]`
- **Bridge Response (`uart_tx_o`):** `[SYNC: 0x5A] [STATUS] [LEN] [DATA_0..DATA_{M-1}] [CHKSUM]`
  - `STATUS = 0x00`: OK
  - `STATUS = 0xEE`: Checksum mismatch (`(CMD + LEN + sum(DATA)) & 0xFF`)
  - `STATUS = 0xFE`: Invalid command opcode

---

## 2. How the Single-Port SRAM FIFOs Work (`sync_fifo.v` + `mem_wrapper.v`)

Why couldn't we just wire `ram_256x16A` directly to the UART RX and controller?
1. `ram_256x16A` is a **1RW single-port synchronous SRAM** (`256 x 16` bits) with **1 clock cycle of read latency** (`q_reg <= mem[A]`) and only **one address port** (it cannot read and write simultaneously in the same cycle).
2. `uart_rx` emits single-cycle `data_valid` strobes that cannot be stalled.

**Solution in [`02_rtl/sync_fifo.v`](02_rtl/sync_fifo.v) & [`02_rtl/mem_wrapper.v`](02_rtl/mem_wrapper.v):**
- **Address/Width Adaptation (`mem_wrapper.v`):** Maps 128-entry byte storage onto the lower half of `ram_256x16A` (`A[7:0] = {1'b0, addr[6:0]}`, `D[15:0] = {8'h00, din}`, `dout = Q[7:0]`).
- **First-Word Fall-Through (FWFT) Staging Buffer:** Keeps the next byte pre-fetched in an output staging register (`out_reg`) so consumers read `dout` immediately with zero bubble cycles.
- **Write-Priority Arbitration:** If a UART push and FSM pop collide on the same cycle, the write gets immediate access to the single SRAM port while the pop consumes the already-staged `out_reg`.

---

## 3. End-to-End DFT Flow & Key Engineering Fixes

### Stage 1–3: RTL Verification vs. Python Golden Model
- [`01_spec/golden_ref.py`](01_spec/golden_ref.py) builds 26 transactions (6 directed corner cases including 16-byte max burst, bad checksum, invalid opcode, and 20 random transactions), runs a high-level mock SPI peripheral, and exports `stim.hex` (`237` bytes) and `exp.hex` (`206` bytes).
- [`03_tb/tb_uart_spi_bridge.v`](03_tb/tb_uart_spi_bridge.v) drives serial waveforms at `115200` baud and self-checks every UART TX byte, SPI MOSI transfer, `busy` window, and `done` pulse: **206/206 UART bytes, 126/126 SPI transfers, 0 errors**.

### Stage 4–5: Tessent MemoryBIST & Conformal Formal Equivalence
- **Tessent Shell (`04_mbist/insert_mbist.tcl`):** Wraps both `ram_256x16A` instances with collars and a shared MBIST controller controlled over an IEEE 1687 IJTAG network (`bap`, `sib_1`, `sib_2`). Signoff simulation passes **`pass 3 fail 0`** ([`04_mbist/sim.log`](04_mbist/sim.log)).
- **Post-MBIST Functional Sim:** Tying IJTAG pins inactive confirms zero functional regression (`206/206` bytes, `0` errors in [`04_mbist/post_mbist_sim.log`](04_mbist/post_mbist_sim.log)).
- **Conformal LEC ([`04_mbist/lec.do`](04_mbist/lec.do)):** Black-boxes `ram_256x16A` on both Golden (pre-MBIST RTL) and Revised (post-MBIST RTL) and holds `ijtag_reset = 0` on Revised. Result: **543 / 543 Equivalent (`0` Non-eq, `0` Aborts)**.

### Stage 6–7: Resolving DFT DRC Violations & Scan Stitching (`05_synth/scripts/synth.tcl`)
- **The Problem Found:** Initially, 163 registers inside the Tessent MBIST controller failed `check_dft_rules` (`ASYNC-05` on internal `BIST_ASYNC_RESET` and `CLOCK-05` on internal gated BIST clocks), dropping ATPG coverage to `71.29%`.
- **The Fix:** Adding:
  ```tcl
  fix_dft_violations -async_set -async_reset -clock -test_control TM -scan_clock_pin [get_ports clk] -rise
  ```
  *before* `syn_generic`/`syn_map` resolved **all DFT violations (`0` remaining in `dft_rules.rpt`)**, allowing Genus to map **720 / 720 flip-flops (`100%` of edge-triggered registers)** into scannable cells across **3 scan chains**:
  - `AutoChain_1`: `670` flops (`clk` rising edge)
  - `AutoChain_2`: `29` flops (`ijtag_tck` falling edge)
  - `AutoChain_3`: `21` flops (`ijtag_tck` rising edge)
- **Multi-Mode Timing Closure:** Closed setup timing across Functional (`50 MHz`, `+7.024 ns`), Scan Shift (`20 MHz`, `+21.478 ns`), and Scan Capture (`50 MHz`, `+7.024 ns`) with `0` violating paths.

### Stage 8–9: Modus ATPG & Xcelium Gate-Level Verification
- **Cadence Modus ATPG ([`06_atpg/coverage_report.txt`](06_atpg/coverage_report.txt)):** Generated **309 patterns** (1 scan chain test + 308 static stuck-at tests), jumping coverage from `71.29%` to **98.36% `%TCov` / 98.49% `%ATCov`** (`29,124` tested out of `29,610` active FULLSCAN faults).
- **Cadence Xcelium GateSim ([`07_gatesim/gatesim.log`](07_gatesim/gatesim.log)):** Simulated all 309 patterns against `05_synth/netlist_scan.v` (`1,239` cycles), achieving **222,881 / 222,881 good compares** and **`0` miscompares**.

---

## 4. Quick Interview Q&A Reference

- **Q: Why does `sync_fifo` need a skid/staging buffer when backed by `ram_256x16A`?**
  - *A:* `ram_256x16A` is single-port (`1RW`) with a 1-cycle registered read output. Without an output staging buffer, consecutive reads and simultaneous UART-RX writes would stall or collide on the single `A[7:0]` bus.
- **Q: Why did `fix_dft_violations` jump ATPG coverage from 71.29% to 98.36%?**
  - *A:* Without `fix_dft_violations`, internal gated BIST clocks and async resets caused 163 MBIST controller flops to fail DRC rules and stay non-scan, leaving huge logic cones uncontrollable/unobservable during ATPG. Muxing them with `test_mode` (`TM`) made all 720 edge-triggered registers scannable.
- **Q: What makes up the remaining 1.64% untested faults (`359` untested + `40` redundant)?**
  - *A:* As broken down in [`06_atpg/undetected_analysis.md`](06_atpg/undetected_analysis.md), they reside at black-boxed `ram_256x16A` boundary ports (`Q[15:0]`, `A[7] = 0`, `D[15:8] = 0`), functional legs of `test_mode = 1` DFT bypass muxes, and `40` structurally redundant combinational paths.
