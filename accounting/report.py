#!/usr/bin/env python3

import argparse
import json
from pathlib import Path


# GPT-5.6 Sol, standard processing, USD per 1M tokens.
P_INPUT = 5.00
P_CACHED = 0.50
P_CACHE_WRITE = 6.25
P_OUTPUT = 30.00

LONG_CONTEXT_THRESHOLD = 272_000


def final_usage(path):
    """Extract the final non-null Responses API usage object from a proxy dump."""
    outer = json.loads(path.read_text())
    body = outer["body"]

    usage = None

    for line in body.splitlines():
        if not line.startswith("data:"):
            continue

        payload = line[5:].strip()
        if not payload or payload == "[DONE]":
            continue

        try:
            event = json.loads(payload)
        except json.JSONDecodeError:
            continue

        def search(x):
            nonlocal usage

            if isinstance(x, dict):
                u = x.get("usage")
                if (
                    isinstance(u, dict)
                    and isinstance(u.get("input_tokens"), int)
                    and isinstance(u.get("output_tokens"), int)
                ):
                    usage = u

                for value in x.values():
                    search(value)

            elif isinstance(x, list):
                for value in x:
                    search(value)

        search(event)

    if usage is None:
        raise RuntimeError(f"No final usage object found in {path}")

    return usage


def request_cost(usage):
    inp = usage["input_tokens"]
    out = usage["output_tokens"]

    details = usage.get("input_tokens_details") or {}
    cached = details.get("cached_tokens", 0) or 0
    cache_write = details.get("cache_write_tokens", 0) or 0

    ordinary = inp - cached - cache_write

    if ordinary < 0:
        raise RuntimeError(
            f"Inconsistent token accounting: input={inp}, "
            f"cached={cached}, cache_write={cache_write}"
        )

    input_mult = 2.0 if inp > LONG_CONTEXT_THRESHOLD else 1.0
    output_mult = 1.5 if inp > LONG_CONTEXT_THRESHOLD else 1.0

    parts = {
        "ordinary": ordinary / 1e6 * P_INPUT * input_mult,
        "cached": cached / 1e6 * P_CACHED * input_mult,
        "cache_write": cache_write / 1e6 * P_CACHE_WRITE * input_mult,
        "output": out / 1e6 * P_OUTPUT * output_mult,
    }

    return {
        "input": inp,
        "ordinary": ordinary,
        "cached": cached,
        "cache_write": cache_write,
        "output": out,
        "reasoning": (
            (usage.get("output_tokens_details") or {})
            .get("reasoning_tokens", 0)
            or 0
        ),
        "long_context": inp > LONG_CONTEXT_THRESHOLD,
        "cost_parts": parts,
        "cost": sum(parts.values()),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "files",
        nargs="+",
        type=Path,
        help="Proxy *-response.json dumps",
    )
    args = parser.parse_args()

    files = args.files

    rows = [request_cost(final_usage(path)) for path in files]

    print(f"API model calls: {len(rows)}")

    if not rows:
        print("No response dumps found.")
        return

    total_input = sum(x["input"] for x in rows)
    total_ordinary = sum(x["ordinary"] for x in rows)
    total_cached = sum(x["cached"] for x in rows)
    total_write = sum(x["cache_write"] for x in rows)
    total_output = sum(x["output"] for x in rows)
    total_reasoning = sum(x["reasoning"] for x in rows)

    ordinary_cost = sum(x["cost_parts"]["ordinary"] for x in rows)
    cached_cost = sum(x["cost_parts"]["cached"] for x in rows)
    write_cost = sum(x["cost_parts"]["cache_write"] for x in rows)
    output_cost = sum(x["cost_parts"]["output"] for x in rows)
    cost = sum(x["cost"] for x in rows)

    print()
    print("TOKEN TOTALS")
    print(f"  input:             {total_input:,}")
    print(f"    cached reads:    {total_cached:,}")
    print(f"    cache writes:    {total_write:,}")
    print(f"    ordinary input:  {total_ordinary:,}")
    print(f"  output:            {total_output:,}")
    print(f"    reasoning:       {total_reasoning:,}  (subset of output)")

    print()
    print("REQUEST SIZES")
    print(f"  largest input:     {max(x['input'] for x in rows):,}")
    print(f"  >272K requests:    {sum(x['long_context'] for x in rows)}")

    print()
    print("ESTIMATED GPT-5.6 SOL COST")
    print(f"  ordinary input:  ${ordinary_cost:8.4f}")
    print(f"  cached reads:    ${cached_cost:8.4f}")
    print(f"  cache writes:    ${write_cost:8.4f}")
    print(f"  output:          ${output_cost:8.4f}")
    print("                    --------")
    print(f"  TOTAL:           ${cost:8.4f}")


if __name__ == "__main__":
    main()
