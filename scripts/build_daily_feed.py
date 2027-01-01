#!/usr/bin/env python3
"""Build the daily update feed consumed by MatchdaySiu clients.

Outputs:
  feed/snapshot.json  - slim dynamic snapshot (matches, standings, timelines)
  feed/manifest.json  - metadata with version / timestamp / sha256 / size
"""
import argparse
import datetime as dt
import hashlib
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "entry" / "src" / "main" / "resources" / "rawfile" / "data"
OUT = ROOT / "feed"

MATCH_FIELDS = (
    "id", "event_id", "competition", "competition_name", "start_utc",
    "date_cst", "time_cst", "month_cst", "weekday_cst", "time_confirmed",
    "is_past", "match_status", "home_score", "away_score", "home_winner",
    "away_winner", "score_text", "source_detail", "venue",
)


def read_json(path: pathlib.Path):
    return json.loads(path.read_text(encoding="utf-8"))


def slim_match(match):
    out = {}
    for key in MATCH_FIELDS:
        if key in match:
            out[key] = match[key]
    for side_key in ("home", "away"):
        side = match.get(side_key) or {}
        out[side_key] = {k: side[k] for k in ("id", "team_id", "name", "name_en") if k in side}
    return out


def build(out_dir: pathlib.Path):
    meta = read_json(DATA / "meta.json")
    standings = read_json(DATA / "standings.json")
    matches = {}
    months_dir = DATA / "matches"
    if months_dir.exists():
        for file in sorted(months_dir.glob("*.json")):
            for match in read_json(file):
                comp = match.get("competition", "")
                event_id = match.get("event_id", "")
                if comp and event_id:
                    matches[f"{comp}:{event_id}"] = slim_match(match)
    timelines = {}
    timeline_path = DATA / "match_timeline.json"
    if timeline_path.exists():
        timelines = read_json(timeline_path).get("matches", {})
    now_utc = dt.datetime.now(dt.timezone.utc)
    generated_utc = now_utc.strftime("%Y-%m-%dT%H:%M:%SZ")
    generated_cst = (now_utc + dt.timedelta(hours=8)).strftime("%Y-%m-%dT%H:%M:%S+08:00")
    version = str(meta.get("generator_version", "0")) + "-" + generated_utc
    snapshot = {
        "version": version,
        "generated_at_utc": generated_utc,
        "generated_at_cst": generated_cst,
        "matches": matches,
        "standings": standings,
        "timelines": timelines,
    }
    out_dir.mkdir(parents=True, exist_ok=True)
    raw = json.dumps(snapshot, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    (out_dir / "snapshot.json").write_bytes(raw)
    manifest = {
        "version": version,
        "generated_at_utc": generated_utc,
        "generated_at_cst": generated_cst,
        "snapshot": "snapshot.json",
        "sha256": hashlib.sha256(raw).hexdigest(),
        "size": len(raw),
        "note": "MatchdaySiu daily snapshot feed",
    }
    (out_dir / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"feed: {len(matches)} matches, {len(standings)} tables, {len(timelines)} timelines")
    print(f"snapshot.json: {len(raw) / 1024 / 1024:.2f} MB, sha256={manifest['sha256'][:16]}...")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(OUT))
    args = parser.parse_args()
    build(pathlib.Path(args.out))


if __name__ == "__main__":
    sys.exit(main())
