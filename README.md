# Hardware TEA Encryption

A Verilog RTL core that encrypts and decrypts 64-bit blocks with a 128-bit key. The design reuses **one combinational round circuit across 32 iterations**. The published RTL passes a known-answer encryption test and a decryption round trip in Icarus Verilog.

## Workflow

```mermaid
flowchart TD
    A["Input: 64-bit block, 128-bit key, and mode"] -->|"start in IDLE"| B["Load block, key, mode, and initial sum"]
    B --> C["RUN: apply one TEA iteration"]
    C --> D{"32 iterations complete?"}
    D -->|"No: feed back the updated block and sum"| C
    D -->|"Yes: latch the final block"| E["FINISH: clear busy and pulse done"]
    E --> F["Output: 64-bit ciphertext or recovered plaintext"]
```

## Design and verification

- **Hardware reuse.** A three-state FSM controls one round circuit for both encryption and decryption. Each block takes 32 iteration cycles followed by a completion cycle.
- **Decryption fix.** A failed round trip in Vivado exposed an early running-sum update. The corrected RTL uses the current sum for both halves before subtracting `DELTA`.
- **Repeatable tests.** A self-checking testbench validates encryption against a published vector and checks that decryption recovers the original block.

## Architecture

![TEA block diagram showing the data and sum registers feeding back through one combinational round circuit](docs/images/tea-architecture.png)

*The core separates the combinational round datapath from the registers and control logic.*

![FSM diagram with IDLE, RUN and FINISH states](docs/images/control-fsm.jpeg)

## Verified simulation results

Both checks passed on the corrected RTL with Icarus Verilog 12.0. The testbench uses an all-zero 128-bit key for both operations.

| Check | Input block | Expected and observed output |
| --- | --- | --- |
| Known-answer encryption | `0000000000000000` | `41EA3A0A94BAA940` |
| Decryption round trip | `41EA3A0A94BAA940` | `0000000000000000` |

## Run the simulation

With Icarus Verilog installed, run these commands from the repository root:

```sh
mkdir -p build
iverilog -g2005 -Wall -s tea_testbench -o build/tea_testbench.vvp rtl/*.v sim/tea_testbench.v
vvp build/tea_testbench.vvp
```

Look for `ENCRYPTION PASSED` and `DECRYPTION PASSED`. For Vivado behavioral simulation, use `tea_top` as the design top and `tea_testbench` as the simulation top.

## RTL files

| File | Role |
| --- | --- |
| [tea_round.v](rtl/tea_round.v) | Combinational round datapath |
| [tea_core.v](rtl/tea_core.v) | Registers, round counter and control FSM |
| [tea_top.v](rtl/tea_top.v) | Top-level block, key, mode and handshake interface |
| [tea_testbench.v](sim/tea_testbench.v) | Known-answer and round-trip tests |

## Vivado schematic

![Elaborated TEA top-level schematic and external ports](docs/images/vivado-top-schematic.jpeg)

The design was elaborated for the Artix-7 `xc7a35tcpg236-1`.
