import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore, store } from '../model/Store';
import {
  McEvent,
  McLiveDetail,
  McLiveSummary,
  McMatch,
  McStandingRow,
} from '../model/Types';
import { EspnProvider } from './provider/EspnProvider';
import { FixtureFetchResult, ProviderLeague, StandingsFetchResult } from './provider/MatchProvider';

const DOMAIN: number = 0xA0022;
const LIVE_POLL_MS: number = 15000;
const RETRY_MS: number = 4000;
const IDLE_MS: number = 15000;
const FT_HOLD_MS: number = 24 * 3600 * 1000;
const MATCH_WINDOW_MS: number = 3 * 3600 * 1000;
const FT_DEFAULT_MS: number = 135 * 60 * 1000;

const SLUGS: Record<string, string> = {
  'laliga': 'esp.1',
  'epl': 'eng.1',
  'bundesliga': 'ger.1',
  'seriea': 'ita.1',
  'ligue1': 'fra.1',
  'eng2': 'eng.2',
  'ucl': 'uefa.champions',
};

let loopTimer: number = -1;
let running: boolean = false;
let syncing: boolean = false;
let finalizedKey: string = '';
let lastErrorText: string = '';
let lastTargetKey: string = '';
let lastTargetPlain: McMatch | undefined = undefined;

function schedule(ms: number): void {
  if (loopTimer !== -1) {
    clearTimeout(loopTimer);
  }
  loopTimer = setTimeout(() => {
    loopTimer = -1;
    runLoop();
  }, ms);
}

export function startLiveCenter(): void {
  running = true;
  if (loopTimer === -1 && !syncing) {
    schedule(600);
  }
}

export function stopLiveCenter(): void {
  running = false;
  if (loopTimer !== -1) {
    clearTimeout(loopTimer);
    loopTimer = -1;
  }
}

export function resetLiveCenter(): void {
  finalizedKey = '';
  lastTargetKey = '';
  lastTargetPlain = undefined;
  lastErrorText = '';
}

function stampNow(): string {
  const now = new Date();
  return `${now.getFullYear()}-${`${now.getMonth() + 1}`.padStart(2, '0')}-${`${now.getDate()}`.padStart(2, '0')} `
    + `${`${now.getHours()}`.padStart(2, '0')}:${`${now.getMinutes()}`.padStart(2, '0')}`;
}

function matchEventId(m: McMatch): string {
  return (m.event_id ?? '').length > 0 ? (m.event_id ?? '') : (m.id ?? '');
}

function buildPatch(base: McMatch, comp: string, eventId: string, state: string,
  homeScore: number, awayScore: number, events: McEvent[]): McMatch {
  const isPost = state === 'post';
  const isLive = state === 'in';
  const scoreText = isPost || isLive ? `${homeScore}:${awayScore}` : 'VS';
  const patch: McMatch = {
    id: base.id,
    event_id: eventId,
    competition: base.competition ?? comp,
    competition_name: base.competition_name ?? '',
    start_utc: base.start_utc ?? '',
    date_cst: base.date_cst ?? '',
    time_cst: base.time_cst ?? '',
    month_cst: base.month_cst ?? '',
    weekday_cst: base.weekday_cst ?? 0,
    time_confirmed: base.time_confirmed ?? true,
    is_past: isPost,
    match_status: isPost ? 'final' : (isLive ? 'live' : 'scheduled'),
    home_score: isPost || isLive ? homeScore : base.home_score,
    away_score: isPost || isLive ? awayScore : base.away_score,
    score_text: isPost || isLive ? scoreText : base.score_text,
    home_winner: base.home_winner,
    away_winner: base.away_winner,
    source_detail: base.source_detail,
    venue: base.venue,
    home: base.home,
    away: base.away,
    tags: base.tags,
    timeline: events,
  };
  return patch;
}

function findHomeMatch(all: McMatch[], eventId: string, comp: string): McMatch | undefined {
  for (let i = 0; i < all.length; i++) {
    const m = all[i];
    if ((m.competition ?? '') === comp && matchEventId(m) === eventId) {
      return m;
    }
  }
  return undefined;
}

interface LiveTarget {
  match?: McMatch;
  mode: string;
  eventId: string;
  comp: string;
  slug: string;
}

function resolveTarget(s: AppStore): LiveTarget {
  const now = Date.now();
  const all = s.matches();
  const detail = s.liveCenterDetail;
  if (detail !== undefined && detail.event_id.length > 0) {
    const existing = findHomeMatch(all, detail.event_id, detail.comp);
    const belongs = existing !== undefined &&
      ((existing.home?.id ?? '') === s.homeId || (existing.away?.id ?? '') === s.homeId);
    if (!belongs) {
      s.setLiveCenterDetail(undefined);
    } else if (existing !== undefined) {
      if (detail.state === 'post') {
        if (detail.final_ms > 0 && now - detail.final_ms < FT_HOLD_MS) {
          return { match: existing, mode: 'postHold', eventId: detail.event_id, comp: detail.comp, slug: SLUGS[detail.comp] ?? '' };
        }
        s.setLiveCenterDetail(undefined);
      } else if (detail.state === 'in') {
        const slug = SLUGS[detail.comp] ?? '';
        if (slug.length > 0) {
          return { match: existing, mode: 'live', eventId: detail.event_id, comp: detail.comp, slug: slug };
        }
      }
    } else {
      s.setLiveCenterDetail(undefined);
    }
  }

  let pending: McMatch | undefined = undefined;
  let pendingStart: number = 0;
  let recent: McMatch | undefined = undefined;
  let recentStart: number = 0;
  for (let i = 0; i < all.length; i++) {
    const m = all[i];
    const isHome = (m.home?.id ?? '') === s.homeId || (m.away?.id ?? '') === s.homeId;
    if (!isHome) {
      continue;
    }
    const eventId = matchEventId(m);
    if (eventId.length === 0) {
      continue;
    }
    const comp = m.competition ?? '';
    if ((SLUGS[comp] ?? '').length === 0) {
      continue;
    }
    const start = Date.parse(m.start_utc ?? '');
    if (Number.isNaN(start)) {
      continue;
    }
    const liveState = (m.match_status ?? '') === 'live';
    if (liveState || (!(m.is_past ?? false) && start <= now && now < start + MATCH_WINDOW_MS)) {
      if (pending === undefined || start < pendingStart) {
        pending = m;
        pendingStart = start;
      }
      continue;
    }
    const finished = (m.is_past ?? false) || now > start + FT_DEFAULT_MS;
    if (finished && now - start < 26 * 3600 * 1000) {
      if (recent === undefined || start > recentStart) {
        recent = m;
        recentStart = start;
      }
    }
  }

  if (pending !== undefined) {
    const comp = pending.competition ?? '';
    return {
      match: pending,
      mode: 'checkLive',
      eventId: matchEventId(pending),
      comp: comp,
      slug: SLUGS[comp] ?? '',
    };
  }
  if (recent !== undefined) {
    const comp = recent.competition ?? '';
    const finalAt = Date.parse(recent.start_utc ?? '');
    const approxFinal = Number.isNaN(finalAt) ? 0 : Math.min(now, finalAt + FT_DEFAULT_MS);
    if (now - approxFinal < FT_HOLD_MS) {
      return {
        match: recent,
        mode: 'checkFinal',
        eventId: matchEventId(recent),
        comp: comp,
        slug: SLUGS[comp] ?? '',
      };
    }
  }
  return { mode: 'idle', eventId: '', comp: '', slug: '' };
}

function copyDetail(base: McLiveDetail, retrying: boolean, error: string): McLiveDetail {
  return {
    event_id: base.event_id,
    comp: base.comp,
    state: base.state,
    detail: base.detail,
    clock: base.clock,
    home_score: base.home_score,
    away_score: base.away_score,
    home_winner: base.home_winner,
    away_winner: base.away_winner,
    events: base.events,
    updated_ms: base.updated_ms,
    final_ms: base.final_ms,
    retrying: retrying,
    error: error,
  };
}

function summaryDetail(target: LiveTarget, summary: McLiveSummary, prev: McLiveDetail | undefined): McLiveDetail {
  const state = summary.state ?? 'in';
  const finalMs = state === 'post'
    ? (prev !== undefined && prev.state === 'post' && prev.final_ms > 0 ? prev.final_ms : Date.now())
    : 0;
  return {
    event_id: target.eventId,
    comp: target.comp,
    state: state,
    detail: summary.detail ?? '',
    clock: summary.clock ?? '',
    home_score: summary.home_score ?? 0,
    away_score: summary.away_score ?? 0,
    home_winner: summary.home_winner ?? false,
    away_winner: summary.away_winner ?? false,
    events: summary.events ?? [],
    updated_ms: Date.now(),
    final_ms: finalMs,
    retrying: false,
    error: '',
  };
}

async function syncLeagueAfterFinal(s: AppStore, target: LiveTarget, patch: McMatch): Promise<boolean> {
  if (target.slug.length === 0) {
    return false;
  }
  const provider = new EspnProvider(s.provider, s.mirror);
  const league: ProviderLeague = { key: target.comp, slug: target.slug };
  let ok = false;
  try {
    const fixtures: FixtureFetchResult = await provider.fetchFixtures(league);
    if (fixtures.ok) {
      s.replaceLeaguePatches(target.comp, fixtures.patches);
      ok = true;
    }
    const existing: McStandingRow[] = s.standings(target.comp);
    const table: StandingsFetchResult = await provider.fetchStandings(league, existing.length);
    if (table.rows.length > 0) {
      s.replaceStandings(target.comp, table.rows);
      ok = true;
    }
  } catch (error) {
    hilog.warn(DOMAIN, 'live', 'post-match sync failed');
  }
  provider.abort();
  s.livePatchMatch(target.comp, target.eventId, patch);
  if (ok) {
    const now = new Date();
    s.liveAt = stampNow();
    s.liveAtMs = now.getTime();
  }
  return ok;
}

async function pollLive(s: AppStore, target: LiveTarget): Promise<number> {
  const match = target.match;
  if (match === undefined) {
    return IDLE_MS;
  }
  const key = `${target.comp}:${target.eventId}`;
  const provider = new EspnProvider(s.provider, s.mirror);
  const summary = await provider.fetchSummary({ key: target.comp, slug: target.slug }, target.eventId);
  provider.abort();
  if (!summary.ok) {
    const message = s.text('live_retry_hint', '网络波动，重试中（仍显示上次数据）', 'Network issue, retrying (showing last data)');
    const prev = s.liveCenterDetail;
    if (prev !== undefined && prev.event_id === target.eventId && prev.comp === target.comp &&
      (prev.state === 'in' || prev.state === 'post')) {
      s.setLiveCenterDetail(copyDetail(prev, true, message));
    } else if (target.mode === 'checkLive') {
      const fallback: McLiveDetail = {
        event_id: target.eventId,
        comp: target.comp,
        state: 'in',
        detail: '',
        clock: '',
        home_score: match.home_score ?? 0,
        away_score: match.away_score ?? 0,
        home_winner: false,
        away_winner: false,
        events: [],
        updated_ms: 0,
        final_ms: 0,
        retrying: true,
        error: s.text('live_connecting', '实时数据接入中', 'Connecting to live data'),
      };
      s.setLiveCenterDetail(fallback);
    }
    return RETRY_MS;
  }
  if (summary.state === 'pre') {
    if (target.mode === 'checkFinal') {
      return IDLE_MS;
    }
    s.setLiveCenterDetail(undefined);
    return IDLE_MS;
  }
  const prev = s.liveCenterDetail;
  const detail = summaryDetail(target, summary, prev);
  const patch = buildPatch(match, target.comp, target.eventId, summary.state ?? 'in',
    summary.home_score ?? 0, summary.away_score ?? 0, summary.events ?? []);
  if (summary.state === 'post') {
    s.livePatchMatch(target.comp, target.eventId, patch);
    s.setLiveCenterDetail(detail);
    if (finalizedKey !== key) {
      finalizedKey = key;
      await syncLeagueAfterFinal(s, target, patch);
    }
    return 30000;
  }
  s.livePatchMatch(target.comp, target.eventId, patch);
  s.setLiveCenterDetail(detail);
  lastErrorText = '';
  return LIVE_POLL_MS;
}

async function syncOnce(s: AppStore): Promise<number> {
  const target = resolveTarget(s);
  if (target.mode === 'idle') {
    return IDLE_MS;
  }
  const targetKey = `${target.mode}|${target.comp}|${target.eventId}`;
  if (targetKey !== lastTargetKey) {
    lastTargetKey = targetKey;
    lastTargetPlain = target.match;
  }
  if (target.mode === 'postHold') {
    return IDLE_MS;
  }
  if (target.mode === 'checkFinal') {
    if (lastErrorText.length > 0 && s.liveCenterDetail === undefined) {
      return RETRY_MS;
    }
  }
  const delay = await pollLive(s, target);
  if (analyzeFail(s, target, delay)) {
    lastErrorText = 'retry';
  } else {
    lastErrorText = '';
  }
  return delay;
}

function analyzeFail(s: AppStore, target: LiveTarget, delay: number): boolean {
  const d = s.liveCenterDetail;
  return delay === RETRY_MS && (d === undefined || d.retrying);
}

function runLoop(): void {
  if (!running) {
    return;
  }
  const s: AppStore = store();
  if (!s.ready || !s.netRefresh) {
    schedule(IDLE_MS);
    return;
  }
  if (syncing) {
    schedule(1000);
    return;
  }
  syncing = true;
  syncOnce(s).then((delay: number) => {
    syncing = false;
    if (running) {
      schedule(delay);
    }
  }).catch((error: Error) => {
    syncing = false;
    hilog.warn(DOMAIN, 'live', 'live center loop failed: %{public}s', error.message);
    if (running) {
      schedule(RETRY_MS);
    }
  });
}
