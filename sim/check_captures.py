#!/usr/bin/env python3
"""Verify the accepted AXI events retained from the original hardware captures."""

import csv
from pathlib import Path


DOCS = Path(__file__).resolve().parents[1] / "docs"


def read_events(name):
    with (DOCS / name).open(newline="", encoding="utf-8") as file:
        return list(csv.DictReader(file))


def check_integrated():
    rows = read_events("integrated-ddr4-ila.csv")
    channels = {
        name: [row for row in rows if row["channel"] == name]
        for name in ("AW", "W", "B", "AR", "R")
    }
    starts = [0x40000000 + 64 * burst for burst in range(64)]
    expected_data = list(range(1, 1025))
    for channel in ("AW", "AR"):
        assert [int(row["address_hex"], 16) for row in channels[channel]] == starts
        assert all(row["burst_beats"] == "16" for row in channels[channel])
    for channel in ("W", "R"):
        assert [int(row["data_hex"], 16) for row in channels[channel]] == expected_data
        assert all(
            (row["last"] == "1") == (index % 16 == 0)
            for index, row in enumerate(channels[channel], start=1)
        )
    assert len(channels["B"]) == 63
    assert all(row["response"] == "OKAY" for row in channels["B"] + channels["R"])
    print("Integrated hardware capture: 64 AW, 64 AR, 1,024 matching W/R beats.")
    print("The sampled window includes 63 accepted B responses, all OKAY.")


def check_ddr4_board():
    rows = read_events("ddr4-board-write-ila.csv")
    addresses = [row for row in rows if row["channel"] == "AW"]
    writes = [row for row in rows if row["channel"] == "W"]
    responses = [row for row in rows if row["channel"] == "B"]
    assert len(addresses) == 1 and addresses[0]["burst_beats"] == "16"
    assert [int(row["data_hex"], 16) for row in writes] == list(range(1, 17))
    assert [row["response"] for row in responses] == ["OKAY"]
    status = read_events("ddr4-board-status-ila.csv")
    assert [(row["txn_done"], row["error"]) for row in status] == [
        ("0", "0"),
        ("1", "0"),
        ("1", "0"),
    ]
    print("DDR4 board captures: one 16-beat write and TXN_DONE=1 with ERROR=0.")


if __name__ == "__main__":
    check_integrated()
    check_ddr4_board()
