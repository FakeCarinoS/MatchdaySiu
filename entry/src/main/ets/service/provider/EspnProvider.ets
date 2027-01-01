import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { McEvent, McLiveSummary, McMatch, McNewsItem, McStandingRow } from '../../model/Types';
import { FixtureFetchResult, MatchProvider, ProviderLeague, StandingsFetchResult } from './MatchProvider';

const DOMAIN: number = 0xA0020;

const UA: string = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';
const SITE_BASE: string = 'https://site.web.api.espn.com/apis/site/v2/sports/soccer';
const TABLE_BASE: string = 'https://site.web.api.espn.com/apis/v2/sports/soccer';
const NEWS_BASE: string = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

interface ProviderBase {
  site: string;
  table: string;
  news: string;
}

interface EspnStatusType {
  state?: string;
  detail?: string;
  shortDetail?: string;
  description?: string;
}

interface EspnStatus {
  type?: EspnStatusType;
  displayClock?: string;
}

interface EspnAthlete {
  id?: string;
  displayName?: string;
  shortName?: string;
}

interface EspnSummaryParticipant {
  athlete?: EspnAthlete;
  type?: string;
}

interface EspnKeyEventType {
  type?: string;
  text?: string;
}

interface EspnEventClock {
  displayValue?: string;
}

interface EspnKeyEvent {
  id?: string;
  type?: EspnKeyEventType;
  clock?: EspnEventClock;
  team?: EspnTeam;
  participants?: EspnSummaryParticipant[];
  text?: string;
}

interface EspnHeaderCompetition {
  status?: EspnStatus;
  competitors?: EspnCompetitor[];
}

interface EspnSummaryHeader {
  competitions?: EspnHeaderCompetition[];
}

interface EspnSummary {
  header?: EspnSummaryHeader;
  keyEvents?: EspnKeyEvent[];
}

interface EspnTeam {
  id?: string;
  displayName?: string;
  name?: string;
  abbreviation?: string;
  color?: string;
}

interface EspnCompetitor {
  homeAway?: string;
  score?: string;
  winner?: boolean;
  team?: EspnTeam;
}

interface EspnVenue {
  fullName?: string;
}

interface EspnCompetition {
  date?: string;
  timeValid?: boolean;
  status?: EspnStatus;
  venue?: EspnVenue;
  competitors?: EspnCompetitor[];
}

interface EspnEvent {
  id?: string;
  date?: string;
  competitions?: EspnCompetition[];
}

interface EspnScoreboard {
  events?: EspnEvent[];
}

interface EspnStat {
  name?: string;
  value?: number;
  displayValue?: string;
}

interface EspnNote {
  rank?: number;
}

interface EspnEntry {
  team?: EspnTeam;
  stats?: EspnStat[];
  note?: EspnNote;
}

interface EspnStandingsBlock {
  entries?: EspnEntry[];
}

interface EspnChild {
  standings?: EspnStandingsBlock;
}

interface EspnTable {
  children?: EspnChild[];
}

interface EspnLinksWeb {
  href?: string;
}

interface EspnLinks {
  web?: EspnLinksWeb;
}

interface EspnArticle {
  headline?: string;
  description?: string;
  published?: string;
  type?: string;
  byline?: string;
  links?: EspnLinks;
}

interface EspnNews {
  articles?: EspnArticle[];
}

interface McCstParts {
  date: string;
  time: string;
  month: string;
  weekday: number;
}

let activeRequests: http.HttpRequest[] = [];

async function getJson(url: string): Promise<string> {
  if (activeRequests.length >= 6) {
    return '';
  }
  const request = http.createHttp();
  activeRequests.push(request);
  try {
    const response = await request.request(url, {
      method: http.RequestMethod.GET,
      header: { 'User-Agent': UA, 'Accept': 'application/json' },
      connectTimeout: 8000,
      readTimeout: 20000,
    });
    if (response.responseCode !== 200) {
      return '';
    }
    return response.result as string;
  } catch (error) {
    return '';
  } finally {
    const at = activeRequests.indexOf(request);
    if (at >= 0) {
      activeRequests.splice(at, 1);
    }
    request.destroy();
  }
}

function monthOf(offset: number): string {
  const now = new Date();
  const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() + offset, 1));
  const year = date.getUTCFullYear();
  const month = `${date.getUTCMonth() + 1}`.padStart(2, '0');
  return `${year}${month}`;
}

function cstParts(iso: string): McCstParts {
  const ms = Date.parse(iso);
  const date = new Date(ms + 8 * 3600 * 1000);
  const year = date.getUTCFullYear();
  const month = `${date.getUTCMonth() + 1}`.padStart(2, '0');
  const day = `${date.getUTCDate()}`.padStart(2, '0');
  const hour = `${date.getUTCHours()}`.padStart(2, '0');
  const minute = `${date.getUTCMinutes()}`.padStart(2, '0');
  const weekday = ((date.getUTCDay() + 6) % 7) + 1;
  return {
    date: `${year}-${month}-${day}`,
    time: `${hour}:${minute}`,
    month: `${year}-${month}`,
    weekday: weekday,
  };
}

function scoreOf(value: string | undefined): number {
  if (value === undefined || value.length === 0) {
    return 0;
  }
  return Math.round(Number.parseFloat(value));
}

function patchFrom(comp: string, event: EspnEvent): McMatch | undefined {
  const id = event.id ?? '';
  const contests = event.competitions ?? [];
  if (id.length === 0 || contests.length === 0) {
    return undefined;
  }
  const contest = contests[0];
  const state = contest.status?.type?.state ?? '';
  if (state !== 'pre' && state !== 'in' && state !== 'post') {
    return undefined;
  }
  const start = event.date ?? contest.date ?? '';
  if (start.length === 0) {
    return undefined;
  }
  const parts = cstParts(start);
  const competitors = contest.competitors ?? [];
  let homeName: string = '';
  let awayName: string = '';
  let homeId: string = '';
  let awayId: string = '';
  let homeLogo: string = '';
  let awayLogo: string = '';
  let homeScore: number = 0;
  let awayScore: number = 0;
  let homeWinner: boolean = false;
  let awayWinner: boolean = false;
  for (let i = 0; i < competitors.length; i++) {
    const side = competitors[i];
    const team = side.team;
    if (side.homeAway === 'home') {
      homeName = team?.displayName ?? '';
      homeId = team?.id ?? '';
      homeLogo = team?.color ?? '';
      homeScore = scoreOf(side.score);
      homeWinner = side.winner ?? false;
    } else if (side.homeAway === 'away') {
      awayName = team?.displayName ?? '';
      awayId = team?.id ?? '';
      awayLogo = team?.color ?? '';
      awayScore = scoreOf(side.score);
      awayWinner = side.winner ?? false;
    }
  }
  const isPast = state === 'post';
  const live = state === 'in';
  const hasScore = isPast || live;
  const detail = contest.status?.type?.detail ?? '';
  return {
    id: `${comp}-${id}`,
    event_id: id,
    competition: comp,
    competition_name: '',
    start_utc: start,
    date_cst: parts.date,
    time_cst: parts.time,
    month_cst: parts.month,
    weekday_cst: parts.weekday,
    time_confirmed: isPast || (contest.timeValid ?? true),
    is_past: isPast,
    match_status: isPast ? 'final' : live ? 'live' : 'scheduled',
    home_score: hasScore ? homeScore : undefined,
    away_score: hasScore ? awayScore : undefined,
    home_winner: homeWinner,
    away_winner: awayWinner,
    score_text: hasScore ? `${homeScore}:${awayScore}` : undefined,
    source_detail: detail,
    venue: contest.venue?.fullName ?? '',
    home: { id: homeId, name: homeName, name_en: homeName, abbr: '', color: homeLogo, logo_path: '' },
    away: { id: awayId, name: awayName, name_en: awayName, abbr: '', color: awayLogo, logo_path: '' },
    tags: [],
    timeline: [],
  };
}

function eventKind(typeValue: string, textValue: string): string {
  const raw = `${typeValue} ${textValue}`.toLowerCase();
  if (raw.indexOf('substitution') >= 0 || raw.indexOf('replaces') >= 0) {
    return 'sub';
  }
  if (raw.indexOf('own goal') >= 0 || raw.indexOf('own-goal') >= 0) {
    return 'own_goal';
  }
  if (raw.indexOf('goal') >= 0) {
    if (raw.indexOf('penalty') >= 0 || raw.indexOf('pen ') >= 0) {
      return 'penalty';
    }
    return 'goal';
  }
  if (raw.indexOf('second yellow') >= 0 || raw.indexOf('two yellow') >= 0) {
    return 'yellow_red';
  }
  if (raw.indexOf('yellow') >= 0) {
    return 'yellow';
  }
  if (raw.indexOf('red') >= 0) {
    return 'red';
  }
  return '';
}

function parseSummaryEvents(events: EspnKeyEvent[], homeId: string, awayId: string): McEvent[] {
  const out: McEvent[] = [];
  let homeScore = 0;
  let awayScore = 0;
  for (let i = 0; i < events.length; i++) {
    const ev = events[i];
    const rawType = ev.type?.type ?? '';
    const typeText = ev.type?.text ?? '';
    const text = ev.text ?? '';
    const kind = eventKind(rawType, `${typeText} ${text}`);
    if (kind.length === 0) {
      continue;
    }
    const teamId = ev.team?.id ?? '';
    const side = teamId === homeId && homeId.length > 0 ? 'home' : (teamId === awayId && awayId.length > 0 ? 'away' : '');
    const parts = ev.participants ?? [];
    const firstId = parts.length > 0 ? (parts[0].athlete?.id ?? '') : '';
    const secondId = parts.length > 1 ? (parts[1].athlete?.id ?? '') : '';
    const first = parts.length > 0 ? (parts[0].athlete?.displayName ?? parts[0].athlete?.shortName ?? '') : '';
    const second = parts.length > 1 ? (parts[1].athlete?.displayName ?? parts[1].athlete?.shortName ?? '') : '';
    let scoreAfter = '';
    if (kind === 'goal' || kind === 'penalty' || kind === 'own_goal') {
      if (kind === 'own_goal') {
        if (side === 'home') {
          awayScore += 1;
        } else if (side === 'away') {
          homeScore += 1;
        }
      } else {
        if (side === 'home') {
          homeScore += 1;
        } else if (side === 'away') {
          awayScore += 1;
        }
      }
      scoreAfter = `${homeScore}:${awayScore}`;
    }
    out.push({
      id: ev.id ?? `ev-${i}`,
      kind: kind,
      minute: ev.clock?.displayValue ?? '',
      side: side,
      player: first,
      player_id: firstId,
      assist: second,
      assist_id: secondId,
      score_after: scoreAfter,
      raw_type: rawType,
    });
  }
  return out;
}

function parseSummary(payload: string): McLiveSummary {
  const failed: McLiveSummary = { ok: false, events: [] };
  if (payload.length === 0) {
    return failed;
  }
  let data: EspnSummary = {};
  try {
    data = JSON.parse(payload) as EspnSummary;
  } catch (error) {
    return failed;
  }
  const comps = data.header?.competitions ?? [];
  if (comps.length === 0) {
    return failed;
  }
  const comp = comps[0];
  const status = comp.status;
  const state = status?.type?.state ?? '';
  if (state !== 'pre' && state !== 'in' && state !== 'post') {
    return failed;
  }
  const competitors = comp.competitors ?? [];
  let homeId = '';
  let awayId = '';
  let homeScore = 0;
  let awayScore = 0;
  let homeWinner = false;
  let awayWinner = false;
  for (let i = 0; i < competitors.length; i++) {
    const side = competitors[i];
    if (side.homeAway === 'home') {
      homeId = side.team?.id ?? '';
      homeScore = scoreOf(side.score);
      homeWinner = side.winner ?? false;
    } else if (side.homeAway === 'away') {
      awayId = side.team?.id ?? '';
      awayScore = scoreOf(side.score);
      awayWinner = side.winner ?? false;
    }
  }
  const detail = status?.type?.detail ?? status?.type?.shortDetail ?? '';
  const clock = status?.displayClock ?? '';
  const events = parseSummaryEvents(data.keyEvents ?? [], homeId, awayId);
  return {
    ok: true,
    state: state,
    detail: detail,
    clock: clock,
    home_score: state === 'pre' ? 0 : homeScore,
    away_score: state === 'pre' ? 0 : awayScore,
    home_winner: homeWinner,
    away_winner: awayWinner,
    events: events,
    home_id: homeId,
    away_id: awayId,
  };
}

function statValue(stats: EspnStat[], name: string): number {
  for (let i = 0; i < stats.length; i++) {
    if ((stats[i].name ?? '') === name) {
      return Math.round(stats[i].value ?? 0);
    }
  }
  return 0;
}

function parseStandings(payload: string): McStandingRow[] {
  if (payload.length === 0) {
    return [];
  }
  let table: EspnTable = {};
  try {
    table = JSON.parse(payload) as EspnTable;
  } catch (error) {
    return [];
  }
  const children = table.children ?? [];
  if (children.length === 0) {
    return [];
  }
  const entries = children[0].standings?.entries ?? [];
  const rows: McStandingRow[] = [];
  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i];
    const id = entry.team?.id ?? '';
    if (id.length === 0) {
      continue;
    }
    const stats = entry.stats ?? [];
    const noteRank = entry.note?.rank ?? 0;
    let rank = statValue(stats, 'rank');
    if (rank === 0) {
      rank = noteRank > 0 ? noteRank : i + 1;
    }
    const colorHex = (entry.team?.color ?? '').trim();
    rows.push({
      rank: rank,
      team_id: id,
      name: entry.team?.displayName ?? entry.team?.name ?? id,
      name_en: entry.team?.displayName ?? id,
      abbr: entry.team?.abbreviation ?? '',
      color: colorHex.length > 0 ? (colorHex.startsWith('#') ? colorHex : `#${colorHex}`) : '',
      logo_path: '',
      gp: statValue(stats, 'gamesPlayed'),
      w: statValue(stats, 'wins'),
      d: statValue(stats, 'ties'),
      l: statValue(stats, 'losses'),
      gf: statValue(stats, 'pointsFor'),
      ga: statValue(stats, 'pointsAgainst'),
      gd: statValue(stats, 'pointDifferential'),
      pts: statValue(stats, 'points'),
    });
  }
  rows.sort((a: McStandingRow, b: McStandingRow): number => {
    return (a.rank ?? 0) - (b.rank ?? 0);
  });
  return rows;
}

function stableId(seed: string): number {
  let hash: number = 5381;
  for (let i = 0; i < seed.length; i++) {
    hash = ((hash << 5) + hash + seed.charCodeAt(i)) | 0;
  }
  return Math.abs(hash);
}

function parseNews(payload: string): McNewsItem[] {
  if (payload.length === 0) {
    return [];
  }
  let data: EspnNews = {};
  try {
    data = JSON.parse(payload) as EspnNews;
  } catch (error) {
    return [];
  }
  const articles = data.articles ?? [];
  const items: McNewsItem[] = [];
  for (let i = 0; i < articles.length; i++) {
    const a = articles[i];
    const headline = a.headline ?? '';
    if (headline.length === 0) {
      continue;
    }
    const url = a.links?.web?.href ?? '';
    const seed = url.length > 0 ? url : headline;
    items.push({
      id: stableId(seed),
      headline: headline,
      description: a.description ?? '',
      published: a.published ?? '',
      type: a.type ?? 'Story',
      label: '',
      url: url,
      byline: a.byline ?? '',
    });
  }
  return items;
}

export class EspnProvider implements MatchProvider {
  readonly id: string = 'espn';
  private bases: ProviderBase[];

  constructor(provider: string, mirror: string) {
    const clean = mirror.trim().replace(/\/+$/, '');
    const defaultBase: ProviderBase = {
      site: SITE_BASE,
      table: TABLE_BASE,
      news: NEWS_BASE,
    };
    const mirrorBase: ProviderBase | undefined = clean.length > 0
      ? {
        site: `${clean}/apis/site/v2/sports/soccer`,
        table: `${clean}/apis/v2/sports/soccer`,
        news: `${clean}/apis/site/v2/sports/soccer`,
      }
      : undefined;
    if (provider === 'espn') {
      this.bases = [defaultBase];
    } else if ((provider === 'mirror' || provider === 'espn_mirror') && mirrorBase !== undefined) {
      this.bases = [mirrorBase, defaultBase];
    } else if (mirrorBase !== undefined) {
      this.bases = [defaultBase, mirrorBase];
    } else {
      this.bases = [defaultBase];
    }
  }

  abort(): void {
    const list = activeRequests;
    activeRequests = [];
    for (let i = 0; i < list.length; i++) {
      try {
        list[i].destroy();
      } catch (error) {
        hilog.warn(DOMAIN, 'live', 'abort request failed');
      }
    }
  }

  async fetchFixtures(league: ProviderLeague): Promise<FixtureFetchResult> {
    const result: FixtureFetchResult = { ok: false, patches: {} };
    for (let b = 0; b < this.bases.length; b++) {
      const base = this.bases[b];
      const patches: Record<string, McMatch> = {};
      let ok = false;
      for (let m = -1; m <= 1; m++) {
        const url = `${base.site}/${league.slug}/scoreboard?dates=${monthOf(m)}&limit=400`;
        const text = await getJson(url);
        if (text.length === 0) {
          continue;
        }
        let board: EspnScoreboard = {};
        try {
          board = JSON.parse(text) as EspnScoreboard;
        } catch (error) {
          board = {};
        }
        const events = board.events ?? [];
        if (events.length === 0) {
          continue;
        }
        ok = true;
        for (let ei = 0; ei < events.length; ei++) {
          const patch = patchFrom(league.key, events[ei]);
          if (patch !== undefined) {
            patches[`${league.key}:${patch.event_id ?? ''}`] = patch;
          }
        }
      }
      if (ok) {
        result.ok = true;
        result.patches = patches;
        return result;
      }
    }
    return result;
  }

  async fetchStandings(league: ProviderLeague, existingCount: number): Promise<StandingsFetchResult> {
    const result: StandingsFetchResult = { rows: [] };
    for (let b = 0; b < this.bases.length; b++) {
      const base = this.bases[b];
      const tableText = await getJson(`${base.table}/${league.slug}/standings`);
      const rows = parseStandings(tableText);
      if (rows.length >= 10 && existingCount <= rows.length) {
        result.rows = rows;
        return result;
      }
    }
    return result;
  }

  async fetchNews(homeId: string, leagueKey: string, leagueSlug: string, limit: number): Promise<McNewsItem[]> {
    const path = leagueKey.length > 0 && leagueSlug.length > 0 ? leagueSlug : 'all';
    for (let b = 0; b < this.bases.length; b++) {
      const base = this.bases[b];
      const newsText = await getJson(`${base.news}/${path}/news?team=${homeId}&limit=${limit}`);
      const news = parseNews(newsText);
      if (news.length > 0) {
        return news;
      }
    }
    return [];
  }

  async fetchSummary(league: ProviderLeague, eventId: string): Promise<McLiveSummary> {
    if (eventId.length === 0) {
      return { ok: false, events: [] };
    }
    for (let b = 0; b < this.bases.length; b++) {
      const base = this.bases[b];
      const text = await getJson(`${base.site}/${league.slug}/summary?event=${eventId}`);
      const summary = parseSummary(text);
      if (summary.ok) {
        return summary;
      }
    }
    return { ok: false, events: [] };
  }
}
