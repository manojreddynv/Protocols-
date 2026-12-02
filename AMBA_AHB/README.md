# AMBA AHB-Lite Bus Protocol 

A modular, pipelined **AMBA AHB-Lite** bus system designed and verified in Verilog. The design implements a complete single-master, multi-slave interconnect supporting single transfers, configurable wait states, two-cycle `ERROR` responses, and `INCR4`/`WRAP4` burst transfers.

---

## Architecture Overview

The system separates the **Address Phase** and **Data Phase** across consecutive `HCLK` cycles, allowing back-to-back pipelined transfers with zero idle gaps during bursts.

| Module | Role |
| :--- | :--- |
| **`ahb_top`** | Top-level interconnect wiring the master, decoder, slaves, and response mux. |
| **`ahb_master_basic`** | Drives `HADDR`, `HWRITE`, `HSIZE`, `HBURST`, `HTRANS`, and `HWDATA`; supports `SINGLE`, `INCR4`, and `WRAP4` transfers. |
| **`ahb_address_decoder`** | Combinational decoder using `HADDR[31:28]` to generate `HSEL_1` and `HSEL_2`. |
| **`ahb_memory_slave`** | Parameterized 256-word (1 KB) 32-bit RAM with configurable `WAIT_STATES` and a two-cycle `ERROR` FSM for out-of-range accesses. |
| **`ahb_read_response_mux`** | Registers `{HSEL_2, HSEL_1}` on `HREADY` to route the active slave's `HRDATA`, `HREADYOUT`, and `HRESP` during the data phase. |

---

## Memory Map & Slave Configuration

| Slave | Address Range | Valid Memory Window | Wait States |
| :--- | :--- | :--- | :--- |
| **Slave 1 (`u_slave_1`)** | `0x0000_0000` – `0x0FFF_FFFF` | `0x000` – `0x3FF` (256 words) | `0` |
| **Slave 2 (`u_slave_2`)** | `0x1000_0000` – `0x1FFF_FFFF` | `0x000` – `0x3FF` (256 words) | `2` |

*Any access beyond `0x3FF` within a slave's region (`HADDR[27:10] != 0`) triggers a protocol-compliant two-cycle `ERROR` response without corrupting memory.*

---

## Implemented & Verified Features

* **Pipelined Single Transfers:** 32-bit word writes and reads (`HSIZE = 3'b010`, `HTRANS = NONSEQ/IDLE`) across multiple slaves.
* **Configurable Wait States:** Slave 2 stalls the shared `HREADY` line (`HREADYOUT_2 = 0`) for 2 clock cycles using `wait_cnt`, verifying that the master and mux hold bus signals cleanly.
* **Two-Cycle `ERROR` Response:** Out-of-range access (`0x0000_0400`) drives `HRESP = 1` with `HREADY = 0` on Cycle 1 and `HRESP = 1` with `HREADY = 1` on Cycle 2, asserting `error_seen` at the master.
* **Burst Transfers (`INCR4` & `WRAP4`):**
  * **`INCR4` (`HBURST = 3'b011`):** Back-to-back `NONSEQ` → `SEQ` × 3 incrementing by +4 bytes (`0x10 → 0x14 → 0x18 → 0x1C`).
  * **`WRAP4` (`HBURST = 3'b010`):** Back-to-back `NONSEQ` → `SEQ` × 3 wrapping within a 16-byte boundary (`0x28 → 0x2C → 0x20 → 0x24`).

---

## Verification & Simulation

Verified using the self-checking testbench `tb_ahb_top` in **EDA Playground** (EPWave):

1. **Slave 1 Single Write/Read (0 Wait States):** `0x0000_0004` ← `0xA5A5_1111` (`[PASS]`)
2. **Slave 2 Single Write/Read (2 Wait States):** `0x1000_0008` ← `0x5A5A_2222` (`[PASS]`)
3. **Out-of-Range Error Test:** `0x0000_0400` ← `0xDEAD_BEEF` → 2-cycle `HRESP = 1` (`[PASS]`)
4. **INCR4 Burst Write/Read:** `0x0000_0010` (`0x1111_0000` – `0x1111_0003`) (`[PASS]`)
5. **WRAP4 Burst Write/Read:** `0x0000_0028` (`0x2222_0000` – `0x2222_0003`) (`[PASS]`)

### Simulation Waveforms & Output

#### 1. Single Transfers & Wait States (`HREADYOUT = 0`)
![Single Transfers and Wait States](waveforms/AHB1.png)

#### 2. Two-Cycle `ERROR` Response (`HRESP = 1`)
![Two-Cycle Error Response](waveforms/AHB2.png)

#### 3. `INCR4` & `WRAP4` Burst Transfers
![Burst Transfers Waveform](waveforms/AHB3.png)

#### 4. EDA Playground Simulation Output
![EDA Playground Console Output](waveforms/AHB4.png)
---

## Repository Structure

```text
├── design.sv        # ahb_top, ahb_master_basic, ahb_address_decoder, ahb_memory_slave, ahb_read_response_mux
├── testbench.sv     # tb_ahb_top self-checking testbench
└── waveforms/       # Simulation waveform screenshots
