# P2: Pipelined CPU and Memory Design for DAXPY (gem5 + CACTI)

Does DAXPY care more about how long a floating-point op takes (opLat) or how often the FU can start a new one (issueLat)? And what does the L1 data cache have to do with it? I ran DAXPY in gem5 on a non-pipelined CPU and on an in-order pipelined CPU, swept the FP unit settings, then used CACTI to compare L1D designs.

## What I did
- Wrote DAXPY in C++ with double arrays, N = 100,000 ([src/daxpy.cpp](src/daxpy.cpp)). A baseline version without the m5 calls is in [src/daxpy_part1.cpp](src/daxpy_part1.cpp).
- **Part 1:** ran it on TimingSimpleCPU and pulled the instruction mix from the `commitStats0` counters.
- **Part 2:** added `m5_dump_reset_stats(0, 0)` before and after the loop, so stats come out as three blocks: A (init), B (the loop) and C (sum and printf). GCC vectorized the loop with packed `mulpd`/`addpd` ([src/daxpy.s](src/daxpy.s)).
- **Part 3:** ran Block B on MinorCPU for all six `MinorDefaultFloatSimdFU` settings with opLat + issueLat = 7. Each one was an edit to `BaseMinorCPU.py`, a gem5 rebuild, then a run ([src/sweep.sh](src/sweep.sh)).
- **Part 4:** ran CACTI 7 at 22 nm on three 32 kB L1D designs.

## Findings
Full write-up: [docs/P2-report.pdf](docs/P2-report.pdf).

- **The loop is a small part of the program.** Block A (init) is 12.93 M of the 13.58 M instructions. Block B (the loop) is only 400,009, and it is the only FP-heavy and memory-heavy block.
- **Lower issueLat wins.** Going from (1,6) to (6,1) cuts Block B from 2.438 ms to 2.221 ms, 9.8% faster, and IPC goes from 0.082 to 0.090.

| opLat | issueLat | simSeconds | IPC |
|---|---|---|---|
| 1 | 6 | 0.002438 | 0.0820 |
| 2 | 5 | 0.002377 | 0.0842 |
| 3 | 4 | 0.002328 | 0.0859 |
| 4 | 3 | 0.002288 | 0.0874 |
| 5 | 2 | 0.002233 | 0.0896 |
| 6 | 1 | 0.002221 | 0.0900 |

- **The gain is small** because Block B mostly waits on memory: about 89 to 98 cycles per iteration, so the FU is only a small piece.
- **Memory latency dominates, not bandwidth.** In the (6,1) run Block B had 37,502 L1D misses at an average of about 114.5 cycles each. That is only about 1 GB/s, far below what DDR3-1600 can do.
- **The L1 hit is never the problem.** CACTI access times are 0.46 to 0.49 cycles at 2 GHz.

| Design | Line (B) | Assoc. | Access time (ns) | Read energy (nJ) | Leakage (mW) | Area (mm²) |
|---|---|---|---|---|---|---|
| X | 128 | 2 | 0.247 | 0.00441 | 10.87 | 0.0309 |
| Y | 32 | 2 | 0.228 | 0.00613 | 12.06 | 0.0290 |
| Z64 | 64 | 2 | 0.247 | 0.00461 | 11.33 | 0.0320 |

- **Best design: X (128 B lines, 2-way).** It has the lowest read energy and leakage, and Y is only 0.019 ns faster. A 128 B line also brings in more doubles per miss, so I expect fewer misses on this streaming loop. I didn't re-run gem5 with other line sizes, so that part is reasoning, not a measurement.

## Repository layout
```
src/       daxpy.cpp, daxpy_part1.cpp, daxpy.s (the loop), sweep.sh
docs/      project report
results/   stats.txt and config.ini for each gem5 run
cacti/     cfg_*.cfg inputs and out_*.txt outputs
```

`results/` has `part1_baseline`, `part2_annotated` (three stat blocks, in the order A, B, C) and `part3_op<o>_is<i>` for each Part 3 setting. Each Part 3 `config.ini` shows the opLat and issueLat that run used.

## My setup
I built gem5 25.1 (X86 only) inside an Ubuntu VM managed with Multipass on my Apple Silicon Mac. The VM is ARM, so I used the `x86_64-linux-gnu-g++` cross compiler to build the static x86 binary and `libm5.a`. CACTI is built from HewlettPackard/cacti; I removed the x86-only compiler flags so it builds natively on ARM.

```bash
x86_64-linux-gnu-g++ -O2 -static src/daxpy.cpp -I gem5/include \
    -L gem5/util/m5/build/x86/out -lm5 -o daxpy.x86
gem5.opt configs/deprecated/example/se.py --cpu-type=X86MinorCPU --caches -c ./daxpy.x86
./cacti -infile cacti/cfg_X.cfg > cacti/out_X.txt
```
