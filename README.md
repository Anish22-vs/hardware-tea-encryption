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

1. **Load.** Pulse `start` in `IDLE`. The core latches its inputs and initializes the running sum for encryption or decryption.
2. **Iterate.** In `RUN`, the same combinational round circuit processes one iteration each clock. The controller holds `busy` high and counts 32 iterations.
3. **Finish.** The 32nd iteration latches `data_out`. On the next clock, `FINISH` clears `busy` and pulses `done` for one cycle.
4. **Verify.** The testbench checks the ciphertext against a published reference vector, then feeds it back through the core and checks the recovered plaintext.

## Problem solved

An unrolled TEA design would duplicate the round logic for all 32 iterations. We used a round counter, registers and a three-state FSM to reuse one datapath. The design reduces the number of round circuit instances and takes one clock per iteration.

The first Vivado round-trip test exposed a separate correctness issue. The decryption datapath decremented the running sum before calculating the second half-round and produced `BDA3BC71DCEB5CD8` instead of the original block. We traced the mismatch to the update order and corrected the RTL so both half-rounds use the current sum before subtracting `DELTA`.

## Advantages

- **Hardware reuse.** One round circuit serves all 32 iterations and both operating modes, avoiding a separate datapath for each iteration.
- **Predictable timing.** Each block takes 32 iteration cycles followed by a completion cycle, with `busy` and `done` marking progress.
- **Clear integration interface.** The top-level module exposes the input block, key, mode and completion signals through a single interface.
- **Reproducible verification.** The self-checking testbench validates both the reference ciphertext and the recovered plaintext.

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

![Original Vivado waveform showing the passing encryption vector and failing first-version decryption](docs/images/original-vivado-waveform.jpeg)

*Original Vivado capture from the debugging session. It records the first-version decryption failure. The passing results above come from Icarus Verilog with the corrected RTL.*

## Run the simulation

With Icarus Verilog installed, run these commands from the repository root:

```sh
mkdir -p build
iverilog -g2005 -Wall -s tea_testbench -o build/tea_testbench.vvp rtl/*.v sim/tea_testbench.v
vvp build/tea_testbench.vvp
```

Look for `ENCRYPTION PASSED` and `DECRYPTION PASSED`. In Vivado, add `rtl/*.v` as design sources and `sim/tea_testbench.v` as a simulation source. Set `tea_top` as the design top and `tea_testbench` as the simulation top, then run behavioral simulation. The original coursework targeted Artix-7 part `xc7a35tcpg236-1` for RTL elaboration.

## RTL files

| File | Role |
| --- | --- |
| [tea_round.v](rtl/tea_round.v) | Combinational round datapath |
| [tea_core.v](rtl/tea_core.v) | Registers, round counter and control FSM |
| [tea_top.v](rtl/tea_top.v) | Top-level block, key, mode and handshake interface |
| [tea_testbench.v](sim/tea_testbench.v) | Known-answer and round-trip tests |

## Project screenshots

<details>
<summary>Vivado RTL schematics and power estimate</summary>

![Elaborated top-level schematic showing the tea_core instance and its external ports](docs/images/vivado-top-schematic.jpeg)

*Top-level elaboration and external interfaces.*

![Vivado schematic of the TEA core showing its internal RTL](docs/images/vivado-core-schematic.jpeg)

*Internal RTL schematic of the iterative datapath.*

![Expanded Vivado schematic and elaboration summary](docs/images/vivado-elaboration.jpeg)

*Artix-7 elaboration view. The report lists elaborated cells and nets.*

![Vivado power summary panel from the original coursework report](docs/images/vivado-power-estimate.png)

*Original Vivado power estimate. The screenshot records a tool estimate under the report settings.*

</details>

<details>
<summary>Verilog RTL screenshots</summary>

![Round module declarations and encryption branch in the Vivado editor](docs/images/round-encryption.jpeg)

*Round module ports and encryption logic.*

![Original decryption branch with the running-sum ordering issue](docs/images/original-round-decryption.jpeg)

*First-version decryption code captured before the running-sum fix.*

![Core module ports, registers and state declarations](docs/images/core-registers.jpeg)

*Datapath registers and controller state declarations.*

![FSM IDLE branch capturing the block, key and initial sum](docs/images/idle-input-load.jpeg)

*Input capture in the IDLE state.*

![Top-level wrapper connecting external ports to the TEA core](docs/images/top-wrapper.jpeg)

*Top-level wrapper and core instantiation.*

</details>

<details>
<summary>Testbench screenshots</summary>

![Testbench signal declarations and device under test](docs/images/testbench-signals.jpeg)

*Testbench signals and device instantiation.*

![Testbench connections, clock generator and initialization](docs/images/testbench-clock.jpeg)

*Clock generation, reset and initial stimulus.*

![Testbench comparison for recovered plaintext and simulation monitor](docs/images/testbench-decryption-check.jpeg)

*Decryption comparison and signal monitor.*

</details>
