"""Offline scenario calculator. Rates are fractions, amounts use the user's eCPM currency."""
import argparse
import json
import math


def scenario(dau, opportunities, opt_in, fill, ecpm, days, completion, show_rate=1.0):
    if not all(math.isfinite(x) and x >= 0 for x in (dau, opportunities, ecpm, days)):
        raise ValueError("Counts and eCPM must be finite and nonnegative.")
    if int(dau) != dau or int(days) != days:
        raise ValueError("Use whole players and days.")
    if not all(
        math.isfinite(x) and 0 <= x <= 1 for x in (opt_in, fill, show_rate, completion)
    ):
        raise ValueError("Rates must be fractions from 0 to 1.")
    offered = dau * opportunities * days
    selected = offered * opt_in
    filled = selected * fill
    impressions = filled * show_rate
    return {
        "opportunities": offered,
        "selections": selected,
        "filled": filled,
        "impressions": impressions,
        "completed_rewards": impressions * completion,
        "estimated_gross": impressions / 1000 * ecpm,
    }


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    for key in ("dau", "opportunities", "opt-in", "fill", "ecpm", "days", "completion"):
        p.add_argument(
            "--" + key, type=int if key in ("dau", "days") else float, required=True
        )
    p.add_argument(
        "--show-rate",
        type=float,
        default=1,
        help="Fraction of filled ads shown, default 1.",
    )
    args = p.parse_args()
    try:
        calculated = scenario(**vars(args))
        print(json.dumps({k: round(v, 8) for k, v in calculated.items()}, indent=2))
    except ValueError as error:
        p.error(str(error))
    print(
        "Hypothetical gross in your eCPM currency. Acquisition costs, taxes and other costs are excluded."
    )
