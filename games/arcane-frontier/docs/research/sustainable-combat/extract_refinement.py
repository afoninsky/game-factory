#!/usr/bin/env python3
"""Extract retained research reports from Kubernetes test output; run no model."""

import argparse
import hashlib
import json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    markers = {
        "SUSTAIN_COMBAT_REPORT ": "combat-results.json",
        "SUSTAIN_PROGRESSION_REPORT ": "progression-results.json",
        "SUSTAIN_INDEPENDENT_PREHIT ": "independent-prehit.json",
        "SUSTAIN_INDEPENDENT_CORRIDOR ": "independent-corridor.json",
        "SUSTAIN_INDEPENDENT_OPENING ": "independent-opening.json",
    }
    found = {}
    decoder = json.JSONDecoder()
    for line in args.log.read_text().splitlines():
        for marker, name in markers.items():
            if marker in line:
                report, _ = decoder.raw_decode(line.split(marker, 1)[1].lstrip())
                if name in found and found[name] != report:
                    raise SystemExit(f"Conflicting repeated report: {name}")
                found[name] = report
    missing = set(markers.values()) - found.keys()
    if missing:
        raise SystemExit(f"Missing reports; no evidence written: {sorted(missing)}")
    args.output.mkdir(parents=True, exist_ok=True)
    for name, value in found.items():
        (args.output / name).write_text(json.dumps(value, indent=2) + "\n")
    provenance = {
        "evidenceLabel": "extracted-kubernetes-research-output",
        "logSha256": hashlib.sha256(args.log.read_bytes()).hexdigest(),
        "reports": {
            name: hashlib.sha256((args.output / name).read_bytes()).hexdigest()
            for name in sorted(found)
        },
        "note": "Extraction does not establish test success; bind runner exit separately.",
    }
    (args.output / "extraction.json").write_text(
        json.dumps(provenance, indent=2) + "\n"
    )
    print(f"Extracted {len(found)} reports into {args.output}")


if __name__ == "__main__":
    main()
