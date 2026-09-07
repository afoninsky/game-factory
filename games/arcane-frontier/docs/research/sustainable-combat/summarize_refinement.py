#!/usr/bin/env python3
"""Summarize retained outputs without executing or modifying a gameplay model."""

import hashlib
import json
from collections import Counter
from pathlib import Path


def aggregate(rows):
    n = len(rows)
    return {
        "n": n,
        "outcomes": dict(sorted(Counter(r["result"] for r in rows).items())),
        "successRate": sum(r["result"] == "success" for r in rows) / n,
        **{
            f"mean{key[0].upper()}{key[1:]}": sum(r[key] for r in rows) / n
            for key in ["hp", "cycles", "objectiveHp", "received"]
        },
        **{
            f"total{key[0].upper()}{key[1:]}": sum(r[key] for r in rows)
            for key in ["casts", "damage", "channelAttempts", "hpHarmDuringChannel"]
        },
    }


def main():
    root = Path(__file__).resolve().parent / "refinement-results"
    combat = json.loads((root / "combat-results.json").read_text())
    progression = json.loads((root / "progression-results.json").read_text())
    rows = combat["trials"]
    families = sorted({r["family"] for r in rows})
    modes = sorted({r["mode"] for r in rows})
    policies = sorted({r["policy"] for r in rows})
    grouped = []
    for split in ["development", "holdout"]:
        for mode in modes:
            for family in families:
                for policy in policies:
                    group = [
                        r for r in rows
                        if (r["split"], r["mode"], r["family"], r["policy"])
                        == (split, mode, family, policy)
                    ]
                    grouped.append({
                        "split": split, "mode": mode, "family": family,
                        "policy": policy, **aggregate(group),
                        "byStartingFocus": {
                            str(f): aggregate([r for r in group if r["startFocus"] == f])
                            for f in [0, 1, 4, 12]
                        },
                    })
    screens = []
    for mode in modes:
        for family in families:
            groups = {
                r["policy"]: r for r in grouped
                if (r["split"], r["mode"], r["family"])
                == ("holdout", mode, family)
            }
            informed = groups["informed"]
            drop = (informed["byStartingFocus"]["12"]["successRate"]
                    - informed["byStartingFocus"]["0"]["successRate"])
            screens.append({
                "mode": mode, "family": family,
                "informedAtLeast75Percent": informed["successRate"] >= .75,
                "zeroFocusDropPercentagePoints": drop * 100,
                "zeroFocusDropAtMost25Points": drop <= .25,
                "recoveryStallPoliciesMatchingSuccessAndHarm": [
                    p for p in ["wait", "recharge", "selfwardChannel", "impulseChannel"]
                    if groups[p]["successRate"] >= informed["successRate"]
                    and groups[p]["meanReceived"] <= informed["meanReceived"]
                ],
                "movementMatchesSuccessAndHarm": (
                    groups["movement"]["successRate"] >= informed["successRate"]
                    and groups["movement"]["meanReceived"] <= informed["meanReceived"]
                ),
                "informedCasts": informed["totalCasts"],
                "informedDamagedChannels": informed["totalHpHarmDuringChannel"],
            })
    result = {
        "evidenceLabel": "descriptive-summary-of-retained-model-output",
        "inputs": {
            name: hashlib.sha256((root / name).read_bytes()).hexdigest()
            for name in ["combat-results.json", "progression-results.json"]
        },
        "primaryRows": len(rows), "fragileControlRows": len(combat["fragileControls"]),
        "groups": grouped, "holdoutScreens": screens,
        "fragileControlsByObjectiveHp": {
            str(hp): aggregate([r for r in combat["fragileControls"] if r["objectiveStartHp"] == hp])
            for hp in [3, 8]
        },
        "chains": [{
            **{k: v for k, v in chain.items() if k != "segments"},
            "encounterCasts": sum(s["casts"] for s in chain["segments"] if s["kind"] == "encounter"),
            "encounterDamage": sum(s["damage"] for s in chain["segments"] if s["kind"] == "encounter"),
            "encounterChannels": sum(s["channelAttempts"] for s in chain["segments"] if s["kind"] == "encounter"),
            "utilityCasts": sum(s["casts"] for s in chain["segments"] if s["kind"] == "utilityCorridor"),
        } for chain in combat["chains"]],
        "progressionBudgets": progression["budgets"],
        "progressionTapes": [
            {k: v for k, v in tape.items() if k not in ["trace", "assumptions"]}
            for tape in progression["tapes"]
        ],
        "interpretationLimits": [
            "Passing numerical screens is not evidence that all families demand battle planning.",
            "Informed wins use no casts or damage; safe Channels in cover finish unused.",
            "Chains demonstrate bypass plus safe utility recovery, not sustained fighting.",
            "Holdout seeds share authored generators; counts are not independent player samples.",
            "Progression tapes are authored exposures and accounting, not measured pacing or enjoyment.",
        ],
    }
    (root / "summary.json").write_text(json.dumps(result, indent=2) + "\n")
    print(f"Summarized {len(rows)} primary rows, {len(screens)} holdout screens.")


if __name__ == "__main__":
    main()
