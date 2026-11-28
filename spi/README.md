# SPI Master Controller (Mode 0) — Verilog HDL

## Overview
This project implements an **SPI (Serial Peripheral Interface) Master** in **Verilog HDL (IEEE 1364)** operating in **SPI Mode 0 (`CPOL = 0`, `CPHA = 0`)**. The design supports full-duplex, MSB-first serial communication with a synchronous active-low reset (`rst_n`), parameterized data width, and a configurable clock divider. Functional correctness and cycle-accurate timing have been verified against a self-checking SPI Slave testbench in **EDA Playground**, alongside post-synthesis static timing analysis (`sky130` cell library).

---

## Architecture Block Diagram
```text
                       +---------------------------------------+
                       |           SPI Master (Mode 0)         |
  clk (100MHz) ------->|                                       |
  rst_n (Sync) ------->|  +---------------+   +-------------+  |------> sclk (1MHz)
  start -------------->|  | Clock Divider |-->|    Edge     |  |
  tx_data[7:0] ------->|  |  (CLK_DIV=50) |   |  Detector   |  |------> cs_n
                       |  +---------------+   +------+------+  |
  rx_data[7:0] <-------|                             |         |------> mosi
  busy <---------------|  +--------------------------v------+  |
  done <---------------|  |   FSM Controller & Shift Regs   |  |<------ miso
                       |  |   (IDLE -> SHIFT -> DONE_ST)    |  |
                       |  +---------------------------------+  |
                       +---------------------------------------+
```

---

## Features
- **SPI Mode 0 (`CPOL = 0`, `CPHA = 0`):** Idle-low clock with rising-edge sampling and falling-edge shifting.
- **Full-Duplex Communication:** Simultaneous transmission (`MOSI`) and reception (`MISO`).
- **Parameterized Design:** Configurable `DATA_WIDTH` (default: `8`), `CLK_DIV` (default: `50`), and `CNT_WIDTH` (default: `6`).
- **Configurable SPI Clock Divider:** Generates a `1 MHz` `SCLK` from a `100 MHz` system clock (`100 MHz / (2 × 50) = 1 MHz`).
- **FSM-Based Controller:** Clean 3-state finite-state machine (`IDLE`, `SHIFT`, `DONE_ST`) managing chip select (`cs_n`), clock enable (`sclk_en`), bit counting, and status flags (`busy`, `done`).
- **Synchronous Active-Low Reset (`rst_n`):** Cleanly initializes all sequential registers on `posedge clk` with zero setup or hold violations.
- **MSB-First Transmission:** Standard Most Significant Bit first parallel-to-serial and serial-to-parallel shifting.

---

## Project Files
```text
SPI/
├── spi_master.v    # SPI Master RTL module (Mode 0, synchronous reset)
├── spi_tb.v        # Self-checking testbench with simulated SPI Slave
├── waveform.png    # Simulation waveform output (EPWave)
└── README.md       # Project documentation
```

---

## Module Interface & Parameters

### Parameters
| Parameter | Default | Description |
| :--- | :---: | :--- |
| `DATA_WIDTH` | `8` | Width of the SPI transfer frame in bits |
| `CLK_DIV` | `50` | Clock divider factor (`f_SCLK = f_CLK / (2 × CLK_DIV)`) |
| `CNT_WIDTH` | `6` | Bit-width of the clock divider counter (`>= $clog2(CLK_DIV)`) |

### Ports
| Port | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `clk` | Input | 1 | System clock (`100 MHz`) |
| `rst_n` | Input | 1 | Synchronous active-low reset |
| `start` | Input | 1 | Single-cycle pulse to initiate SPI transfer |
| `tx_data` | Input | `DATA_WIDTH` | Parallel transmit byte loaded when `start` asserts |
| `rx_data` | Output | `DATA_WIDTH` | Parallel received byte latched upon completion |
| `busy` | Output | 1 | High while an SPI transaction is in progress |
| `done` | Output | 1 | Single-cycle pulse asserted when `rx_data` is valid |
| `sclk` | Output | 1 | SPI serial clock (`1 MHz`, idles `LOW`) |
| `mosi` | Output | 1 | Master Out Slave In serial data line |
| `miso` | Input | 1 | Master In Slave Out serial data line |
| `cs_n` | Output | 1 | Active-low Chip Select |

---

## SPI Mode 0 Timing
- **SCLK Idle State (`CPOL = 0`):** `LOW` (`0`)
- **Clock Phase (`CPHA = 0`):**
  - **Rising Edge (`0 → 1`):** Sample / Read data (`sclk_rise`)
  - **Falling Edge (`1 → 0`):** Shift / Change data (`sclk_fall`)
- **Initial Bit Setup:** The first MSB (`tx_data[DATA_WIDTH-1]`) is placed on `MOSI` when `cs_n` goes `LOW` so it is stable before the first rising clock edge.

---

## Waveform Analysis
The simulation waveform confirms that:
- `cs_n` goes `LOW` before communication starts and returns `HIGH` after the 8-bit transfer completes.
- `sclk` toggles at `1 MHz` only during active data transfer (`sclk_en = 1`).
- **MOSI** changes on the **falling edge** (Master transmits on falling edge; Slave samples input on rising edge).
- **MISO** changes on the **falling edge** (Slave transmits on falling edge; Master samples input on rising edge).
- Both Master and Slave sample incoming data on the **rising edge** of `sclk`.
- `busy` signal remains `HIGH` throughout the entire transfer.
- `done` signal pulses `HIGH` for one clock cycle after completion when `rx_data` latches the received byte.
- The received data exactly matches the transmitted data.

---

## Simulation & Synthesis Results

### Functional Simulation (EDA Playground / EPWave)
| Master Sent (`tx_data`) | Slave Received (`slave_rx_data`) | Slave Sent (`slave_tx_data`) | Master Received (`rx_data`) | Status |
| :---: | :---: | :---: | :---: | :---: |
| `0xA5` | `0xA5` | `0x3C` | `0x3C` | Pass |

### Static Timing & Resource Summary (100 MHz Target, Open Sky130 Library)
| Metric | Result | Status |
| :--- | :---: | :---: |
| **Target Clock Period** | `10.0 ns` (`100.0 MHz`) | Met |
| **Maximum Frequency (`FMAX`)** | `497.0 MHz` | Pass |
| **Worst Setup Slack** | `+7.990 ns` | Pass |
| **Worst Hold Slack** | `+80 ps` | Pass |
| **Total Logic Cells** | `151` | — |
| **Estimated Power** | `187.0 µW` | — |

---

## Simulation Waveform
![Simulation Waveform](spi_waveform.png)
![Simulation Waveform](spi_waveform1.png)

---

## What I Learned
During this project, I learned:
- Fundamentals of the SPI communication protocol and full-duplex serial data exchange.
- Difference between clock polarity (`CPOL`) and clock phase (`CPHA`), and SPI Mode 0 timing rules.
- FSM-based SPI Master RTL architecture (`IDLE` → `SHIFT` → `DONE_ST`).
- Clock divider implementation for generating the SPI serial clock (`SCLK`).
- Shift-register-based parallel-to-serial and serial-to-parallel data conversion.
- Synchronous edge detection using rising and falling clock edges (`sclk_rise` and `sclk_fall`).
- Synchronous vs. asynchronous reset tradeoffs in RTL synthesis and static timing closure (setup/hold slack).
- Verilog RTL design, self-checking testbench development, and waveform debugging in EDA Playground.
