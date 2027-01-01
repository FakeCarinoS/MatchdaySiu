import { AppStore } from './Store';
import { McExplorePlayer, McRadarAxis, McRadarData, McStandingRow } from './Types';
import { money } from '../common/I18n';

function clampPct(value: number): number {
  if (Number.isNaN(value)) {
    return 0;
  }
  return Math.max(0, Math.min(100, Math.round(value)));
}

function percentile(values: number[], value: number): number {
  if (values.length <= 1) {
    return value > 0 ? 65 : 0;
  }
  let below = 0;
  let equal = 0;
  for (let i = 0; i < values.length; i++) {
    const cur = values[i];
    if (cur < value) {
      below += 1;
    } else if (cur === value) {
      equal += 1;
    }
  }
  if (equal === values.length) {
    return 0;
  }
  return clampPct(((below + equal * 0.5) / (values.length - 1)) * 100);
}

function axis(key: string, label: string, value: number, raw: string): McRadarAxis {
  const item: McRadarAxis = { key: key, label: label, value: value, raw: raw };
  return item;
}

export function playerRadar(s: AppStore, item: McExplorePlayer): McRadarData {
  const en = s.resolvedLang() === 'en';
  const all = s.explorePlayers();
  const peers: McExplorePlayer[] = [];
  for (let i = 0; i < all.length; i++) {
    if (all[i].positionGroup === item.positionGroup && all[i].hasSeason) {
      peers.push(all[i]);
    }
  }
  if (peers.length < 5) {
    peers.length = 0;
    for (let i = 0; i < all.length; i++) {
      if (all[i].hasSeason) {
        peers.push(all[i]);
      }
    }
  }
  const goals: number[] = [];
  const assists: number[] = [];
  const apps: number[] = [];
  const starts: number[] = [];
  const values: number[] = [];
  const effs: number[] = [];
  for (let i = 0; i < peers.length; i++) {
    const p = peers[i];
    goals.push(p.goals);
    assists.push(p.assists);
    apps.push(p.appearances);
    starts.push(p.starts);
    values.push(p.value);
    effs.push((p.goals + p.assists) / Math.max(1, p.appearances));
  }
  const ownEff = (item.goals + item.assists) / Math.max(1, item.appearances);
  const axes: McRadarAxis[] = [
    axis('goals', en ? 'Goals' : '进球', percentile(goals, item.goals), `${item.goals}`),
    axis('assists', en ? 'Assists' : '助攻', percentile(assists, item.assists), `${item.assists}`),
    axis('apps', en ? 'Apps' : '出场', percentile(apps, item.appearances), `${item.appearances}`),
    axis('starts', en ? 'Starts' : '首发', percentile(starts, item.starts), `${item.starts}`),
    axis('value', en ? 'Value' : '身价', percentile(values, item.value), item.value > 0 ? money(item.value) : '—'),
    axis('eff', en ? 'Efficiency' : '效率', percentile(effs, ownEff), `${ownEff.toFixed(2)}`),
  ];
  const player: McRadarData = {
    axes: axes,
    note: en
      ? 'Derived from the bundled 2026/27 snapshot · percentile vs same-position players'
      : '基于内置 2026/27 快照派生 · 相对同位置球员百分位',
    accent: s.themePalette().accent,
  };
  return player;
}

export function clubRadar(s: AppStore, teamId: string): McRadarData {
  const en = s.resolvedLang() === 'en';
  const team = s.team(teamId);
  const league = team?.league ?? s.leagueOfHome();
  const rows = s.standings(league);
  const pickRow = (row: McStandingRow): number[] => {
    const gp = Math.max(1, row.gp ?? 0);
    return [
      (row.gf ?? 0) / gp,
      -(row.ga ?? 0) / gp,
      (row.w ?? 0) / gp,
      (row.pts ?? 0) / gp,
      (row.gd ?? 0) / gp,
    ];
  };
  const attacks: number[] = [];
  const defenses: number[] = [];
  const wins: number[] = [];
  const ppgs: number[] = [];
  const diffs: number[] = [];
  for (let i = 0; i < rows.length; i++) {
    const vals = pickRow(rows[i]);
    attacks.push(vals[0]);
    defenses.push(vals[1]);
    wins.push(vals[2]);
    ppgs.push(vals[3]);
    diffs.push(vals[4]);
  }
  const ownVals: number[] = [0, 0, 0, 0, 0];
  for (let i = 0; i < rows.length; i++) {
    if ((rows[i].team_id ?? '') === teamId) {
      const v = pickRow(rows[i]);
      ownVals[0] = v[0];
      ownVals[1] = v[1];
      ownVals[2] = v[2];
      ownVals[3] = v[3];
      ownVals[4] = v[4];
      break;
    }
  }
  const squads = s.teams();
  const clubValues: number[] = [];
  let ownClubValue = 0;
  for (let i = 0; i < squads.length; i++) {
    const id = s.teamIdOf(squads[i]);
    const value = s.club(id)?.profile?.market_value ?? 0;
    clubValues.push(value);
    if (id === teamId) {
      ownClubValue = value;
    }
  }
  const axes: McRadarAxis[] = [
    axis('attack', en ? 'Attack' : '进攻', percentile(attacks, ownVals[0]), `${ownVals[0].toFixed(2)}`),
    axis('defense', en ? 'Defense' : '防守', percentile(defenses, ownVals[1]), `${(-ownVals[1]).toFixed(2)}`),
    axis('winrate', en ? 'Win rate' : '胜率', percentile(wins, ownVals[2]), `${Math.round(ownVals[2] * 100)}%`),
    axis('ppg', en ? 'Points/game' : '拿分', percentile(ppgs, ownVals[3]), `${ownVals[3].toFixed(2)}`),
    axis('gd', en ? 'Goal diff' : '净胜', percentile(diffs, ownVals[4]), `${ownVals[4] >= 0 ? '+' : ''}${ownVals[4].toFixed(2)}`),
    axis('value', en ? 'Squad value' : '阵容身价', percentile(clubValues, ownClubValue),
      ownClubValue > 0 ? money(ownClubValue) : '—'),
  ];
  const club: McRadarData = {
    axes: axes,
    note: en
      ? 'Derived from current table & squad value snapshot · percentile within league / all clubs'
      : '基于当前积分榜与阵容身价快照派生 · 联赛/全部球队内百分位',
    accent: s.themePalette().accent,
  };
  return club;
}
