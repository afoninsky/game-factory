"""Runtime controls for a suspicious always-zero selector result."""
import json
from pathlib import Path
import sys
import time
import urllib.request

from experiment import canonical


def main():
    output = Path(sys.argv[1])
    output.mkdir(parents=True, exist_ok=True)
    records = []
    for expected in range(4):
        prompt = f'Return exactly this JSON object: {{"candidate":{expected}}}. The candidate number must be {expected}.'
        payload = {"messages": [{"role": "user", "content": prompt}], "temperature": 0, "seed": 7331, "max_tokens": 32, "chat_template_kwargs": {"enable_thinking": False}, "response_format": {"type": "json_schema", "json_schema": {"name": "selection", "strict": True, "schema": {"type": "object", "properties": {"candidate": {"type": "integer", "enum": [0, 1, 2, 3]}}, "required": ["candidate"], "additionalProperties": False}}}}
        started = time.monotonic()
        req = urllib.request.Request("http://127.0.0.1:8080/v1/chat/completions", canonical(payload).encode(), {"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=90) as response:
            raw = json.load(response)
        selected = json.loads(raw["choices"][0]["message"]["content"])
        records.append({"expected": expected, "request": payload, "response": raw, "seconds": time.monotonic() - started, "matches": selected == {"candidate": expected}})
    (output / "controls-raw.json").write_text(json.dumps(records, indent=2) + "\n")
    summary = {"experiment": "selector-grammar-controls-v1", "count": len(records), "exact_matches": sum(r["matches"] for r in records), "outputs": [r["response"]["choices"][0]["message"]["content"] for r in records]}
    (output / "controls-summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(canonical(summary))


if __name__ == "__main__":
    main()
