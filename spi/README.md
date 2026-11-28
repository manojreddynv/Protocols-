# SPI Master Controller (Mode 0) — Verilog HDL

## Overview
This project implements an **SPI (Serial Peripheral Interface) Master** using **Verilog HDL** operating in **SPI Mode 0 (`CPOL = 0`, `CPHA = 0`)**. The design supports full-duplex, MSB-first communication between the SPI Master and a simulated SPI Slave through a Verilog testbench. Functionality and cycle-accurate timing have been verified using simulation and waveform analysis in **EDA Playground**.

---

## Architecture Block Diagram
```text
                       +---------------------------------------+
                       |           SPI Master (Mode 0)         |
  clk (100MHz) ------->|                                       |
  rst_n -------------->|  +---------------+   +-------------+  |------> sclk (1MHz)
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
- **Parameterized Data Width:** Configurable data transfer width (default: 8-bit).
- **Configurable SPI Clock Divider:** Generates a `1 MHz` `SCLK` from a `100 MHz` system clock (`100 MHz / (2 × 50) = 1 MHz`).
- **FSM-Based Controller:** Clean finite-state machine managing chip select (`cs_n`), clock generation, bit counting, and status flags (`busy`, `done`).
- **MSB-First Data Transmission:** Standard Most Significant Bit first serial shifting.
- **Waveform Verification:** Verified via testbench simulation in EDA Playground (EPWave).

---

## Project Files
```text
SPI/
├── spi_master.v    # SPI Master RTL module
├── spi_tb.v        # Testbench with simulated SPI Slave
├── waveform.png    # Simulation waveform output (EPWave)
└── README.md       # Project documentation
```

---

## SPI Mode 0 Timing
- **SCLK Idle State (`CPOL = 0`):** `LOW` (`0`)
- **Clock Phase (`CPHA = 0`):**
  - **Rising Edge (`0 → 1`):** Sample / Read data
  - **Falling Edge (`1 → 0`):** Shift / Change data
- **First Bit Setup:** The initial MSB is placed on `MOSI` when `cs_n` goes `LOW` so it is stable before the first rising edge.

---

## Waveform Analysis
The simulation waveform confirms that:
- `cs_n` goes `LOW` before communication starts and returns `HIGH` after the transfer completes.
- `sclk` toggles at `1 MHz` only during active data transfer (`sclk_en = 1`).
- **MOSI** changes on the **falling edge** (Master transmits on falling edge; Slave samples input on rising edge).
- **MISO** changes on the **falling edge** (Slave transmits on falling edge; Master samples input on rising edge).
- Both Master and Slave sample incoming data on the **rising edge** of `sclk`.
- `busy` signal remains `HIGH` throughout the entire transfer.
- `done` signal pulses `HIGH` for one clock cycle after completion when `rx_data` latches the received byte.
- The received data exactly matches the transmitted data.

---

## Simulation Result

| Master Sent (`tx_data`) | Slave Received (`slave_rx_data`) | Slave Sent (`slave_tx_data`) | Master Received (`rx_data`) | Status |
| :---: | :---: | :---: | :---: | :---: |
| `0xA5` | `0xA5` | `0x3C` | `0x3C` | Pass |

The transmitted and received data matched successfully.

---

## Simulation Waveform
![Simulation Waveform](spi_waveform.png)
![Simulation Waveform](spi_waveform1.png)

---

## What I Learned
During this project, I learned:
- Fundamentals of the SPI communication protocol.
- Difference between clock polarity (`CPOL`) and clock phase (`CPHA`).
- SPI Mode 0 timing rules and full-duplex serial communication.
- FSM-based SPI Master RTL architecture.
- Clock divider implementation for generating the SPI serial clock (`SCLK`).
- Shift-register-based parallel-to-serial and serial-to-parallel data conversion.
- Synchronous edge detection using rising and falling clock edges (`sclk_rise` and `sclk_fall`).
- Verilog RTL design, testbench development, and waveform debugging in EDA Playground.
