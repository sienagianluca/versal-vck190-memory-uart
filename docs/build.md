# Build and simulate

Use AMD Vivado 2024.1 on Linux with support for `xcvc1902-vsva2197`. The board designs require the VCK190 board part `xilinx.com:vck190:part0:3.3`. Run commands from the repository root with Vivado on `PATH`.

## Design names

| Design | Original project | Use |
| --- | --- | --- |
| `bram` | `lab1` | AXI traffic generator, NoC, AXI BRAM Controller and BRAM |
| `ddr4` | `lab2` | Simulated single-controller and interleaved DDR4 traffic |
| `ddr4-counter` | `lab2_mod` | Custom AXI write generators for the same two DDR4 topologies |
| `mixed-traffic` | `lab3` | Concurrent AXI memory-mapped traffic and AXI4-Stream traffic |
| `inter-noc` | `lab4` | Two traffic generators access two DDR4 controllers through Inter-NoC interfaces |
| `ddr4-board` | `lab5` | Custom DDR4 write burst and ILA/VIO completion monitoring |
| `uart-modular` | `guida_project` | Custom counter and formatter with AXI UartLite |
| `uart-integrated` | `uart_noc` | AXI4 readback master and sampled-write UART in one custom IP |

## Vivado flow

```sh
vivado -mode batch -nojournal -nolog -source tcl/project.tcl -tclargs bram validate
vivado -mode batch -nojournal -nolog -source tcl/project.tcl -tclargs bram simulate build/bram-sim
vivado -mode batch -nojournal -nolog -source tcl/project.tcl -tclargs ddr4-counter simulate
vivado -mode batch -nojournal -nolog -source tcl/project.tcl -tclargs uart-modular create
```

Each invocation creates a fresh project under `build/<design>/` unless you provide another output directory. The script imports a copy of the block design, binds the local packaged IP and validates the design. `create` also generates output products and an HDL wrapper. `simulate` runs XSim with the NoC simulation wrapper and writes the transcript under `<project>.sim/sim_1/behav/xsim/simulate.log`.

For `ddr4-counter`, `simulate` selects a workload of 1,024 write beats per master and runs for 50 µs. It checks that both masters complete their writes and that their AXI error flags stay clear. To run the original 50,000-beat setting, use `create`, open the generated project in Vivado, and run a longer simulation.

The `inter-noc` flow copies and relinks the original [traffic stimulus](../sim/lesson04.csv). Vivado regenerates the IP configuration and output products when it imports the source block designs. Messages that report missing child XCI files during import are followed by recreation of those files.

## VCK190 board flow

1. Run `create` for the desired board design and open its generated `.xpr` under `build/`.
2. Run **Generate Device Image** in Vivado and open **Hardware Manager**. Program the VCK190 using the generated PDI and matching debug probes.
3. For the UART designs, connect the board serial interface to the host and use a terminal at 115,200 baud, 8 data bits, no parity, and one stop bit. Select the serial device for your board, for example `picocom -b 115200 /dev/ttyUSB2`.
4. In VIO, hold `probe_out0` low while preparing reset and ILA. Release the AXI master reset, then raise `probe_out0` to start the transaction. In both `ddr4-board` and `uart-integrated`, `probe_out1` connects directly to the AXI master's active-low reset. In `uart-modular`, follow the active-low AXI reset downstream of the Processor System Reset block.
5. In VIO, `probe_in0` shows transaction completion and `probe_in1` shows the AXI error flag. Check the ILA for accepted addresses, data and responses.

Both UART designs route the PL TX signal to package pin L33. See the [modular constraint](../bd/uart-modular/guida_uart_pl.xdc) and [integrated constraint](../bd/uart-integrated/uart_pl.xdc).
