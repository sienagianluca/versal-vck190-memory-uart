# AXI NoC, DDR4, and UART on Versal VCK190

I used the AXI Network on Chip (NoC) on an AMD Versal VCK190 to connect programmable logic to on-chip BRAM and external DDR4. The project includes five NoC simulation designs, a DDR4 board test, and two ways to send counter samples to a PC over UART.

## What I implemented

- Connected a custom AXI4 master to DDR4 through the NoC and used VIO to start the transfer and ILA to inspect AXI traffic.
- Built a **modular monitor** with a DDR4 counter, a decimal formatter, AXI SmartConnect, and AXI UartLite. The formatter reads the live counter directly.
- Built an **integrated monitor** that samples the first accepted AXI write beat and every 16th beat after that, while its FIFO has space. A Verilog UART transmitter sends the selected values at 115,200 baud. The memory path runs independently of the serial output.

```mermaid
flowchart LR
    C["Counter and AXI4 master"] --> N["AXI NoC"]
    N <--> D["DDR4"]
    C --> I["ILA and VIO"]
    C --> F["Sample and format"]
    F --> U["UART 115,200 baud"]
    U --> P["PC terminal"]
```

## Verification

| Check | Result |
| --- | --- |
| BRAM behavioral simulation | XSim completed 100 write and 100 read requests with data-integrity checking enabled. [Original waveform](docs/bram-simulation.png) |
| DDR4 NoC simulation | Both write masters completed 64 bursts with their AXI error flags clear in the short test. [Simulation notes](docs/verification.md#behavioral-simulations) |
| DDR4 on VCK190 | An integrated-design ILA window captured 64 write bursts and 64 read bursts, with 16 beats per burst. The 1,024 accepted write words and read words match. [AXI events](docs/integrated-ddr4-ila.csv) |
| Board status and UART | VIO/ILA recorded `TXN_DONE=1` and `ERROR=0` for the DDR4 board demo. Picocom displayed counter samples for the UART designs. [Board evidence](docs/verification.md#original-board-evidence) |
| Integrated AXI and UART RTL | A self-checking XSim test exercised 1,024 write/read words, AXI backpressure, a delayed final write response, a corrupt final read beat, and two decoded UART lines. [Run the test](#run-the-rtl-test) |

The DDR4 captures come from the original hardware build. See the [verification notes](docs/verification.md) for what each capture and the updated RTL test cover.

## Recreate a Vivado project

Use Vivado 2024.1 on Linux with Versal device support. The board projects use the VCK190 board definition `xilinx.com:vck190:part0:3.3`.

```sh
vivado -mode batch -nojournal -nolog -source tcl/project.tcl -tclargs bram simulate
vivado -mode batch -nojournal -nolog -source tcl/project.tcl -tclargs uart-integrated create
```

The generated projects are under `build/<design>/`. Pass `validate` to check a block design without generating output products. The script accepts a third argument to choose a new output directory. See the [design names and board steps](docs/build.md).

### Run the RTL test

```sh
bash sim/run_axi_uart.sh
python3 sim/check_captures.py
```

The first command needs the Vivado simulator on `PATH` and uses a behavioral AXI memory model. The second uses Python 3 and checks the archived hardware event CSVs.

## Repository contents

| Folder | Contents |
| --- | --- |
| [`bd/`](bd) | Vivado IP Integrator block designs and UART pin constraints |
| [`rtl/`](rtl) | Custom Verilog and Vivado IP package metadata |
| [`tcl/`](tcl) | Project creation, validation and simulation |
| [`sim/`](sim) | Testbench, capture checker and Inter-NoC traffic stimulus |
| [`docs/`](docs) | Project inventory and verification evidence |


The NoC exercises follow the [AMD Vivado 2024.1 NoC/DDRMC Design Flow Tutorials](https://github.com/Xilinx/Vivado-Design-Tutorials/tree/2024.1/Device_Architecture_Tutorials/Versal/NoC_DDRMC/Intro_Design_Flow). The `lesson04.csv` stimulus uses the [Apache 2.0 license](docs/licenses/Apache-2.0.txt) identified in its source header. Vivado supplies the AMD NoC, DDR, and debug IP.

An academic project developed by **Gianluca Siena and Riccardo Danei** under the supervision of **Christian Valenti and Riccardo La Cesa**.
