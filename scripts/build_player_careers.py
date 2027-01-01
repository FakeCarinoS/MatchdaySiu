#!/usr/bin/env python3
"""Build player career seasons & valuations from a Kaggle player-scores bulk zip.

Optional: the app works without this file and shows current season + radar derived
from the bundled snapshot. Run this when a player-scores.zip is available:

  python scripts/build_player_careers.py --bulk player-scores.zip --out entry/src/main/resources/rawfile/data/player_careers.json
"""
import argparse
import collections
import csv
import io
import json
import pathlib
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "entry" / "src" / "main" / "resources" / "rawfile" / "data"


def to_int(value):
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return 0


def read_table(zf, name):
    for member in zf.namelist():
        if member.endswith("/" + name) or member == name:
            with zf.open(member) as handle:
                text = io.TextIOWrapper(handle, encoding="utf-8")
                return list(csv.DictReader(text))
    return []


def season_label(date_value):
    year = to_int(str(date_value)[:4])
    if year <= 0:
        return ""
    start = year if to_int(str(date_value)[5:7]) >= 7 else year - 1
    return f"{start}/{str(start + 1)[-2:]}"


def build(bulk_path, out_path):
    market = json.loads((DATA / "market_values.json").read_text(encoding="utf-8"))
    by_tm = collections.defaultdict(list)
    for key, info in (market.get("players") or {}).items():
        tm_id = str(info.get("tm_id") or "")
        if tm_id:
            by_tm[tm_id].append(str(key))

    with zipfile.ZipFile(bulk_path) as zf:
        clubs = {row["club_id"]: row for row in read_table(zf, "clubs.csv")}
        games = {}
        for row in read_table(zf, "games.csv"):
            games[row["game_id"]] = row
        valuations = collections.defaultdict(list)
        for row in read_table(zf, "valuations.csv"):
            valuations[row["player_id"]].append(row)
        seasons = collections.defaultdict(lambda: collections.defaultdict(lambda: {
            "club_id": "", "club": "", "appearances": 0, "goals": 0, "assists": 0,
            "yellow": 0, "red": 0,
        }))
        for row in read_table(zf, "appearances.csv"):
            game = games.get(row.get("game_id"))
            if not game:
                continue
            season = season_label(game.get("date", ""))
            if not season:
                continue
            club_id = row.get("player_club_id") or ""
            club = clubs.get(club_id, {}).get("name", club_id)
            bucket = seasons[row.get("player_id")][season]
            bucket["club_id"] = club_id
            bucket["club"] = club
            bucket["appearances"] += 1
            bucket["goals"] += to_int(row.get("goals"))
            bucket["assists"] += to_int(row.get("assists"))
            bucket["yellow"] += to_int(row.get("yellow_cards"))
            bucket["red"] += to_int(row.get("red_cards"))

    players_out = {}
    for tm_id, keys in by_tm.items():
        history = seasons.get(tm_id, {})
        if not history:
            continue
        val_rows = sorted(valuations.get(tm_id, []), key=lambda r: r.get("date", ""))
        latest_by_season = {}
        for row in val_rows:
            season = season_label(row.get("date", ""))
            season = season.replace(f"{season[:4]}/{season[5:]}", season)
            if season:
                latest_by_season[season] = row
        rows = []
        for season in sorted(history.keys()):
            entry = history[season]
            val = latest_by_season.get(season) or {}
            rows.append({
                "season": season,
                "club": entry["club"],
                "club_id": entry["club_id"],
                "appearances": entry["appearances"],
                "goals": entry["goals"],
                "assists": entry["assists"],
                "yellow": entry["yellow"],
                "red": entry["red"],
                "value": to_int(val.get("market_value_in_eur")),
                "value_date": str(val.get("date") or ""),
                "is_current": False,
            })
        if not rows:
            continue
        for key in keys:
            players_out[key] = {"seasons": rows, "source": "Kaggle player-scores"}

    payload = {
        "source": "Kaggle davidcariboo/player-scores",
        "generated_at": __import__("datetime").datetime.now(__import__("datetime").timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "players": players_out,
    }
    out_path = pathlib.Path(out_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"player_careers.json: {len(players_out)} players")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bulk", required=True)
    parser.add_argument("--out", default=str(DATA / "player_careers.json"))
    args = parser.parse_args()
    build(args.bulk, args.out)


if __name__ == "__main__":
    main()
