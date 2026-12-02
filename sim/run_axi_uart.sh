#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
ip_dir="$repo_dir/rtl/custom_axi_uart_master_1_0"
work_dir="$repo_dir/build/axi-uart-sim"

mkdir -p "$work_dir"
cd "$work_dir"

xvlog -sv "$repo_dir/sim/tb_axi_uart.sv" \
    "$ip_dir/hdl/custom_axi_uart_master.v" \
    "$ip_dir/hdl/custom_axi_uart_master_master_full_v1_0_M00_AXI.v" \
    "$ip_dir/src/uart_tx.v"
xelab tb_axi_uart -s tb_axi_uart_sim
xsim tb_axi_uart_sim -runall 2>&1 | tee simulate.log

# XSim can exit zero after a SystemVerilog fatal, so require a pass marker.
grep -qx 'PASS tb_axi_uart' simulate.log
