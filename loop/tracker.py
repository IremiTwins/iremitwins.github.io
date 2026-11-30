#!/usr/bin/env python3
"""Make the data for Nika's progress page (the "Little Big Wizard Loop" dashboard).

Reads loop/LOG.md, loop/BACKLOG.md and loop/state.json and prints one JSON object:
  {generated_at, status: {...}, runs: [...], queue: [...]}
Usage: python3 loop/tracker.py > <scratch>/progress.json   (LOOP.md step 7 uploads it)
"""
import json
import os
import re
import sys
from datetime import datetime, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
SHORT = 150  # characters kept for an item's one-line summary
FULL = 700   # characters kept for an item's full text

TAG_RE = re.compile(r"^\s*([a-z][a-z/+ ]*?)(?:\s*\(([^)]*)\))?\s*:\s*(.*)$")


def kind_of(tag):
    return re.split(r"[/+ ]", tag.strip())[0] if tag else "other"


def short(text):
    text = re.sub(r"`", "", text).strip()
    cut = re.search(r"(?<=[a-z0-9)\"])\.\s", text)
    if cut and cut.start() < SHORT:
        text = text[: cut.start() + 1]
    return text if len(text) <= SHORT else text[: SHORT - 1].rstrip() + "…"


def who(paren):
    m = re.match(r"\s*([A-Z][a-z]+)", paren or "")
    return m.group(1) if m else ""


def runs():
    rows = []
    for line in open(os.path.join(HERE, "LOG.md"), encoding="utf-8"):
        if not re.match(r"^\|\s*\d+\s*\|", line):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 8:
            continue
        run, date, item, result, tests, draws, pr, live = cells[:8]
        m = TAG_RE.match(item)
        tag, paren, what = (m.group(1), m.group(2), m.group(3)) if m else ("", "", item)
        live_l = live.lower()
        state = "live" if live_l.startswith("yes") else "pending" if live_l.startswith("pending") else "not live"
        prn = re.search(r"#(\d+)", pr)
        rows.append({
            "run": int(run),
            "date": date,
            "kind": kind_of(tag),
            "from": who(paren),
            "what": short(what),
            "result": result,
            "tests": tests,
            "draw_calls": int(re.sub(r"\D", "", draws)) if re.search(r"\d", draws) else None,
            "pr": int(prn.group(1)) if prn else None,
            "live": state,
            "live_note": live,
        })
    return rows


def queue():
    rows, section, group, pos = [], "", "", 0
    for line in open(os.path.join(HERE, "BACKLOG.md"), encoding="utf-8"):
        if line.startswith("## "):
            section, group, pos = line[3:].strip(), "", 0
            continue
        if line.startswith("### "):
            group = line[4:].strip()
            continue
        if section not in ("Now", "Next", "Blocked") or not line.startswith("- "):
            continue
        m = re.match(r"^- `([^`]+)`\s*(?:\(([^)]*)\))?\s*(.*)$", line.strip())
        if not m:
            continue
        pos += 1
        text = re.sub(r"`", "", m.group(3)).strip()
        rows.append({
            "section": section,
            "group": group,
            "pos": pos,
            "kind": kind_of(m.group(1)),
            "from": who(m.group(2)),
            "short": short(m.group(3)),
            "text": text if len(text) <= FULL else text[: FULL - 1] + "…",
        })
    return rows


def main():
    state = json.load(open(os.path.join(HERE, "state.json"), encoding="utf-8"))
    r, q = runs(), queue()
    out = {
        "generated_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "status": {
            "status": state.get("status"),
            "run_count": state.get("run_count"),
            "working_since": (state.get("lock") or {}).get("started_at"),
            "last_run": r[-1]["run"] if r else None,
            "last_date": r[-1]["date"] if r else None,
        },
        "runs": r,
        "queue": q,
    }
    json.dump(out, sys.stdout, ensure_ascii=False, indent=0)


if __name__ == "__main__":
    main()
