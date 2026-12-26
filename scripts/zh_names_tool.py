#!/usr/bin/env python3
"""Audit, machine-translate (MyMemory) and merge Chinese names for MatchdaySiu.

Usage:
  python scripts/zh_names_tool.py audit
  python scripts/zh_names_tool.py translate [--limit N] [--workers 4]
  python scripts/zh_names_tool.py merge
"""
import argparse
import concurrent.futures
import json
import pathlib
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
DATA = ROOT / 'entry' / 'src' / 'main' / 'resources' / 'rawfile' / 'data'
ZH_FILE = DATA / 'player_names_zh.json'
CACHE = ROOT / '.deveco' / 'zh_cache.json'
PROXY = 'http://127.0.0.1:7890'


def load(name):
    return json.loads((DATA / name).read_text(encoding='utf-8'))


def norm(text):
    s = unicodedata.normalize('NFKD', str(text)).encode('ascii', 'ignore').decode().lower()
    return ' '.join(re.sub(r"[-'.]", ' ', s).split())


def collect():
    players = {}  # norm_name -> (display_name, set(ids))
    coaches = {}  # norm_name -> (display_name, set(ids))
    clubs = set()
    squads = load('squads.json').get('teams', {})
    for team in squads.values():
        for key, value in team.items():
            if isinstance(value, list):
                for p in value:
                    if isinstance(p, dict) and p.get('id') and p.get('name'):
                        k = norm(p['name'])
                        if k:
                            players.setdefault(k, [p['name'], set()])[1].add(str(p['id']))
    stats = load('team_stats.json').get('teams', {})
    def walk_stats(obj):
        if isinstance(obj, dict):
            if obj.get('id') and obj.get('name') and ('position' in obj or 'jersey' in obj or 'goals' in obj or 'value' in obj):
                k = norm(obj['name'])
                if k:
                    players.setdefault(k, [obj['name'], set()])[1].add(str(obj['id']))
            for v in obj.values():
                walk_stats(v)
        elif isinstance(obj, list):
            for v in obj:
                walk_stats(v)
    walk_stats(stats)
    for team in load('transfers.json').get('teams', {}).values():
        for t in team.get('transfers', []) or []:
            if t.get('player'):
                k = norm(t['player'])
                if k:
                    players.setdefault(k, [t['player'], set()])[1].add(str(t.get('player_id') or ''))
            if t.get('other_club'):
                clubs.add(t['other_club'])
    market = load('market_values.json').get('players', {})
    for pid, p in market.items():
        if isinstance(p, dict) and p.get('tm_name'):
            k = norm(p['tm_name'])
            if k:
                players.setdefault(k, [p['tm_name'], set()])[1].add(str(pid))
    timeline = load('match_timeline.json').get('matches', {})
    for events in timeline.values():
        for e in events or []:
            if e.get('player'):
                k = norm(e['player'])
                if k:
                    players.setdefault(k, [e['player'], set()])[1].add(str(e.get('player_id') or ''))
            if e.get('assist'):
                k = norm(e['assist'])
                if k:
                    players.setdefault(k, [e['assist'], set()])[1].add(str(e.get('assist_id') or ''))
    club_info = load('club_info.json').get('teams', {})
    meta = load('meta.json')
    team_names = {}
    for t in meta.get('home_teams', []) or []:
        if t.get('name_en') and t.get('name'):
            team_names[norm(t['name_en'])] = t['name']
    for team in club_info.values():
        profile = team.get('profile', {})
        coach = profile.get('coach') or {}
        if coach.get('name'):
            k = norm(coach['name'])
            if k:
                coaches.setdefault(k, [coach['name'], set()])[1].add(str(coach.get('id') or ''))
        for raw in [profile.get('name'), profile.get('official_name'), profile.get('short_name')]:
            if raw:
                clubs.add(raw)
    return players, coaches, clubs, team_names


def load_cache():
    if CACHE.exists():
        return json.loads(CACHE.read_text(encoding='utf-8'))
    return {}


def save_cache(cache):
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    CACHE.write_text(json.dumps(cache, ensure_ascii=False, indent=2), encoding='utf-8')


def translate_one(name):
    url = 'https://api.mymemory.translated.net/get?' + urllib.parse.urlencode(
        {'q': name, 'langpair': 'en|zh-CN'}
    )
    req = urllib.request.Request(url, headers={'User-Agent': 'MatchdaySiu/1.0'})
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({'http': PROXY, 'https': PROXY}))
    for attempt in range(4):
        try:
            with opener.open(req, timeout=20) as resp:
                data = json.loads(resp.read().decode('utf-8'))
            out = (data.get('responseData') or {}).get('translatedText') or ''
            out = out.strip()
            valid = bool(re.search(r'[\u4e00-\u9fff]', out)) and not re.search(r'[\u0600-\u06ff\u0400-\u04ff]', out)
            if data.get('responseStatus') == 200 and out and valid and out.lower() != name.lower() and not out.startswith('MYMEMORY'):
                return out
            msg = str(data.get('responseDetails') or '')
            if 'USED UP' in msg.upper() or 'QUOTA' in msg.upper():
                raise RuntimeError('quota: ' + msg)
        except RuntimeError:
            raise
        except Exception:
            pass
        time.sleep(1.2 * (attempt + 1))
    return ''


def clean_zh(out):
    out = re.sub(r'\s*\([^)]*[A-Za-z][^)]*\)\s*$', '', out or '').strip()
    return out


def valid_zh(out):
    return bool(out) and bool(re.search(r'[\u4e00-\u9fff]', out)) and not re.search(r'[\u0600-\u06ff\u0400-\u04ff]', out)


def google_batch(names):
    q = '\n'.join(names)
    url = 'https://translate.googleapis.com/translate_a/single?' + urllib.parse.urlencode(
        {'client': 'gtx', 'sl': 'en', 'tl': 'zh-CN', 'dt': 't', 'q': q}
    )
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({'http': PROXY, 'https': PROXY}))
    for attempt in range(5):
        try:
            with opener.open(req, timeout=30) as resp:
                data = json.loads(resp.read().decode('utf-8'))
            segments = data[0] or []
            joined = ''.join((seg[0] or '') for seg in segments)
            lines = [clean_zh(x) for x in joined.split('\n')]
            if len(lines) == len(names) and all(valid_zh(x) or not re.search(r'[A-Za-z]{2,}', raw) for x, raw in zip(lines, names)):
                return lines
            if len(lines) != len(names):
                return [translate_one(n) for n in names]
            return lines
        except Exception:
            time.sleep(1.5 * (attempt + 1))
    return [translate_one(n) for n in names]


def cmd_audit():
    players, coaches, clubs, team_names = collect()
    zh = json.loads(ZH_FILE.read_text(encoding='utf-8'))
    aliases = zh.get('aliases', {})
    miss_players = [v[0] for k, v in players.items() if k not in aliases and k not in team_names]
    miss_coaches = [v[0] for k, v in coaches.items() if k not in aliases]
    miss_clubs = [c for c in sorted(clubs) if norm(c) not in aliases and norm(c) not in team_names]
    print(json.dumps({
        'players_total': len(players), 'players_missing_aliases': len(miss_players),
        'coaches_total': len(coaches), 'coaches_missing_aliases': len(miss_coaches),
        'clubs_total': len(clubs), 'clubs_missing_aliases': len(miss_clubs),
        'zh_players': len(zh.get('players', {})), 'zh_aliases': len(aliases),
    }, ensure_ascii=False, indent=2))
    out = ROOT / '.deveco' / 'missing_names.json'
    out.write_text(json.dumps({
        'players': miss_players, 'coaches': miss_coaches, 'clubs': miss_clubs,
    }, ensure_ascii=False, indent=2), encoding='utf-8')
    print('missing list ->', out)


def cmd_translate(args):
    players, coaches, clubs, team_names = collect()
    zh = json.loads(ZH_FILE.read_text(encoding='utf-8'))
    aliases = zh.get('aliases', {})
    cache = load_cache()
    for k in list(cache.keys()):
        cache[k] = clean_zh(cache[k])
    pending = []
    for src in (players, coaches):
        for k, v in src.items():
            if k not in aliases and k not in cache and k not in team_names:
                pending.append(v[0])
    for c in sorted(clubs):
        k = norm(c)
        if k not in aliases and k not in cache and k not in team_names:
            pending.append(c)
    pending = list(dict.fromkeys(pending))
    print('pending names:', len(pending), 'cached:', len(cache))
    if args.limit:
        pending = pending[:args.limit]
    batches = [pending[i:i + 40] for i in range(0, len(pending), 40)]
    done = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futs = {pool.submit(google_batch, b): b for b in batches}
        for fut in concurrent.futures.as_completed(futs):
            batch = futs[fut]
            try:
                outs = fut.result()
            except Exception as exc:
                print('ERR batch:', exc)
                continue
            for name, out in zip(batch, outs):
                if valid_zh(out):
                    cache[name] = out
                    done += 1
            save_cache(cache)
            print('progress', done, '/', len(pending), flush=True)
    save_cache(cache)
    print('done:', done, 'cache size:', len(cache))


def cmd_merge():
    players, coaches, clubs, team_names = collect()
    zh = json.loads(ZH_FILE.read_text(encoding='utf-8'))
    cache = load_cache()
    aliases = dict(zh.get('aliases', {}))
    zh_players = dict(zh.get('players', {}))
    zh_coaches = dict(zh.get('coaches', {}))
    zh_clubs = dict(zh.get('clubs', {}))
    def pick(raw):
        k = norm(raw)
        if k in aliases:
            return aliases[k]
        if norm(raw) in team_names:
            return team_names[norm(raw)]
        return cache.get(raw, '')
    for k, (display, ids) in players.items():
        value = pick(display)
        if value:
            aliases[k] = value
            for pid in ids:
                if pid:
                    zh_players[pid] = value
    for k, (display, ids) in coaches.items():
        value = pick(display)
        if value:
            aliases[k] = value
            zh_coaches[k] = value
            for cid in ids:
                if cid:
                    zh_coaches[cid] = value
    known_clubs = 0
    for raw in clubs:
        k = norm(raw)
        value = pick(raw)
        if value:
            zh_clubs[k] = value
            aliases[k] = value
            known_clubs += 1
    for k, v in team_names.items():
        zh_clubs.setdefault(k, v)
        aliases.setdefault(k, v)
    zh['version'] = max(2, int(zh.get('version', 1)))
    zh['source'] = 'ESPN / Transfermarkt names; missing entries machine-translated via MyMemory (en->zh)'
    zh['players'] = zh_players
    zh['aliases'] = aliases
    zh['coaches'] = zh_coaches
    zh['clubs'] = zh_clubs
    ZH_FILE.write_text(json.dumps(zh, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print('merged players:', len(zh_players), 'aliases:', len(aliases),
          'coaches:', len(zh_coaches), 'clubs:', len(zh_clubs), 'known club names:', known_clubs)


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest='cmd', required=True)
    sub.add_parser('audit')
    t = sub.add_parser('translate')
    t.add_argument('--limit', type=int, default=0)
    t.add_argument('--workers', type=int, default=4)
    sub.add_parser('merge')
    args = ap.parse_args()
    if args.cmd == 'audit':
        cmd_audit()
    elif args.cmd == 'translate':
        cmd_translate(args)
    elif args.cmd == 'merge':
        cmd_merge()


if __name__ == '__main__':
    main()
