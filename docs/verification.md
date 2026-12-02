# Verification notes

All eight block designs passed Vivado 2024.1 validation when recreated in fresh work directories.

## Behavioral simulations

- [BRAM, AMD traffic generator](bram-simulation.png). The original Lab 1 waveform shows accepted AXI read and write traffic through the NoC. The recreated design reported all 100 writes and 100 reads complete with the data-integrity check enabled.
- [BRAM, custom counter experiment](bram-counter-simulation.png). This original waveform shows an earlier counter-based read/write configuration. The saved Lab 1 block design on both archives carries the AMD traffic generator configuration.
- [Custom DDR4 counter comparison](ddr4-counter-archived-simulation.png). The original study compared single-controller and two-controller interleaved DDR4 under a specific workload. The capture shows the timing in that run. It provides no physical-board bandwidth measurement.

The rebuilt custom DDR4 project uses the archived AXI write-stress logic with the saved IP wrapper. Its configuration matches the 300 MHz simulation clock and uses the base address mapped to the interleaved controller. The requested single-controller bandwidth was reduced from 12,500 to 6,000 MB/s in each direction so the NoC compiler could route the 512-bit master configuration. These changes apply to the reconstructed simulation. The earlier capture records a different setup.

In Vivado 2024.1, the short DDR4 test completed 64 write bursts per master within 50 µs of simulated time. Both masters returned `TXN_DONE=1` and `ERROR=0`. Each burst carried 16 beats, so each path wrote 1,024 beats. The test exercises the write path to both memory topologies.

## Original board evidence

| Artifact | What it shows |
| --- | --- |
| [DDR4 board write ILA](ddr4-board-write-ila.csv) | One accepted 16-beat write burst, words 1 through 16 and an OKAY write response |
| [DDR4 board status ILA](ddr4-board-status-ila.csv) | A separate original capture records a transition to `TXN_DONE=1` with `ERROR=0` |
| [Integrated DDR4 ILA](integrated-ddr4-ila.csv) | 64 AW and 64 AR events, with 1,024 accepted 32-bit words in each direction. Both sequences are exactly 1 through 1,024. The 63 accepted B responses within the capture window are all OKAY. |
| [Modular UART VIO](uart-modular-status.png) | VIO reads `m00_axi_txn_done=1` and `m00_axi_error=0` for the modular design |

The ILA tables keep rows only when the corresponding AXI channel accepted a transfer. The AW and AR rows record the start address and burst length. W and R record the data and end-of-burst flag, while B and R record the response status. The Lab 5 status CSV keeps transitions plus the last sample. Run `python3 sim/check_captures.py` from the repository root to verify the retained data.

The original modular Picocom run sampled the live counter at 115,200 baud. Selected lines from the report were `0000000000`, `0000070654`, `0000174331` and `0005000000`. The integrated UART prints five decimal digits from the lower 16 bits of sampled `WDATA`. The sampler advances only on a `WVALID && WREADY` handshake and enqueues a sample when its 256-entry FIFO has room. UART reports a sample of the transaction stream and does not measure DDR4 throughput.

## RTL regression

The published integrated AXI master waits for every write response before reading and waits for the final accepted read beat before reporting completion. The original source could issue reads with a response outstanding and assert completion while the last burst was still in flight. The original hardware evidence predates this RTL change.

The [XSim testbench](../sim/tb_axi_uart.sv) drives a behavioral memory model that inserts write backpressure and delays the final write response. It checks all 64 write/read bursts and 1,024 words, listens to UART at 115,200 baud, and injects bad data on the final read beat. Both the clean case and the injected-error case must pass `bash sim/run_axi_uart.sh`. This is a standalone RTL test, with original board evidence reported separately above.
