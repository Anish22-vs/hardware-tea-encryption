# Hardware TEA Encryption

## Workflow

1. **Load inputs.** After reset, pulse `start` while the core is idle. It captures a 64-bit input block, a 128-bit key, and `mode` (0 for encryption, 1 for decryption).
2. **Process 32 iterations.** A three-state controller (`IDLE → RUN → FINISH`) reuses one combinational round circuit. The core holds `busy` high while it processes the block.
3. **Return the result.** The final iteration stores the output in `data_out`. The controller clears `busy` and pulses `done` for one clock.
4. **Check the result.** The testbench compares the encryption output against a known TEA vector, then decrypts that output and checks that the original plaintext is recovered.

## Run the simulation

With Icarus Verilog installed, run these commands from the repository root:

```sh
mkdir -p build
iverilog -g2005 -Wall -s tea_testbench -o build/tea_testbench.vvp rtl/*.v sim/tea_testbench.v
vvp build/tea_testbench.vvp
```

The testbench prints `ENCRYPTION PASSED` and `DECRYPTION PASSED` when both checks succeed. The published RTL passed both checks with Icarus Verilog 12.0.

| Check | Input | Expected and observed output |
| --- | --- | --- |
| Encrypt with an all-zero key | `0000000000000000` | `41EA3A0A94BAA940` |
| Decrypt with the same key | `41EA3A0A94BAA940` | `0000000000000000` |

For Vivado, add the three files under `rtl/` as design sources and `sim/tea_testbench.v` as a simulation source. Set `tea_top` as the design top and `tea_testbench` as the simulation top, then run behavioral simulation. The original coursework targeted Artix-7 part `xc7a35tcpg236-1` for RTL elaboration.

## RTL files

| File | Role |
| --- | --- |
| [tea_round.v](rtl/tea_round.v) | Combinational additions, XORs, and shifts for one TEA iteration |
| [tea_core.v](rtl/tea_core.v) | Registers, round counter, and control FSM |
| [tea_top.v](rtl/tea_top.v) | Top-level interface for clock, reset, mode, data, key, and handshake signals |
| [tea_testbench.v](sim/tea_testbench.v) | Known-answer encryption and decryption round-trip checks |

## Decryption fix

During decryption, both half-round calculations must use the current running sum. The earlier implementation used the decremented value for the second half, which caused the round-trip test to fail. The version here subtracts `DELTA` after computing both halves.

Developed as a Group 18 SystemVerilog coursework project at SRM University-AP. This implementation is intended for RTL design and verification practice.
