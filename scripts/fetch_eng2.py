#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Fetch EFL Championship (ESPN eng.2) data and merge it into the HarmonyOS snapshot.

Usage:
    python scripts/fetch_eng2.py
"""

from __future__ import annotations

import base64
import csv
import io
import json
import math
import re
import time
import unicodedata
import zipfile
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timedelta, timezone, time as clock_time
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "entry" / "src" / "main" / "resources" / "rawfile" / "data"
RAW_CACHE = ROOT / ".cache" / "eng2"
LOGOS = ROOT / "entry" / "src" / "main" / "resources" / "rawfile" / "logos"
LOGOS_SMALL = ROOT / "entry" / "src" / "main" / "resources" / "rawfile" / "logos_small"
LEAGUE_LOGOS = ROOT / "entry" / "src" / "main" / "resources" / "rawfile" / "leagues"

BEIJING = ZoneInfo("Asia/Shanghai")
UTC = timezone.utc

COMP_KEY = "eng2"
ESPN_SLUG = "eng.2"
SEASON_START = 2026
MONTHS = [f"{SEASON_START}{m:02d}" for m in range(8, 13)] + [
    f"{SEASON_START + 1}{m:02d}" for m in range(1, 7)
]

API_SITE = "https://site.web.api.espn.com/apis/site/v2/sports/soccer"
API_STANDINGS = "https://site.web.api.espn.com/apis/v2/sports/soccer"
API_CORE = "https://sports.core.api.espn.com/v2/sports/soccer"
HEADERS = {"User-Agent": "Mozilla/5.0 (MatchdaySiu data fetch)"}
FC26_ZIP = ROOT.parent / ".preview" / "fc26_player_ratings.zip"

FC_TEAM_ALIASES = {
    "charlton ath": "Charlton Athletic",
    "norwich": "Norwich City",
    "preston": "Preston North End",
    "qpr": "Queens Park Rangers",
    "sheffield utd": "Sheffield United",
    "west brom": "West Bromwich Albion",
    "ipswich": "Ipswich Town",
}

TIMELINE_GOAL_KINDS = {"goal", "header_goal", "volley_goal", "free_kick_goal", "penalty_goal", "own_goal"}

TEAM_ZH: dict[str, str] = {
    "Birmingham City": "伯明翰",
    "Blackburn Rovers": "布莱克本流浪者",
    "Bolton Wanderers": "博尔顿流浪者",
    "Bristol City": "布里斯托尔城",
    "Burnley": "伯恩利",
    "Cardiff City": "卡迪夫城",
    "Charlton Athletic": "查尔顿竞技",
    "Derby County": "德比郡",
    "Lincoln City": "林肯城",
    "Middlesbrough": "米德尔斯堡",
    "Millwall": "米尔沃尔",
    "Norwich City": "诺维奇",
    "Portsmouth": "朴茨茅斯",
    "Preston North End": "普雷斯顿",
    "Queens Park Rangers": "女王公园巡游者",
    "Sheffield United": "谢菲尔德联",
    "Southampton": "南安普顿",
    "Stoke City": "斯托克城",
    "Swansea City": "斯旺西",
    "Watford": "沃特福德",
    "West Bromwich Albion": "西布罗姆维奇",
    "West Ham United": "西汉姆联",
    "Wolverhampton Wanderers": "狼队",
    "Wrexham": "雷克瑟姆",
}

SLOT_INFO = {
    "GK": ("GK", "门将", 50, 89),
    "DEF_L": ("DEF", "左后卫", 12, 72),
    "DEF_C": ("DEF", "中后卫", 50, 72),
    "DEF_R": ("DEF", "右后卫", 88, 72),
    "MID_L": ("MID", "左中场", 20, 45),
    "MID_C": ("MID", "中场", 50, 45),
    "MID_R": ("MID", "右中场", 80, 45),
    "FWD_L": ("FWD", "左边锋", 20, 20),
    "FWD_C": ("FWD", "中锋", 50, 20),
    "FWD_R": ("FWD", "右边锋", 80, 20),
}


def log(message: str) -> None:
    print(message, flush=True)


def fetch_json(url: str, retries: int = 4) -> dict[str, Any]:
    last_error: Exception | None = None
    for attempt in range(retries):
        try:
            req = Request(url, headers=HEADERS)
            with urlopen(req, timeout=45) as resp:
                payload = json.loads(resp.read().decode("utf-8"))
            if not isinstance(payload, dict):
                raise ValueError("response is not a JSON object")
            return payload
        except Exception as exc:  # noqa: BLE001
            last_error = exc
            time.sleep(1.2 * (attempt + 1))
    raise RuntimeError(f"request failed: {url}\n{last_error}")


def cached_json(name: str, url: str, refresh: bool = False) -> dict[str, Any]:
    RAW_CACHE.mkdir(parents=True, exist_ok=True)
    path = RAW_CACHE / f"{name}.json"
    if path.exists() and not refresh:
        return json.loads(path.read_text(encoding="utf-8"))
    payload = fetch_json(url)
    path.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
    return payload


def download(url: str, dest: Path, refresh: bool = False) -> None:
    if dest.exists() and not refresh:
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = Request(url, headers=HEADERS)
    for attempt in range(4):
        try:
            with urlopen(req, timeout=45) as resp:
                dest.write_bytes(resp.read())
            return
        except Exception:  # noqa: BLE001
            time.sleep(1.2 * (attempt + 1))
    raise RuntimeError(f"download failed: {url}")


def read_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def write_json(path: Path, payload: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    path.write_text(text, encoding="utf-8", newline="\n")


def color_hex(value: str | None, fallback: str = "#1E6FD9") -> str:
    if not value:
        return fallback
    v = value.strip()
    if not v.startswith("#"):
        v = "#" + v
    return v


def iso_z(dt: datetime) -> str:
    return dt.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")


def norm_name(text: str) -> str:
    base = unicodedata.normalize("NFKD", text or "")
    base = "".join(ch for ch in base if not unicodedata.combining(ch))
    base = base.lower().replace("-", " ").replace("'", " ").replace(".", " ").replace("’", " ")
    return " ".join(base.split())


def fc_team_name(name: str) -> str:
    key = norm_name(name)
    return FC_TEAM_ALIASES.get(key, name or "")


def load_fc26_players() -> list[dict[str, str]]:
    if not FC26_ZIP.exists():
        log(f"  [warn] FC26 ratings archive not found: {FC26_ZIP}")
        return []
    with zipfile.ZipFile(FC26_ZIP) as zf:
        with zf.open("ea_fc26_players.csv") as handle:
            reader = csv.DictReader(io.TextIOWrapper(handle, encoding="utf-8"))
            return [dict(row) for row in reader]


def match_fc26(rows: list[dict[str, str]], parsed_rosters: dict[str, list[dict[str, Any]]],
               team_by_id: dict[str, dict[str, Any]]) -> dict[str, dict[str, Any]]:
    if not rows:
        return {}
    index: dict[str, list[dict[str, str]]] = {}
    for row in rows:
        full = f"{row.get('firstName') or ''} {row.get('lastName') or ''}"
        keys = [norm_name(full), norm_name(row.get("commonName") or "")]
        for key in keys:
            if key:
                index.setdefault(key, []).append(row)
    out: dict[str, dict[str, Any]] = {}
    for tid, roster in parsed_rosters.items():
        raw_team = norm_name(team_by_id[tid]["raw_name"])
        for player in roster:
            candidates = index.get(norm_name(player["name"]), [])
            if not candidates:
                continue
            best = candidates[0]
            best_score = -1
            for row in candidates:
                score = 0
                if "championship" in (row.get("leagueName") or "").lower():
                    score += 2
                fc_team = norm_name(fc_team_name(row.get("team") or ""))
                if fc_team == raw_team or (len(fc_team) >= 5 and raw_team.startswith(fc_team[:5])) \
                        or (len(raw_team) >= 5 and fc_team.startswith(raw_team[:5])):
                    score += 4
                if score > best_score:
                    best_score = score
                    best = row
            sofifa_id = str(best.get("id") or "")
            if not sofifa_id:
                continue
            try:
                rating = int(float(best.get("overallRating") or 0))
            except (TypeError, ValueError):
                rating = 0
            foot = ""
            pf = str(best.get("preferredFoot") or "")
            if pf == "1":
                foot = "right"
            elif pf == "2":
                foot = "left"
            out[player["id"]] = {
                "sofifa_id": sofifa_id,
                "rating": rating,
                "foot": foot,
                "fc_team": str(best.get("team") or ""),
                "fc_league": str(best.get("leagueName") or ""),
            }
    return out


def pos_group_of(raw_position: str) -> str:
    value = (raw_position or "").lower()
    if "goalkeeper" in value:
        return "gk"
    if "back" in value or "defender" in value:
        return "df"
    if "midfield" in value:
        return "mf"
    return "fw"


def estimate_market_values(market: dict[str, Any], squads_old: dict[str, Any],
                           fc_rows: list[dict[str, str]],
                           parsed_rosters: dict[str, list[dict[str, Any]]],
                           fc_matches: dict[str, dict[str, Any]]) -> dict[str, int]:
    eng_ids = {p["id"] for roster in parsed_rosters.values() for p in roster}
    fc_index: dict[str, list[dict[str, str]]] = {}
    for row in fc_rows:
        full = f"{row.get('firstName') or ''} {row.get('lastName') or ''}"
        key = norm_name(full)
        if key:
            fc_index.setdefault(key, []).append(row)
    age_by_id: dict[str, int] = {}
    pos_by_id: dict[str, str] = {}
    for team in (squads_old.get("teams") or {}).values():
        for p in team.get("common_starters") or []:
            pid = str(p.get("id") or "")
            if pid:
                age_by_id[pid] = int(p.get("age") or 0)
                pos_by_id[pid] = str(p.get("position_name") or "")
    samples_x: list[list[float]] = []
    samples_y: list[float] = []
    players = market.get("players") or {}
    for pid, entry in players.items():
        if pid in eng_ids:
            continue
        value = float(entry.get("value") or 0)
        if value <= 0:
            continue
        key = norm_name(entry.get("tm_name") or "")
        rows = fc_index.get(key) or []
        if not rows:
            continue
        try:
            rating = int(float(rows[0].get("overallRating") or 0))
        except (TypeError, ValueError):
            continue
        age = age_by_id.get(pid, 0)
        if age <= 0:
            continue
        group = pos_group_of(entry.get("tm_position") or pos_by_id.get(pid, ""))
        r = rating / 100.0
        a = age / 10.0
        samples_x.append([1.0, r, a, a * a, r * r, r * a,
                          1.0 if group == "gk" else 0.0,
                          1.0 if group == "df" else 0.0,
                          1.0 if group == "mf" else 0.0])
        samples_y.append(math.log(value))

    coefficients: list[float] = []
    r2 = 0.0
    if len(samples_x) >= 50:
        try:
            import numpy as np  # type: ignore

            x_mat = np.asarray(samples_x, dtype=float)
            y_vec = np.asarray(samples_y, dtype=float)
            coef, *_ = np.linalg.lstsq(x_mat, y_vec, rcond=None)
            coefficients = [float(c) for c in coef]
            pred = x_mat @ coef
            ss_res = float(np.sum((y_vec - pred) ** 2))
            ss_tot = float(np.sum((y_vec - np.mean(y_vec)) ** 2))
            r2 = 1.0 - ss_res / ss_tot if ss_tot > 0 else 0.0
        except Exception as exc:  # noqa: BLE001
            log(f"  [warn] market value regression unavailable: {exc}")
    if not coefficients:
        coefficients = [-2.0, 8.0, -0.4, 0.05, 0.0, 0.0, -0.35, -0.15, -0.05]
    log(f"  value model: {len(samples_x)} samples, R2={r2:.3f}")

    ratings = [m["rating"] for m in fc_matches.values() if m.get("rating", 0) > 0]
    ratings.sort()
    fallback_rating = ratings[len(ratings) // 2] if ratings else 64

    def predict(rating: int, age: int, group: str) -> int:
        r = (rating if rating > 0 else fallback_rating) / 100.0
        a = max(15, min(40, age if age > 0 else 25)) / 10.0
        feats = [1.0, r, a, a * a, r * r, r * a,
                 1.0 if group == "gk" else 0.0,
                 1.0 if group == "df" else 0.0,
                 1.0 if group == "mf" else 0.0]
        z = sum(c * f for c, f in zip(coefficients, feats))
        value = math.exp(z) * 0.45
        value = max(50000.0, min(30000000.0, value))
        if value >= 1000000:
            value = round(value / 100000.0) * 100000
        elif value >= 100000:
            value = round(value / 50000.0) * 50000
        else:
            value = round(value / 10000.0) * 10000
        return int(value)

    values: dict[str, int] = {}
    for roster in parsed_rosters.values():
        for player in roster:
            meta = fc_matches.get(player["id"]) or {}
            values[player["id"]] = predict(
                int(meta.get("rating") or 0),
                int(player.get("age") or 0),
                pos_group_of(player.get("position_name") or ""),
            )
    return values


def fetch_portraits(fc_matches: dict[str, dict[str, Any]]) -> dict[str, str]:
    photo_ids = sorted({m["sofifa_id"] for m in fc_matches.values() if m.get("sofifa_id")})
    if not photo_ids:
        return {}
    cache_path = RAW_CACHE / "portraits.json"
    cache: dict[str, str] = {}
    if cache_path.exists():
        cache = json.loads(cache_path.read_text(encoding="utf-8"))
    try:
        from PIL import Image  # type: ignore
    except Exception as exc:  # noqa: BLE001
        log(f"  [warn] Pillow unavailable, skip portraits: {exc}")
        return cache
    todo = [pid for pid in photo_ids if pid not in cache]
    log(f"  portraits: {len(photo_ids)} matched, {len(todo)} to download")
    if not todo:
        return cache

    def fetch_one(pid: str) -> tuple[str, str]:
        code = pid.zfill(6)
        url = f"https://cdn.sofifa.net/players/{code[:3]}/{code[3:]}/26_120.png"
        req = Request(url, headers={
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131 Safari/537.36",
            "Referer": "https://sofifa.com/",
            "Accept": "image/avif,image/webp,image/png,*/*",
        })
        for attempt in range(4):
            try:
                with urlopen(req, timeout=35) as resp:
                    raw = resp.read()
                im = Image.open(io.BytesIO(raw))
                if "A" in im.getbands() or ("transparency" in im.info):
                    im = im.convert("RGBA")
                    bg = Image.new("RGBA", im.size, (247, 249, 243, 255))
                    bg.alpha_composite(im)
                    im = bg.convert("RGB")
                else:
                    im = im.convert("RGB")
                im = im.resize((112, 112), Image.LANCZOS)
                buf = io.BytesIO()
                im.save(buf, "WEBP", quality=82, method=6)
                return pid, "data:image/webp;base64," + base64.b64encode(buf.getvalue()).decode("ascii")
            except Exception:  # noqa: BLE001
                time.sleep(0.8 * (attempt + 1))
        return pid, ""

    done = 0
    with ThreadPoolExecutor(max_workers=8) as pool:
        futures = {pool.submit(fetch_one, pid): pid for pid in todo}
        for future in as_completed(futures):
            pid, uri = future.result()
            done += 1
            if uri:
                cache[pid] = uri
            if done % 50 == 0 or done == len(todo):
                cache_path.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")),
                                      encoding="utf-8")
                log(f"    portraits {done}/{len(todo)} ok={len(cache)}")
    cache_path.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")),
                          encoding="utf-8")
    return cache


def apply_portraits_and_squad_updates(portraits: dict[str, str],
                                      fc_matches: dict[str, dict[str, Any]],
                                      squads_teams: dict[str, Any]) -> None:
    if portraits:
        shards: dict[int, dict[str, Any]] = {}
        changed: set[int] = set()
        for bucket in range(16):
            path = DATA / f"player_photos_{bucket}.json"
            if path.exists():
                payload = read_json(path)
                payload.setdefault("photos", {})
                payload["version"] = payload.get("version", 1)
            else:
                payload = {"version": 1, "photos": {}}
            shards[bucket] = payload
        for pid, uri in portraits.items():
            try:
                bucket = abs(int(pid)) % 16
            except ValueError:
                bucket = sum(pid.encode("utf-8")) % 16
            if shards[bucket]["photos"].get(pid) != uri:
                shards[bucket]["photos"][pid] = uri
                changed.add(bucket)
        for bucket in changed:
            write_json(DATA / f"player_photos_{bucket}.json", shards[bucket])
        log(f"  portraits merged into {len(changed)} photo shards")

    updated = 0
    for team in squads_teams.values():
        if team.get("league") != COMP_KEY:
            continue
        for p in team.get("common_starters") or []:
            meta = fc_matches.get(str(p.get("id") or ""))
            if not meta:
                continue
            if meta.get("sofifa_id"):
                p["photo_id"] = meta["sofifa_id"]
                p["photo_edition"] = 26
            if meta.get("foot"):
                p["foot"] = meta["foot"]
            updated += 1
    log(f"  squad portrait/foot fields updated: {updated}")


def tx_kind(raw_type: str) -> str:
    value = (raw_type or "").lower()
    if "loan" in value and ("end" in value or "return" in value):
        return "endOfLoan"
    if "loan" in value:
        return "loan"
    if "free" in value:
        return "freeTransfer"
    if "undisclosed" in value or "unknown" in value:
        return ""
    return "transfer"


def parse_ref_team_id(ref: Any) -> str:
    if not isinstance(ref, dict):
        return ""
    href = str(ref.get("$ref") or "")
    match = re.search(r"/teams/(\d+)", href)
    return match.group(1) if match else ""


def build_transfers(parsed_rosters: dict[str, list[dict[str, Any]]],
                    values: dict[str, int], team_by_id: dict[str, dict[str, Any]]) -> dict[str, list[dict[str, Any]]]:
    all_players = [p for roster in parsed_rosters.values() for p in roster]
    player_by_id = {p["id"]: p for p in all_players}
    log(f"  fetching transactions for {len(all_players)} players...")
    payloads: dict[str, dict[str, Any]] = {}

    def fetch_tx(pid: str) -> tuple[str, dict[str, Any]]:
        path = RAW_CACHE / f"tx_{pid}.json"
        if path.exists():
            try:
                return pid, json.loads(path.read_text(encoding="utf-8"))
            except Exception:  # noqa: BLE001
                pass
        url = f"{API_CORE}/athletes/{pid}/transactions?lang=en&region=us"
        payload: dict[str, Any] = {"count": 0, "items": []}
        try:
            req = Request(url, headers=HEADERS)
            with urlopen(req, timeout=12) as resp:
                payload = json.loads(resp.read().decode("utf-8"))
        except HTTPError as exc:
            if exc.code != 404:
                try:
                    time.sleep(0.8)
                    with urlopen(Request(url, headers=HEADERS), timeout=12) as resp:
                        payload = json.loads(resp.read().decode("utf-8"))
                except Exception:  # noqa: BLE001
                    payload = {"count": 0, "items": []}
        except Exception:  # noqa: BLE001
            payload = {"count": 0, "items": []}
        try:
            path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
                            encoding="utf-8")
        except Exception:  # noqa: BLE001
            pass
        return pid, payload

    with ThreadPoolExecutor(max_workers=16) as pool:
        futures = [pool.submit(fetch_tx, p["id"]) for p in all_players]
        for idx, future in enumerate(as_completed(futures)):
            pid, payload = future.result()
            payloads[pid] = payload
            if (idx + 1) % 100 == 0 or idx + 1 == len(all_players):
                log(f"    transactions {idx + 1}/{len(all_players)}")

    eng_team_ids = set(team_by_id.keys())
    team_name_cache_path = RAW_CACHE / "team_names.json"
    team_names: dict[str, str] = {}
    if team_name_cache_path.exists():
        team_names = json.loads(team_name_cache_path.read_text(encoding="utf-8"))
    for tid, team in team_by_id.items():
        team_names[tid] = team["raw_name"]

    raw_items: list[tuple[str, dict[str, Any]]] = []
    other_ids: set[str] = set()
    for pid, payload in payloads.items():
        for item in payload.get("items") or []:
            date_text = str(item.get("date") or "")[:10]
            if not date_text or date_text < "2026-06-01" or date_text > "2027-06-30":
                continue
            from_id = parse_ref_team_id(item.get("from"))
            to_id = parse_ref_team_id(item.get("to"))
            if from_id not in eng_team_ids and to_id not in eng_team_ids:
                continue
            raw_items.append((pid, item))
            if from_id and to_id:
                other_ids.add(from_id)
                other_ids.add(to_id)

    def resolve_team(tid: str) -> tuple[str, str]:
        return tid, team_names.get(tid, tid)

    todo_ids = [tid for tid in other_ids if tid not in team_names]
    if todo_ids:
        def fetch_team(tid: str) -> tuple[str, str]:
            try:
                payload = cached_json(f"team_{tid}", f"{API_CORE}/teams/{tid}?lang=en&region=us")
                return tid, str(payload.get("displayName") or payload.get("name") or tid)
            except Exception:  # noqa: BLE001
                return tid, tid
        with ThreadPoolExecutor(max_workers=8) as pool:
            for tid, name in pool.map(fetch_team, todo_ids):
                team_names[tid] = name
        team_name_cache_path.write_text(json.dumps(team_names, ensure_ascii=False), encoding="utf-8")

    by_team: dict[str, list[dict[str, Any]]] = {tid: [] for tid in eng_team_ids}
    seen: set[str] = set()
    for pid, item in raw_items:
        from_id = parse_ref_team_id(item.get("from"))
        to_id = parse_ref_team_id(item.get("to"))
        player = player_by_id.get(pid) or {}
        date_text = str(item.get("date") or "")[:10]
        raw_type = str(item.get("type") or "")
        kind = tx_kind(raw_type)
        try:
            amount = float(item.get("amount") or 0)
        except (TypeError, ValueError):
            amount = 0.0
        fee = amount if amount > 0 else None
        targets: list[tuple[str, str]] = []
        if to_id in eng_team_ids:
            targets.append((to_id, "in"))
        if from_id in eng_team_ids:
            targets.append((from_id, "out"))
        for tid, direction in targets:
            other_id = from_id if direction == "in" else to_id
            other_club = team_names.get(other_id, "")
            key = f"{tid}|{pid}|{date_text}|{direction}|{other_id}"
            if key in seen:
                continue
            seen.add(key)
            by_team[tid].append({
                "direction": direction,
                "player": player.get("name") or "",
                "player_id": pid,
                "position": player.get("position_name") or "",
                "age": player.get("age") or None,
                "market_value": values.get(pid) or 0,
                "image": "",
                "other_club": other_club,
                "date": date_text,
                "type": kind,
                "fee": fee,
                "_raw_type": raw_type,
            })
    for tid, rows in by_team.items():
        rows.sort(key=lambda r: r.get("date") or "", reverse=True)
        for r in rows:
            r.pop("_raw_type", None)
    total = sum(len(v) for v in by_team.values())
    log(f"  transfers: {total} records across {sum(1 for v in by_team.values() if v)} clubs")
    return by_team


def build_transfers_from_fc26(fc_matches: dict[str, dict[str, Any]],
                              parsed_rosters: dict[str, list[dict[str, Any]]],
                              values: dict[str, int],
                              team_by_id: dict[str, dict[str, Any]]) -> dict[str, list[dict[str, Any]]]:
    by_team: dict[str, list[dict[str, Any]]] = {tid: [] for tid in team_by_id}
    team_by_norm = {norm_name(team["raw_name"]): tid for tid, team in team_by_id.items()}
    seen: set[str] = set()
    for tid, team in team_by_id.items():
        current_raw = team["raw_name"]
        current_norm = norm_name(current_raw)
        for player in parsed_rosters[tid]:
            meta = fc_matches.get(player["id"])
            if not meta:
                continue
            old_raw = fc_team_name(meta.get("fc_team") or "")
            old_norm = norm_name(old_raw)
            if not old_raw or old_norm == current_norm:
                continue
            base = {
                "player": player["name"],
                "player_id": player["id"],
                "position": player["position_name"],
                "age": player["age"] or None,
                "market_value": values.get(player["id"]) or 0,
                "image": "",
                "date": "2026-07-01",
                "type": "transfer",
                "fee": None,
            }
            key_in = f"{tid}|{player['id']}|in"
            if key_in not in seen:
                seen.add(key_in)
                rec = dict(base)
                rec["direction"] = "in"
                rec["other_club"] = old_raw
                by_team[tid].append(rec)
            old_tid = team_by_norm.get(old_norm)
            if old_tid is not None and old_tid != tid:
                key_out = f"{old_tid}|{player['id']}|out"
                if key_out not in seen:
                    seen.add(key_out)
                    rec = dict(base)
                    rec["direction"] = "out"
                    rec["other_club"] = current_raw
                    by_team[old_tid].append(rec)
    for rows in by_team.values():
        rows.sort(key=lambda r: r.get("player") or "")
    total = sum(len(v) for v in by_team.values())
    log(f"  transfers (FC26 team diff): {total} records across {sum(1 for v in by_team.values() if v)} clubs")
    return by_team


def normalize_summary_keys(summary: dict[str, Any]) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    for ev in summary.get("keyEvents") or []:
        typ = ev.get("type") or {}
        text = str(typ.get("text") or "")
        tl = text.lower()
        if not (ev.get("scoringPlay") or "goal" in tl or "penalty" in tl or "card" in tl):
            continue
        attrs = []
        for p in ev.get("participants") or []:
            athlete = p.get("athlete") or {}
            attrs.append({
                "id": athlete.get("id"),
                "name": athlete.get("displayName"),
            })
        out.append({
            "id": ev.get("id"),
            "type": text,
            "text": ev.get("text"),
            "shortText": ev.get("shortText"),
            "clock": (ev.get("clock") or {}).get("displayValue"),
            "clockValue": (ev.get("clock") or {}).get("value"),
            "period": (ev.get("period") or {}).get("number"),
            "team": (ev.get("team") or {}).get("id"),
            "teamName": (ev.get("team") or {}).get("displayName"),
            "scoringPlay": bool(ev.get("scoringPlay")),
            "shootout": bool(ev.get("shootout")),
            "participants": attrs,
            "wallclock": ev.get("wallclock"),
        })
    return out


def timeline_kind(type_text: str, scoring: bool) -> str | None:
    t = (type_text or "").strip()
    if t == "Own Goal":
        return "own_goal"
    if t == "Penalty - Scored":
        return "penalty_goal"
    if t == "Penalty - Saved":
        return "penalty_saved"
    if t == "Penalty - Missed":
        return "penalty_missed"
    if t == "Penalty - Hit Woodwork":
        return "penalty_woodwork"
    if t == "Yellow Card":
        return "yellow_card"
    if t == "Red Card":
        return "red_card"
    if t == "Goal - Header":
        return "header_goal"
    if t == "Goal - Volley":
        return "volley_goal"
    if t == "Goal - Free-kick":
        return "free_kick_goal"
    if scoring and "goal" in t.lower():
        return "goal"
    return None


def parse_timeline(keys: list[dict[str, Any]], home_id: str, away_id: str) -> list[dict[str, Any]]:
    home_score = 0
    away_score = 0
    timeline: list[dict[str, Any]] = []
    for ev in keys:
        if ev.get("shootout"):
            continue
        kind = timeline_kind(str(ev.get("type") or ""), bool(ev.get("scoringPlay")))
        if not kind:
            continue
        team_id = str(ev.get("team") or "")
        if team_id not in {home_id, away_id}:
            continue
        side = "home" if team_id == home_id else "away"
        participants = [p for p in (ev.get("participants") or []) if p.get("name")]
        player = participants[0] if participants else None
        assist = (participants[1] if len(participants) > 1 and kind in TIMELINE_GOAL_KINDS
                  and kind not in {"own_goal", "penalty_goal"} else None)
        if kind in TIMELINE_GOAL_KINDS:
            if side == "home":
                home_score += 1
            else:
                away_score += 1
        minute = str(ev.get("clock") or "").strip()
        if not minute:
            try:
                minute = f"{int(float(ev.get('clockValue') or 0) // 60)}'"
            except (TypeError, ValueError):
                minute = ""
        timeline.append({
            "id": str(ev.get("id") or ""),
            "kind": kind,
            "minute": minute,
            "clock_seconds": int(float(ev.get("clockValue") or 0)),
            "period": int(ev.get("period") or 1),
            "side": side,
            "team_id": team_id,
            "player_id": str(player.get("id") or "") if player else "",
            "player": str(player.get("name") or "") if player else "",
            "assist_id": str(assist.get("id") or "") if assist else "",
            "assist": str(assist.get("name") or "") if assist else "",
            "score_after": f"{home_score}:{away_score}",
            "raw_type": str(ev.get("type") or ""),
        })
    return timeline


def merge_timelines(matches: list[dict[str, Any]]) -> None:
    path = DATA / "match_timeline.json"
    payload = read_json(path) if path.exists() else {"version": 1, "matches": {}}
    timelines = payload.setdefault("matches", {})
    for key in [k for k in timelines if str(k).startswith(f"{COMP_KEY}:")]:
        timelines.pop(key, None)
    finished = [m for m in matches if m.get("is_past")]
    log(f"  timelines: fetching {len(finished)} finished matches...")

    def fetch_keys(match: dict[str, Any]) -> tuple[dict[str, Any], list[dict[str, Any]]]:
        eid = str(match.get("event_id") or "")
        cache_path = RAW_CACHE / f"summary_{eid}.json"
        if cache_path.exists():
            keys = json.loads(cache_path.read_text(encoding="utf-8"))
            return match, keys
        summary = fetch_json(f"{API_SITE}/{ESPN_SLUG}/summary?event={eid}")
        keys = normalize_summary_keys(summary)
        cache_path.write_text(json.dumps(keys, ensure_ascii=False, separators=(",", ":")),
                              encoding="utf-8")
        return match, keys

    done = 0
    total_events = 0
    with ThreadPoolExecutor(max_workers=8) as pool:
        futures = [pool.submit(fetch_keys, m) for m in finished]
        for future in as_completed(futures):
            match, keys = future.result()
            done += 1
            timeline = parse_timeline(keys, str(match["home"]["id"]), str(match["away"]["id"]))
            if timeline:
                timelines[f"{COMP_KEY}:{match['event_id']}"] = timeline
                total_events += len(timeline)
            if done % 40 == 0 or done == len(finished):
                log(f"    timelines {done}/{len(finished)} events={total_events}")
    write_json(path, payload)


def long_team_name(team_id: str, table: dict[str, dict[str, Any]], raw_name: str) -> str:
    row = table.get(team_id)
    if row and row.get("name"):
        return str(row["name"])
    return TEAM_ZH.get(raw_name, raw_name)


def parse_team(team: dict[str, Any]) -> dict[str, Any]:
    team_id = str(team.get("id", ""))
    raw_name = str(team.get("displayName") or team.get("name") or "")
    name = TEAM_ZH.get(raw_name, raw_name)
    abbr = str(team.get("abbreviation") or name[:3].upper())
    color = color_hex(team.get("color"))
    return {
        "id": team_id,
        "raw_name": raw_name,
        "name": name,
        "abbr": abbr,
        "color": color,
        "logo_path": f"assets/team-logos/{team_id}.png",
        "logo_url": f"https://a.espncdn.com/i/teamlogos/soccer/500/{team_id}.png",
    }


def parse_standings(payload: dict[str, Any]) -> list[dict[str, Any]]:
    children = payload.get("children") or []
    if not children:
        raise RuntimeError("standings payload has no children")
    entries = ((children[0].get("standings") or {}).get("entries")) or []
    rows: list[dict[str, Any]] = []
    for idx, entry in enumerate(entries):
        team = parse_team(entry.get("team") or {})
        stats: dict[str, Any] = {}
        for stat in entry.get("stats") or []:
            name = str(stat.get("name") or "")
            if name:
                stats[name] = stat.get("value")
        gp = int(stats.get("gamesPlayed") or 0)
        w = int(stats.get("wins") or 0)
        d = int(stats.get("ties") or 0)
        l = int(stats.get("losses") or 0)
        gf = int(stats.get("pointsFor") or 0)
        ga = int(stats.get("pointsAgainst") or 0)
        gd = int(stats.get("pointDifferential") or (gf - ga))
        pts = int(stats.get("points") or 0)
        rows.append(
            {
                "rank": idx + 1,
                "team_id": team["id"],
                "name": team["name"],
                "name_en": team["raw_name"],
                "abbr": team["abbr"],
                "color": team["color"],
                "logo_path": team["logo_path"],
                "logo_url": team["logo_url"],
                "gp": gp,
                "w": w,
                "d": d,
                "l": l,
                "gf": gf,
                "ga": ga,
                "gd": gd,
                "pts": pts,
            }
        )
    if len(rows) < 20:
        raise RuntimeError(f"unexpected Championship standings rows: {len(rows)}")
    return rows


def parse_matches(month_payloads: list[dict[str, Any]], table: dict[str, dict[str, Any]],
                  moment: datetime) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    seen: set[str] = set()
    for payload in month_payloads:
        for event in payload.get("events") or []:
            competitions = event.get("competitions") or []
            if not competitions:
                continue
            comp = competitions[0]
            competitors = comp.get("competitors") or []
            home_raw = next((c for c in competitors if c.get("homeAway") == "home"), None)
            away_raw = next((c for c in competitors if c.get("homeAway") == "away"), None)
            if not home_raw or not away_raw:
                continue
            status = ((comp.get("status") or {}).get("type") or {})
            state = str(status.get("state") or "")
            if state not in {"pre", "post"}:
                continue
            raw_date = event.get("date") or comp.get("date") or ""
            if not raw_date:
                continue
            start = datetime.fromisoformat(str(raw_date).replace("Z", "+00:00")).astimezone(UTC)
            is_past = state == "post"
            if not is_past and start <= moment:
                continue
            event_id = str(event.get("id") or "")
            if not event_id or event_id in seen:
                continue
            seen.add(event_id)

            home_id = str((home_raw.get("team") or {}).get("id") or "")
            away_id = str((away_raw.get("team") or {}).get("id") or "")
            home_raw_name = str((home_raw.get("team") or {}).get("displayName") or "")
            away_raw_name = str((away_raw.get("team") or {}).get("displayName") or "")
            home_name = long_team_name(home_id, table, home_raw_name)
            away_name = long_team_name(away_id, table, away_raw_name)

            start_bj = start.astimezone(BEIJING)
            detail = str(status.get("detail") or "")
            time_confirmed = True if is_past else (
                bool(comp.get("timeValid")) and detail.upper() != "TBD"
            )
            home_score: int | None = None
            away_score: int | None = None
            score_text: str | None = None
            if is_past:
                try:
                    home_score = int(float(str(home_raw.get("score"))))
                    away_score = int(float(str(away_raw.get("score"))))
                    score_text = f"{home_score}:{away_score}"
                except (TypeError, ValueError):
                    continue

            reminder_date = start_bj.date() - timedelta(days=1)
            reminder_bj = datetime.combine(reminder_date, clock_time(9, 0), tzinfo=BEIJING)
            reminder_utc = reminder_bj.astimezone(UTC)
            venue = ((comp.get("venue") or {}).get("fullName")
                     or (event.get("venue") or {}).get("displayName") or "")
            out.append(
                {
                    "id": f"{COMP_KEY}-{event_id}",
                    "event_id": event_id,
                    "competition": COMP_KEY,
                    "start_utc": iso_z(start),
                    "date_cst": start_bj.strftime("%Y-%m-%d"),
                    "time_cst": start_bj.strftime("%H:%M"),
                    "month_cst": start_bj.strftime("%Y-%m"),
                    "weekday_cst": start_bj.isoweekday(),
                    "time_confirmed": time_confirmed,
                    "is_past": is_past,
                    "match_status": "final" if is_past else "scheduled",
                    "home_score": home_score,
                    "away_score": away_score,
                    "score_text": score_text,
                    "venue": venue,
                    "reminder_at_utc": iso_z(reminder_utc),
                    "home": {"id": home_id, "name": home_name, "name_en": home_raw_name},
                    "away": {"id": away_id, "name": away_name, "name_en": away_raw_name},
                }
            )
    out.sort(key=lambda m: m.get("start_utc") or "")
    return out


def stat_value(stats: dict[str, Any], name: str) -> int:
    value = stats.get(name)
    try:
        return int(round(float(value)))
    except (TypeError, ValueError):
        return 0


def parse_roster(payload: dict[str, Any], team: dict[str, Any]) -> list[dict[str, Any]]:
    players: list[dict[str, Any]] = []
    for athlete in payload.get("athletes") or []:
        athlete_id = str(athlete.get("id") or "")
        if not athlete_id:
            continue
        display_name = str(athlete.get("displayName") or athlete.get("fullName") or "")
        if not display_name:
            continue
        pos = athlete.get("position") or {}
        pos_name = str(pos.get("displayName") or pos.get("name") or "")
        pos_short = "G"
        if "Back" in pos_name or "Defender" in pos_name:
            pos_short = "D"
        elif "Midfield" in pos_name:
            pos_short = "M"
        elif "Forward" in pos_name or "Winger" in pos_name or "Striker" in pos_name or "Attacker" in pos_name:
            pos_short = "F"
        elif "Goalkeeper" in pos_name:
            pos_short = "G"

        stats: dict[str, Any] = {}
        splits = ((athlete.get("statistics") or {}).get("splits")) or {}
        for category in splits.get("categories") or []:
            for stat in category.get("stats") or []:
                stat_name = str(stat.get("name") or "")
                if stat_name:
                    stats[stat_name] = stat.get("value")
        appearances = stat_value(stats, "appearances")
        sub_ins = stat_value(stats, "subIns")
        goals = stat_value(stats, "totalGoals")
        assists = stat_value(stats, "goalAssists")
        starts = max(0, appearances - sub_ins)
        age = athlete.get("age")
        try:
            age_int = int(age) if age is not None else 0
        except (TypeError, ValueError):
            age_int = 0
        jersey = str(athlete.get("jersey") or "")
        players.append(
            {
                "id": athlete_id,
                "name": display_name,
                "short": str(athlete.get("shortName") or display_name),
                "jersey": jersey,
                "age": age_int,
                "position_name": pos_name or "Forward",
                "position": pos_short,
                "appearances": appearances,
                "goals": goals,
                "assists": assists,
                "starts": starts,
            }
        )
    return players


def slot_for(index: int, pos_short: str) -> str:
    if pos_short == "G":
        return "GK"
    if pos_short == "D":
        return ["DEF_C", "DEF_L", "DEF_C", "DEF_R"][index % 4]
    if pos_short == "M":
        return ["MID_C", "MID_L", "MID_R"][index % 3]
    return ["FWD_C", "FWD_L", "FWD_R"][index % 3]


def build_squad_team(team: dict[str, Any], roster: list[dict[str, Any]]) -> dict[str, Any]:
    counts = {"G": 0, "D": 0, "M": 0, "F": 0}
    starters: list[dict[str, Any]] = []
    for player in roster:
        pos_short = player["position"]
        idx = counts.get(pos_short, 0)
        counts[pos_short] = idx + 1
        code = slot_for(idx, pos_short)
        slot, slot_name, x, y = SLOT_INFO[code]
        starters.append(
            {
                "id": player["id"],
                "name": player["name"],
                "jersey": player["jersey"],
                "age": player["age"],
                "position": pos_short,
                "position_name": player["position_name"],
                "foot": "",
                "photo_id": "",
                "photo_edition": 26,
                "appearances": player["appearances"],
                "goals": player["goals"],
                "assists": player["assists"],
                "starts": player["starts"],
                "slot": slot,
                "slot_name": slot_name,
                "slot_code": code,
                "slot_minutes": 0,
                "slot_starts": player["starts"],
                "fallback": False,
                "x": x,
                "y": y,
            }
        )
    return {
        "id": team["id"],
        "name": team["name"],
        "league": COMP_KEY,
        "common_formation": "4-3-3",
        "common_matches": 0,
        "common_starters": starters,
        "last_match": {"meta": {}, "formation": "4-3-3", "starters": [], "subs": []},
    }


CITY_BY_CLUB = {
    "Birmingham City": "伯明翰",
    "Blackburn Rovers": "布莱克本",
    "Bolton Wanderers": "博尔顿",
    "Bristol City": "布里斯托尔",
    "Burnley": "伯恩利",
    "Cardiff City": "卡迪夫",
    "Charlton Athletic": "伦敦",
    "Derby County": "德比",
    "Lincoln City": "林肯",
    "Middlesbrough": "米德尔斯堡",
    "Millwall": "伦敦",
    "Norwich City": "诺维奇",
    "Portsmouth": "朴茨茅斯",
    "Preston North End": "普雷斯顿",
    "Queens Park Rangers": "伦敦",
    "Sheffield United": "谢菲尔德",
    "Southampton": "南安普顿",
    "Stoke City": "斯托克",
    "Swansea City": "斯旺西",
    "Watford": "沃特福德",
    "West Bromwich Albion": "西布罗姆维奇",
    "West Ham United": "伦敦",
    "Wolverhampton Wanderers": "伍尔弗汉普顿",
    "Wrexham": "雷克瑟姆",
}


def build_club_info(team: dict[str, Any], roster: list[dict[str, Any]],
                    roster_payload: dict[str, Any], venue: str) -> dict[str, Any]:
    coaches = roster_payload.get("coach") or []
    coach_entry = None
    if coaches:
        first = coaches[0]
        coach_id = str(first.get("id") or "")
        coach_name = str(first.get("displayName")
                         or (str(first.get("firstName") or "") + " " + str(first.get("lastName") or ""))).strip()
        if coach_name:
            coach_entry = {"id": coach_id, "name": coach_name, "since": ""}
    ages = [p["age"] for p in roster if p.get("age", 0) > 0]
    avg_age = round(sum(ages) / len(ages), 1) if ages else 0
    profile = {
        "name": team["raw_name"],
        "official_name": team["raw_name"],
        "short_name": team["abbr"],
        "abbreviation": team["abbr"],
        "crest": f"https://a.espncdn.com/i/teamlogos/soccer/500/{team['id']}.png",
        "country": "England",
        "city": CITY_BY_CLUB.get(team["raw_name"], ""),
        "address": "",
        "stadium": venue,
        "capacity": 0,
        "website": "",
        "colors": [team["color"]],
        "market_value": 0,
        "squad": {
            "size": len(roster),
            "averageAge": avg_age,
            "foreigners": 0,
            "nationalTeamPlayers": 0,
            "domesticPlayers": len(roster),
            "averageMarketValue": 0,
            "acquisitionValue": 0,
            "top18PlayersMarketValue": 0,
            "top18SharePercentage": 0,
        },
        "league_name": "英冠",
    }
    if coach_entry is not None:
        profile["coach"] = coach_entry
    return {"name": team["name"], "profile": profile, "honors": []}


def merge_unique(existing: list[str], value: str) -> list[str]:
    out = [x for x in existing if x != value]
    out.append(value)
    return out


def main() -> int:
    moment = datetime.now(UTC)
    log("Fetching ESPN EFL Championship (eng.2) data...")

    teams_payload = cached_json("teams", f"{API_SITE}/{ESPN_SLUG}/teams")
    standings_payload = cached_json(
        "standings", f"{API_STANDINGS}/{ESPN_SLUG}/standings?season={SEASON_START}"
    )

    raw_teams = teams_payload["sports"][0]["leagues"][0]["teams"]
    teams: list[dict[str, Any]] = [parse_team(item["team"]) for item in raw_teams]
    team_by_id = {t["id"]: t for t in teams}
    log(f"  teams: {len(teams)}")

    standings = parse_standings(standings_payload)
    table = {row["team_id"]: row for row in standings}

    month_payloads: list[dict[str, Any]] = []
    for month in MONTHS:
        payload = cached_json(
            f"scoreboard_{month}",
            f"{API_SITE}/{ESPN_SLUG}/scoreboard?dates={month}&limit=500",
        )
        month_payloads.append(payload)
    matches = parse_matches(month_payloads, table, moment)
    log(f"  matches: {len(matches)}")

    rosters: dict[str, dict[str, Any]] = {}
    roster_urls = {
        tid: f"{API_SITE}/{ESPN_SLUG}/teams/{tid}/roster" for tid in team_by_id
    }
    with ThreadPoolExecutor(max_workers=6) as pool:
        futures = {
            pool.submit(cached_json, f"roster_{tid}", url): tid
            for tid, url in roster_urls.items()
        }
        for future in as_completed(futures):
            tid = futures[future]
            rosters[tid] = future.result()
    log(f"  rosters: {len(rosters)} teams")

    parsed_rosters = {
        tid: parse_roster(rosters[tid], team_by_id[tid]) for tid in team_by_id
    }
    total_players = sum(len(v) for v in parsed_rosters.values())
    log(f"  players: {total_players}")

    # Enrich: FC26 ratings -> photos/foot + market value estimate; ESPN transactions; timelines.
    fc_rows = load_fc26_players()
    fc_matches = match_fc26(fc_rows, parsed_rosters, team_by_id)
    log(f"  FC26 matches: {len(fc_matches)}/{total_players}")
    market_old = read_json(DATA / "market_values.json")
    squads_old = read_json(DATA / "squads.json")
    values = estimate_market_values(market_old, squads_old, fc_rows, parsed_rosters, fc_matches)
    portraits = fetch_portraits(fc_matches)
    transfer_by_team = build_transfers_from_fc26(fc_matches, parsed_rosters, values, team_by_id)
    merge_timelines(matches)

    # Venue lookup from home matches when ESPN team payload has no venue.
    venue_by_team: dict[str, str] = {}
    for m in matches:
        home_id = m["home"]["id"]
        if m.get("venue") and home_id not in venue_by_team:
            venue_by_team[home_id] = str(m["venue"])

    # --- standings.json ---
    standings_path = DATA / "standings.json"
    standings_all = read_json(standings_path)
    standings_all[COMP_KEY] = standings
    write_json(standings_path, standings_all)

    # --- matches monthly files ---
    matches_dir = DATA / "matches"
    by_month: dict[str, list[dict[str, Any]]] = {}
    for f in sorted(matches_dir.glob("*.json")):
        month = f.stem
        rows = read_json(f)
        rows = [r for r in rows if r.get("competition") != COMP_KEY]
        by_month[month] = rows
    for m in matches:
        by_month.setdefault(m["month_cst"], []).append(m)
    for month, rows in sorted(by_month.items()):
        rows.sort(key=lambda item: item.get("start_utc") or "")
        write_json(matches_dir / f"{month}.json", rows)

    # --- meta.json ---
    meta_path = DATA / "meta.json"
    meta = read_json(meta_path)
    if COMP_KEY not in meta.get("competitions", {}):
        meta.setdefault("competitions", {})[COMP_KEY] = {
            "key": COMP_KEY,
            "name": "英冠",
            "full_name": "英格兰足球冠军联赛",
            "rank_label": "英冠积分榜",
            "accent": "#0B6E4F",
            "logo_path": "assets/league-logos/eng2.png",
            "logo_dark_path": "assets/league-logos/eng2-dark.png",
            "logo_url": "https://a.espncdn.com/i/leaguelogos/soccer/500/24.png",
            "logo_dark_url": "https://a.espncdn.com/i/leaguelogos/soccer/500-dark/24.png",
        }
    league_order = [x for x in (meta.get("league_order") or []) if x != COMP_KEY]
    if "ucl" in league_order:
        league_order.insert(league_order.index("ucl"), COMP_KEY)
    else:
        league_order.append(COMP_KEY)
    meta["league_order"] = league_order
    meta["domestic_order"] = merge_unique(meta.get("domestic_order") or [], COMP_KEY)
    meta.setdefault("scope", {})[COMP_KEY] = "英格兰足球冠军联赛本赛季全部已完赛与未开赛场次"
    meta.setdefault("scope", {})["master"] = (
        "主数据包含本赛季五大联赛、英冠与欧冠的已完赛与未开赛场次（不含进行中场次），供看板按任意主队实时组合。"
    )

    all_months = sorted(by_month)
    all_rows = [row for month in all_months for row in by_month[month]]
    finished = sum(1 for r in all_rows if r.get("is_past"))
    upcoming = len(all_rows) - finished
    confirmed = sum(1 for r in all_rows if r.get("time_confirmed"))
    tbd = len(all_rows) - confirmed
    eng_rows = [m for m in matches]
    eng_finished = sum(1 for r in eng_rows if r.get("is_past"))
    meta["months"] = all_months
    meta["month_counts"] = {month: len(by_month[month]) for month in all_months}
    meta["total_matches"] = len(all_rows)
    meta.setdefault("by_competition", {})[COMP_KEY] = {
        "count": len(eng_rows),
        "finished": eng_finished,
        "upcoming": len(eng_rows) - eng_finished,
        "confirmed": sum(1 for r in eng_rows if r.get("time_confirmed")),
        "tbd": sum(1 for r in eng_rows if not r.get("time_confirmed")),
    }
    counts = meta.setdefault("counts", {})
    counts["total"] = len(all_rows)
    counts["finished"] = finished
    counts["upcoming"] = upcoming
    counts["confirmed_time"] = confirmed
    counts["time_tbd"] = tbd
    meta["generated_at_utc"] = moment.strftime("%Y-%m-%dT%H:%M:%SZ")
    meta["generated_at_cst"] = moment.astimezone(BEIJING).strftime("%Y-%m-%dT%H:%M:%S+08:00")
    meta["generated_local"] = moment.astimezone(BEIJING).strftime("%Y-%m-%d %H:%M")
    write_json(meta_path, meta)

    # --- squads.json ---
    squads_path = DATA / "squads.json"
    squads = read_json(squads_path)
    squads_teams = squads.setdefault("teams", {})
    for tid, team in team_by_id.items():
        squads_teams[tid] = build_squad_team(team, parsed_rosters[tid])
    apply_portraits_and_squad_updates(portraits, fc_matches, squads_teams)
    if isinstance(squads.get("summary"), dict):
        squads["summary"]["teams"] = len(squads_teams)
    write_json(squads_path, squads)

    # --- club_info.json ---
    club_path = DATA / "club_info.json"
    club_info = read_json(club_path)
    club_teams = club_info.setdefault("teams", {})
    for tid, team in team_by_id.items():
        entry = build_club_info(
            team, parsed_rosters[tid], rosters[tid],
            venue_by_team.get(tid) or "",
        )
        squad_value = sum(values.get(p["id"], 0) for p in parsed_rosters[tid])
        entry["profile"]["market_value"] = squad_value
        entry["profile"]["squad"]["averageMarketValue"] = (
            round(squad_value / len(parsed_rosters[tid])) if parsed_rosters[tid] else 0
        )
        club_teams[tid] = entry
    club_info["generated_at_local"] = moment.astimezone(BEIJING).strftime("%Y-%m-%d %H:%M")
    write_json(club_path, club_info)

    # --- transfers.json ---
    transfers_path = DATA / "transfers.json"
    transfers = read_json(transfers_path)
    transfer_teams = transfers.setdefault("teams", {})
    for tid, team in team_by_id.items():
        transfer_teams[tid] = {
            "name": team["name"],
            "transfers": transfer_by_team.get(tid, []),
        }
    transfers["generated_at_local"] = moment.astimezone(BEIJING).strftime("%Y-%m-%d %H:%M")
    write_json(transfers_path, transfers)

    # --- market_values.json ---
    market_path = DATA / "market_values.json"
    market = read_json(market_path)
    market_clubs = market.setdefault("clubs", {})
    market_players = market.setdefault("players", {})
    for tid, team in team_by_id.items():
        roster = parsed_rosters[tid]
        market_clubs[tid] = {
            "id": tid,
            "name": team["raw_name"],
            "squad": len(roster),
        }
        for player in roster:
            market_players[player["id"]] = {
                "value": values.get(player["id"], 0),
                "tm_id": "",
                "tm_name": player["name"],
                "tm_club": team["raw_name"],
                "tm_position": player["position_name"],
                "image": "",
            }
    market["generated_at_local"] = moment.astimezone(BEIJING).strftime("%Y-%m-%d %H:%M")
    write_json(market_path, market)

    # --- player_names.json ---
    names_path = DATA / "player_names.json"
    names = read_json(names_path)
    name_players = names.setdefault("players", {})
    for roster in parsed_rosters.values():
        for player in roster:
            name_players[player["id"]] = {
                "name": player["name"],
                "short": player["short"],
            }
    write_json(names_path, names)

    # --- team_stats.json: add minimal entries so direct lookups do not fail ---
    stats_path = DATA / "team_stats.json"
    stats = read_json(stats_path)
    stats_teams = stats.setdefault("teams", {})
    avg_gf90 = round(sum(r["gf"] / r["gp"] for r in standings if r["gp"] > 0) / len(standings), 2)
    avg_ga90 = round(sum(r["ga"] / r["gp"] for r in standings if r["gp"] > 0) / len(standings), 2)
    avg_win_rate = round(sum(r["w"] / r["gp"] * 100 for r in standings if r["gp"] > 0) / len(standings), 1)
    avg_pts = round(sum(r["pts"] for r in standings) / len(standings), 1)
    for tid, team in team_by_id.items():
        row = table.get(tid)
        domestic = None
        if row is not None:
            gp = max(1, int(row.get("gp") or 0))
            domestic = {
                "comp": COMP_KEY,
                "name": "英冠",
                "table_label": "",
                "rank": row.get("rank") or 0,
                "pts": row.get("pts") or 0,
                "gp": row.get("gp") or 0,
                "w": row.get("w") or 0,
                "d": row.get("d") or 0,
                "l": row.get("l") or 0,
                "gf": row.get("gf") or 0,
                "ga": row.get("ga") or 0,
                "gd": row.get("gd") or 0,
                "teams": len(standings),
                "gf90": round((row.get("gf") or 0) / gp, 2),
                "ga90": round((row.get("ga") or 0) / gp, 2),
                "winRate": round((row.get("w") or 0) / gp * 100, 1),
                "avg": {
                    "gf90": avg_gf90,
                    "ga90": avg_ga90,
                    "winRate": avg_win_rate,
                    "pts": avg_pts,
                },
            }
        stats_teams[tid] = {
            "name": team["name"],
            "league": COMP_KEY,
            "standings": {"domestic": domestic, "ucl": None},
            "leaders": {"goals": [], "assists": []},
            "values_count": len(parsed_rosters[tid]),
        }
    write_json(stats_path, stats)

    # --- logos ---
    for tid, team in team_by_id.items():
        download(
            f"https://a.espncdn.com/i/teamlogos/soccer/500/{tid}.png",
            LOGOS / f"{tid}.png",
        )
        download(
            f"https://a.espncdn.com/i/teamlogos/soccer/500/{tid}.png",
            LOGOS_SMALL / f"{tid}.png",
        )
    download(
        "https://a.espncdn.com/i/leaguelogos/soccer/500/24.png",
        LEAGUE_LOGOS / f"{COMP_KEY}.png",
    )
    download(
        "https://a.espncdn.com/i/leaguelogos/soccer/500-dark/24.png",
        LEAGUE_LOGOS / f"{COMP_KEY}-dark.png",
    )
    log("Done: merged EFL Championship (eng2) into rawfile snapshot.")
    log(f"  total matches: {len(all_rows)} (eng2: {len(matches)}, finished {eng_finished})")
    log(f"  total players: {len(market_players)} (eng2: {total_players})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
