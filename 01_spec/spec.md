# Concept & Architecture Specification: Synchronous UART-to-SPI Bridge

**Design Choice:** Approved Design #07 — Synchronous UART-to-SPI Bridge with Hardware Dual FIFOs  
**Course:** VLSI Testing and Design for Testability (Capstone Edition 4)  
**Target ASIC Library:** `gsclib045` (45nm Standard Cell Library)  
**Target Flop Count:** 400 to 1,200 flip-flops  

---

## 1. System Overview

The **Synchronous UART-to-SPI Bridge** is an on-chip communication controller that translates packetized asynchronous serial UART transactions from a host PC/tester into high-speed synchronous Serial Peripheral Interface (SPI) master transactions.

### Key Architectural Features
1. **Single Master Clock Domain:** Entire design runs synchronously at 50 MHz (`clk`), eliminating asynchronous clock crossing hazards in RTL.
2. **Two Genuine Memory Blocks:** Dual 128x8 Synchronous FIFOs:
   - **RX FIFO (128x8):** Buffers incoming UART request bytes before packet parsing.
   - **TX FIFO (128x8):** Buffers SPI response data bytes before serial UART transmission.
3. **Deterministic Control FSM:** 12-state FSM governing frame synchronization, length validation, checksum evaluation, SPI execution, and response framing.
4. **Independent Golden Reference:** Python transaction and SPI mock peripheral model (`01_spec/golden_ref.py`) generating test vectors (`stim.hex` and `exp.hex`).

---

## 2. Interface Protocol Specification

### A. Host-to-Bridge Request Frame (over `uart_rx_i`)
```text
[SYNC: 0xA5] [CMD: 1 byte] [LEN: 1 byte (1-16)] [DATA_0 ... DATA_N-1] [CHKSUM: 1 byte]
```
- **SYNC (1 byte):** Fixed synchronization pattern `0xA5`.
- **CMD (1 byte):**
  - `0x01` (`CMD_WRITE`): Transmit $N$ bytes over SPI MOSI; discard incoming MISO bytes.
  - `0x02` (`CMD_READ`): Transmit $N$ dummy `0x00` bytes over MOSI; capture $N$ bytes from SPI MISO.
  - `0x03` (`CMD_TRANSCEIVE`): Full-duplex transceive; send $N$ payload bytes on MOSI while capturing $N$ bytes on MISO.
  - `0x04` (`CMD_STATUS`): Hardware status query; returns hardware ready flag `0x01`.
- **LEN (1 byte):** Payload byte count $N$ ($1 \le N \le 16$). Packets with $N=0$ or $N > 16$ are discarded.
- **DATA ($N$ bytes):** Transaction payload bytes.
- **CHKSUM (1 byte):** 8-bit modular checksum:  
  $$\text{CHKSUM} = (\text{CMD} + \text{LEN} + \sum_{i=0}^{N-1} \text{DATA}[i]) \pmod{256}$$

### B. Bridge-to-Host Response Frame (over `uart_tx_o`)
```text
[RESP_SYNC: 0x5A] [STATUS: 1 byte] [LEN: 1 byte] [DATA_0 ... DATA_M-1] [CHKSUM: 1 byte]
```
- **RESP_SYNC (1 byte):** Fixed response header `0x5A`.
- **STATUS (1 byte):**
  - `0x00` (`STATUS_OK`): Command verified and completed with zero errors.
  - `0xEE` (`STATUS_CHECKSUM_ERROR`): Injected or received checksum mismatch; transaction aborted.
  - `0xFE` (`STATUS_INVALID_CMD`): Unrecognized command opcode; transaction aborted.
- **LEN (1 byte):** Number of returned data bytes $M$. ($0$ for write/errors, $N$ for read/transceive, $1$ for status).
- **DATA ($M$ bytes):** Captured SPI MISO bytes or status response.
- **CHKSUM (1 byte):** 8-bit modular checksum:  
  $$\text{CHKSUM} = (\text{STATUS} + \text{LEN} + \sum_{i=0}^{M-1} \text{DATA}[i]) \pmod{256}$$

---

## 3. Submodule Specifications

| Module | Filename | Function |
|---|---|---|
| **`uart_rx`** | `02_rtl/uart_rx.v` | 8-N-1 UART receiver @ 115,200 baud with 2-FF CDC synchronizer, midpoint bit sampling (434 clks/bit @ 50 MHz), and glitch filter. |
| **`uart_tx`** | `02_rtl/uart_tx.v` | 8-N-1 UART transmitter with ready/valid handshake. |
| **`spi_master`** | `02_rtl/spi_master.v` | SPI Mode 0 (CPOL=0, CPHA=0, MSB first) master engine with configurable SCLK divider (`CLK_DIV = 4` $\rightarrow$ 6.25 MHz). |
| **`sync_fifo`** | `02_rtl/sync_fifo.v` | Parameterized synchronous dual-pointer FIFO buffer (128x8) with lookahead read. Instantiated twice (`u_rx_fifo`, `u_tx_fifo`). |
| **`uart_spi_bridge`** | `02_rtl/uart_spi_bridge.v` | Top-level bridge controller & 12-state FSM integrating all submodules. |

---

## 4. Reset & Clocking Scheme
- **Master Clock:** 50 MHz system clock (`clk`) distributed to all registers.
- **Reset:** Asynchronous active-low reset (`rst_n`), ensuring clean inference of async reset flops during Cadence Genus synthesis.
- **DFT Compatibility:** Scan chains, scan-enable (`SE`), and test clock bypass paths configured for Stage 7 Genus scan insertion.
