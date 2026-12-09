import argparse
import json
import statistics
from pathlib import Path

from compare import PROFILES, spread


def ratios(times, base, other, operation, rounds=None):
    pairs = list(zip(times[other][operation], times[base][operation]))[:rounds]
    return [value / reference for value, reference in pairs]


def main():
    parser = argparse.ArgumentParser(
        description="What the quick profile would have reported, from the per-round JSON of a full run.",
    )
    parser.add_argument("json", nargs="+", help="files written by compare.py --output")
    args = parser.parse_args()
    operations, rounds = PROFILES["quick"]
    print("| run | operation | full: median (range) | quick subset: median (range) | difference of medians |")
    print("|---|---|---|---|---|")
    largest = 0.0
    for path in args.json:
        times = json.loads(Path(path).read_text())
        base, other = list(times)[:2]
        for operation in operations:
            full = ratios(times, base, other, operation)
            quick = ratios(times, base, other, operation, rounds)
            difference = statistics.median(quick) - statistics.median(full)
            largest = max(largest, abs(difference))
            print(f"| {Path(path).stem} | {operation} | {spread(full)} | {spread(quick)} | {difference:+.3f} |")
    print(f"\nlargest difference of medians: {largest:.3f}")


if __name__ == "__main__":
    main()
