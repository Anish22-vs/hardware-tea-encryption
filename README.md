# Hardware TEA Encryption

A Verilog RTL implementation of the Tiny Encryption Algorithm (TEA) that encrypts and decrypts 64-bit blocks using a 128-bit key. One combinational round datapath handles both modes and is reused across all 32 iterations. The [waveform gallery](#simulation-waveforms-and-vivado-captures) at the end shows the top-level interface, core controller and round datapath.

## Architecture and timing

```mermaid
flowchart TD
    A["64-bit input block, 128-bit key and mode"] -->|"start in IDLE"| B["Latch inputs and initialize the running sum"]
    B --> C["Apply one TEA iteration per clock"]
    C --> D{"32 iterations complete?"}
    D -->|"No: feed back the updated halves and sum"| C
    D -->|"Yes: latch data_out"| E["FINISH clears busy and pulses done"]
    E --> F["64-bit ciphertext or recovered plaintext"]
```

| Block | Role |
| --- | --- |
| [`tea_top`](rtl/tea_top.v) | Exposes the block, key, mode and handshake ports. Set `mode=0` for encryption or `mode=1` for decryption. |
| [`tea_core`](rtl/tea_core.v) | Latches the input block and key, stores the intermediate data halves and sum, and advances the round counter through 32 iterations. |
| [`tea_round`](rtl/tea_round.v) | Computes the next data halves and running sum. Encryption adds `DELTA` before updating the halves. Decryption uses the current sum for both halves, then subtracts `DELTA`. |
| [`tea_testbench`](sim/tea_testbench.v) | Applies an all-zero test vector, checks the ciphertext and feeds it back to verify the recovered plaintext. |

The input is accepted on a rising clock edge in `IDLE`. The next 32 rising edges apply the iterations. The final iteration latches `data_out`. On the following edge, `busy` goes low and `done` pulses high for one clock.

## Advantages

- **Hardware reuse.** The iterative design shares one round datapath across both modes and all iterations, avoiding duplication of the round logic in a fully unrolled design.
- **Predictable latency.** The controller uses 32 iteration cycles plus one completion cycle after input capture. The `busy` and `done` signals let a caller track each operation.
- **Straightforward verification.** Separate wrapper, controller and round modules make it possible to inspect the interface, state transitions and arithmetic independently. A self-checking testbench gives repeatable results.

## Verified simulation results

Both checks passed on the corrected RTL in Icarus Verilog 12.0. The testbench uses an all-zero 128-bit key.

| Check | Input block | Expected and observed output |
| --- | --- | --- |
| Known-answer encryption | `0000000000000000` | `41EA3A0A94BAA940` |
| Decryption round trip | `41EA3A0A94BAA940` | `0000000000000000` |

The initial Vivado round trip exposed a running-sum ordering bug. The original decryption code decremented the sum too early. The corrected round datapath uses the current sum for both half-rounds before subtracting `DELTA`.

## Run the simulation

With Icarus Verilog installed, run from the repository root.

```sh
mkdir -p build
iverilog -g2005 -Wall -s tea_testbench -o build/tea_testbench.vvp rtl/*.v sim/tea_testbench.v
vvp build/tea_testbench.vvp
```

Look for `ENCRYPTION PASSED` and `DECRYPTION PASSED`. In Vivado, use `tea_top` as the design top and `tea_testbench` as the simulation top. The coursework RTL elaboration targeted the Artix-7 `xc7a35tcpg236-1`.

## Simulation waveforms and Vivado captures

The four waveforms below were generated from the Icarus VCD trace of the corrected RTL.

### Top-level interface

Both transactions are visible in one trace. Output changes to the known ciphertext during encryption and returns to zero during decryption.

![Top-level signals showing reset, start, mode, busy, done, input block and verified output block for both transactions](docs/images/waveform-top.png)

### Core controller

The round counter traverses 0–31 for each transaction. The close-up shows the `RUN` → `FINISH` → `IDLE` transition and the completion pulse.

![Core waveforms for the clock, start, FSM state, round counter, busy and done across both transactions](docs/images/waveform-controller.png)

![Close-up of the final encryption iteration and the one-clock done pulse](docs/images/waveform-completion.png)

### Round datapath

The zoomed trace shows the final decryption iterations. At 705 ns, the core latches zero into both data halves and advances the running sum to zero.

![Decryption round signals showing current and next running sum and both 32-bit data halves](docs/images/waveform-round.png)

<details>
<summary>Original Vivado behavioral waveform</summary>

The original capture records the passing encryption check and the decryption failure that led to the running-sum fix.

![Original Vivado waveform showing the first-version decryption failure](docs/images/original-vivado-waveform.jpeg)

</details>

<details>
<summary>Architecture, control FSM and Vivado elaboration</summary>

![TEA architecture showing feedback through one combinational round](docs/images/tea-architecture.png)

![Controller diagram showing IDLE, RUN and FINISH](docs/images/control-fsm.jpeg)

![Vivado top-level elaboration showing the TEA core instance and external ports](docs/images/vivado-top-schematic.jpeg)

![Vivado schematic of the iterative core](docs/images/vivado-core-schematic.jpeg)

![Expanded Vivado schematic and elaboration report](docs/images/vivado-elaboration.jpeg)

![Original Vivado coursework power estimate](docs/images/vivado-power-estimate.png)

</details>

<details>
<summary>Original RTL and testbench screenshots</summary>

![Round module declarations and encryption branch](docs/images/round-encryption.jpeg)

![Original decryption branch captured before the sum-order fix](docs/images/original-round-decryption.jpeg)

![Core module ports, data registers and state declarations](docs/images/core-registers.jpeg)

![IDLE branch capturing the input block, key and initial sum](docs/images/idle-input-load.jpeg)

![Wrapper connecting external ports to the core](docs/images/top-wrapper.jpeg)

![Testbench signal declarations and device instantiation](docs/images/testbench-signals.jpeg)

![Testbench clock generator and initialization](docs/images/testbench-clock.jpeg)

![Testbench decryption comparison and signal monitor](docs/images/testbench-decryption-check.jpeg)

</details>
