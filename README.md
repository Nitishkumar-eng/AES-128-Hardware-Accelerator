# ![AES-128 hardware accelerator · 10 vs 1 cycles/block in stream](docs/overview.svg)

[![AES architecture comparison](https://github.com/Nitishkumar-eng/AES-128-Hardware-Accelerator/actions/workflows/verify.yml/badge.svg)](https://github.com/Nitishkumar-eng/AES-128-Hardware-Accelerator/actions/workflows/verify.yml) [![MIT](https://img.shields.io/badge/license-MIT-087f70)](LICENSE)

**[Compare steady-state throughput and mapped area](#power-performance-and-area)**  
[Architecture](#how-the-architectures-differ) · [Run locally](#reproduce) · [Engineering portfolio](https://github.com/Nitishkumar-eng)

Two synthesizable SystemVerilog encryptors share the same AES round, S-box and on-the-fly key expansion. Both sample a 128-bit key with every 128-bit plaintext block. The experiment changes how much hardware executes the ten rounds concurrently.

**At an assumed 100 MHz, the pipeline delivers 12.8 Gbit/s versus 1.28 Gbit/s for the iterative core.** Both transfer the first ciphertext at edge 11 when the first input transfers at edge 0. The pipeline spends 9.05× the mapped cell area to overlap independent blocks. A single isolated block sees no latency benefit.

[Iterative RTL](rtl/iterative.sv) · [Pipeline RTL](rtl/pipelined.sv) · [Shared round](rtl/round.sv) · [Testbench](tb/test.sv) · [PPA CSV](reports/ppa.csv)

## How the architectures differ

```mermaid
flowchart TD
    A[Plaintext and key] --> B[Initial AddRoundKey]
    B --> C[Iterative state and key registers]
    C --> D[One shared round]
    D -->|Rounds 1 through 9| C
    D -->|Round 10| E[Output register]
    B --> F[Pipeline input register]
    F --> G[Registered rounds 1 through 9]
    G --> H[Registered final round]
    E --> I[Ciphertext interface]
    H --> I
```

The diagram shows alternative top modules. Each builds independently. The leftmost byte of the input is state row 0, column 0. Consecutive groups of four bytes form columns. SubBytes and ShiftRows feed MixColumns and AddRoundKey. The final round bypasses MixColumns. The [S-box generator](tb/sbox.py) computes field inversion and the AES affine transform, then emits a [256-entry table](rtl/sbox.sv).

| Property | Iterative | Pipelined |
|---|---|---|
| Round hardware | One reused datapath | Ten unrolled datapaths |
| S-box instances including key expansion | 20 | 200 |
| Key schedule | Reuse current round key | Carry each block's key through its stages |
| First transfer, no stalls | 11 cycles | 11 cycles |
| Initiation interval | 10 cycles | 1 cycle |
| Last transfer of 32 blocks, first input at edge 0 | Edge 321 | Edge 42 |

Each transfer occurs on a rising edge with valid and ready high. Hold plaintext and key stable while the input is stalled. A blocked pipeline output freezes every stage. The iterative engine can work on the next block while the previous ciphertext is pending. It waits at the final round if the output register is occupied. Final-round completion and the next input handshake can share one edge.

Synchronous active-high reset clears state, keys, pending ciphertext and valid bits. It cancels outstanding transactions. Data ports have meaning only on valid transfers. No explicit erase command is provided.

## Measured transfer waveform

![Cycle-by-cycle accepted and delivered block indices](reports/transfers.svg)

The [plot](analysis/plot.py) reads handshake samples from Icarus Verilog. Indices 0–31 label blocks. At edge 11 both designs deliver block 0. The next pipelined block transfers at edge 12 and the next iterative block at edge 21. The steady-state result assumes an always-ready sink and independent input blocks.

## Verification

[Simulation results](reports/verification.txt) · [NIST fixed vectors and differential oracle](tb/vectors.py)

- Six fixed answers include the canonical AES-128 example, four [NIST example blocks](https://csrc.nist.gov/CSRC/media/Projects/Cryptographic-Standards-and-Guidelines/documents/examples/AES_ECB.pdf) and the all-zero case. [FIPS 197](https://doi.org/10.6028/NIST.FIPS.197-upd1) defines the algorithm.
- The [Python oracle](tb/vectors.py) uses cryptography to verify those answers and generate 128 walking-one keys, 128 walking-one plaintexts and 1,024 deterministic random pairs. Each core checks all **1,286 blocks** with source gaps, randomized sink stalls and multi-cycle backpressure.
- A separate continuous stream reuses the first 32 vectors to verify latency, initiation interval and ordering. Reset is asserted with a blocked output and work in flight. The scoreboard checks output stability, ciphertext, counts and absence of stale responses.
- The [gate replay](physical/gate.sh) simulates the mapped Nangate45 cells with zero delays. It repeats reset and continuous-stream checks on each netlist and compares the sampled transfers against RTL.

## Power, performance and area

| Metric at 10 ns | Iterative | Pipelined |
|---|---:|---:|
| Mapped cell area (µm²) | 14,848.918 | 134,309.784 |
| Worst setup slack (ns) | +8.60413 | +8.67111 |
| Register-to-register setup slack (ns) | +8.80645 | +8.86360 |
| Vectorless power estimate (mW) | 1.839 | 15.967 |
| Steady throughput (Gbit/s) | 1.28 | 12.80 |

[Iterative timing and power](reports/iterative.rpt) · [Pipeline timing and power](reports/pipelined.rpt) · [Constraints](physical/common.sdc)

Both use the same SHA-256 checked Nangate45 typical Liberty, Yosys 0.52, ABC mapping target of 6,000 ps and OpenSTA 2.0.17. The timing budget includes 0.1 ns uncertainty, 0.5 ns I/O delays, 0.05 ns input transitions and 5 fF output loads. Worst reported paths traverse handshake or reset logic, so the reports also include register paths. Throughput is 128 bits divided by initiation interval and target period. These estimates do not establish a maximum clock rate.

The vectorless model applies the same global activity of 0.1 and duty of 0.5. The [OpenROAD flow](physical/power.tcl) separately uses mapped-cell switching traces. Both estimates exclude placement, routed parasitics and a physical clock tree. Zero-delay traces omit timing-dependent glitches.

### Activity-based estimates

[OpenROAD power report](reports/activity.rpt) · [Reproduced CI run](https://github.com/Nitishkumar-eng/AES-128-Hardware-Accelerator/actions/runs/49457866051)

| Mapped replay | Iterative | Pipelined |
|---|---:|---:|
| Pins annotated from VCD | 45,927 | 421,802 |
| Unannotated pins | 0 | 0 |
| Internal power (mW) | 1.212 | 7.099 |
| Switching power (mW) | 1.209 | 6.554 |
| Leakage (mW) | 0.348 | 3.075 |
| **Estimated total (mW)** | **2.769** | **16.728** |

The same 32 blocks consist of the six known answers and the first 26 walking-one cases. Each trace starts after the reset test and includes the final 13 idle checks. The two traces span different durations because the designs sustain different rates. These are workload-specific averages, so dividing by peak throughput would misstate energy per block. Recheck power with representative traffic before choosing a core.

**Choose the iterative core** for sporadic requests or a tight area budget. **Choose the pipeline** when the surrounding interface can sustain a block per clock and the system can afford the additional area and power.

## Reproduce

The [CI workflow](.github/workflows/verify.yml) uses Debian trixie, Icarus Verilog 12, Python cryptography, Yosys, OpenSTA and a digest-pinned OpenROAD container. Use an empty build directory for a fresh comparison.

```bash
apt-get update
apt-get install -y make curl ca-certificates python3-cryptography iverilog yosys=0.52-2 opensta
make test      # RTL and handshake logs
make ppa       # RTL, mapped area, setup paths and vectorless power
make gate      # Add mapped simulation and activity traces
make power     # Add OpenROAD power analysis using Docker
python3 analysis/plot.py
```

Each make target includes its prerequisites. Open build/iterative.vcd and build/pipelined.vcd in GTKWave. Use only synthetic keys for traces and artifacts.

## Security boundary

This is a raw AES-128 encryption primitive for architecture experiments. It does not implement authenticated encryption, key provisioning, masking, fault detection or physical side-channel countermeasures. Fixed scheduling alone does not demonstrate resistance to power analysis. The verification is functional and carries no cryptographic certification.

[MIT license](LICENSE)
