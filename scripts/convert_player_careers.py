#!/usr/bin/env python3
"""Convert an upstream/Android player_careers.json into the HarmonyOS schema.

Usage:
  python scripts/convert_player_careers.py <source_player_careers.json> <out.json>
"""
import json
import pathlib
import sys


def convert(src: pathlib.Path, out: pathlib.Path):
    data = json.loads(src.read_text(encoding="utf-8"))
    clubs = data.get("clubs") or {}
    players = data.get("players") or {}
    result = {}
    for pid, entry in players.items():
        seasons = entry.get("seasons") or []
        values = {}
        for val in entry.get("values") or []:
            season = str(val.get("season") or "")
            if season:
                values[season] = val
        rows = []
        for season_row in sorted(seasons, key=lambda r: str(r.get("season") or "")):
            season = str(season_row.get("season") or "")
            if not season:
                continue
            club_id = str(season_row.get("club_id") or "")
            club = (clubs.get(club_id) or {}).get("name", "")
            val = values.get(season) or {}
            if not club:
                club = str(val.get("club_name") or "")
            rows.append({
                "season": season,
                "club": club,
                "club_id": "",
                "appearances": int(season_row.get("apps") or 0),
                "goals": int(season_row.get("goals") or 0),
                "assists": int(season_row.get("assists") or 0),
                "yellow": int(season_row.get("yellow") or 0),
                "red": int(season_row.get("red") or 0),
                "value": int(val.get("value_eur") or 0),
                "value_date": str(val.get("date") or ""),
                "is_current": bool(season_row.get("current") or season == data.get("current_season")),
            })
        if rows:
            result[str(pid)] = {
                "seasons": rows,
                "source": data.get("source") or "Kaggle player-scores / Transfermarkt",
            }
    payload = {
        "generated_at": data.get("generated_at_local") or "",
        "source": "Transfermarkt player-scores Kaggle bulk + ESPN 2026/27 squad totals + Transfermarkt current market values",
        "players": result,
    }
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"players={len(result)} rows={sum(len(v['seasons']) for v in result.values())} size={out.stat().st_size/1024/1024:.2f}MB")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    convert(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))
