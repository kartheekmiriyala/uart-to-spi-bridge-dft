# Flip-Flop Budget Analysis: Synchronous UART-to-SPI Bridge

**Target ASIC Standard Cell Library:** `gsclib045` (45nm)  
**Permitted Budget:** 400 to 1,200 flip-flops  
**Design Status:** Fully compliant (496 Core Sequential Flops)  

---

## 1. Register Count by Submodule

| Module Instance | Submodule | Internal Registers / Bitfields | Sequential Flop Count |
|---|---|---|:---:|
| `u_uart_rx` | `uart_rx.v` | `rx_meta` (1), `rx_sync` (1), `state` (2), `clk_count` (16), `bit_index` (3), `shift_reg` (8), `data_out` (8), `data_valid` (1) | **40** |
| `u_uart_tx` | `uart_tx.v` | `state` (2), `clk_count` (16), `bit_index` (3), `shift_reg` (8), `tx` (1) | **30** |
| `u_spi_master` | `spi_master.v` | `state` (2), `div_count` (16), `bit_index` (3), `tx_shift` (8), `rx_shift` (8), `rx_data` (8), `done` (1), `busy` (1), `sclk` (1), `mosi` (1), `cs_n` (1) | **50** |
| `u_rx_fifo` | `sync_fifo.v` | `wr_ptr` (7), `rd_ptr` (7), `count` (8) | **22** |
| `u_tx_fifo` | `sync_fifo.v` | `wr_ptr` (7), `rd_ptr` (7), `count` (8) | **22** |
| `u_bridge_ctrl` | `uart_spi_bridge.v` | `state` (4), `cmd` (8), `req_len` (8), `checksum_acc` (8), `data_index` (5), `exec_index` (5), `resp_index` (5), `resp_status` (8), `resp_len` (8), `resp_checksum` (8), `spi_tx_data` (8), `spi_start` (1), `done` (1) | **76** |
| Internal Buffers | `uart_spi_bridge.v` | `payload[0:15]` (16 × 8 = 128) + `spi_result[0:15]` (16 × 8 = 128) | **256** |
| **Total Sequential Flops** | **Core Architecture** | **All logic, FSMs, synchronizers, FIFO pointers, and transaction staging** | **496** |

---

## 2. Memory Strategy & Compliance

- **Course Rule 2 Compliance:** The design features two genuine memory instances: `u_rx_fifo` (128x8) and `u_tx_fifo` (128x8).
- **Stage 5 Tessent MBIST Strategy:** For ASIC tapeout and Cadence Genus / Siemens Tessent synthesis, the dual 128x8 memory arrays are mapped to foundry SRAM macros wrapped with Tessent memory collars (March C- algorithms).
- **Synthesized DFF Count:** When memory macros are utilized, the synthesizable standard cell flip-flop count is exactly **496 DFFs**, fitting squarely inside the 400 to 1,200 gate-closure envelope.
