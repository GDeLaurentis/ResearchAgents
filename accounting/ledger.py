#!/usr/bin/env python3

import argparse
import hashlib
import json
from pathlib import Path

from report import final_usage, request_cost


def file_id(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load_ledger(path):
    if path.exists():
        return json.loads(path.read_text())

    return {
        "allocation_usd": None,
        "historical_spend_usd": 0.0,
        "historical_note": "",
        "requests": {},
    }


def save_ledger(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
    tmp.replace(path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--ledger",
        required=True,
        type=Path,
        help="Private ledger JSON file",
    )
    parser.add_argument(
        "--agent",
        help="Agent responsible for these requests",
    )
    parser.add_argument(
        "files",
        nargs="+",
        type=Path,
        help="Proxy *-response.json dumps",
    )
    args = parser.parse_args()

    ledger = load_ledger(args.ledger)

    this_run = 0.0
    newly_recorded = 0

    for path in args.files:
        ident = file_id(path)

        if ident in ledger["requests"]:
            continue

        row = request_cost(final_usage(path))

        record = {
            "file": path.name,
            "cost_usd": row["cost"],
            "input_tokens": row["input"],
            "cached_tokens": row["cached"],
            "cache_write_tokens": row["cache_write"],
            "ordinary_input_tokens": row["ordinary"],
            "output_tokens": row["output"],
            "reasoning_tokens": row["reasoning"],
            "long_context": row["long_context"],
        }

        if args.agent is not None:
            record["agent"] = args.agent

        ledger["requests"][ident] = record

        this_run += row["cost"]
        newly_recorded += 1

    save_ledger(args.ledger, ledger)

    dumped_spend = sum(
        request["cost_usd"]
        for request in ledger["requests"].values()
    )

    historical = ledger.get("historical_spend_usd", 0.0)
    total = historical + dumped_spend
    allocation = ledger.get("allocation_usd")

    print(f"New requests recorded: {newly_recorded}")
    print(f"This invocation:       ${this_run:8.4f}")
    print()
    print(f"Historical tracked:    ${historical:8.4f}")
    print(f"Dump-tracked:          ${dumped_spend:8.4f}")
    print("                         --------")
    print(f"TRACKED TOTAL:         ${total:8.4f}")

    if allocation is not None:
        remaining = allocation - total
        print(
            f"TRACKED BALANCE:       "
            f"${remaining:8.2f} / ${allocation:.2f}"
        )

    print()
    print("Note: tracked balance is not an authoritative account balance.")


if __name__ == "__main__":
    main()
