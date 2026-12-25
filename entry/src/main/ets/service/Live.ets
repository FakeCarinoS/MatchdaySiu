import { http } from '@kit.NetworkKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore, store } from '../model/Store';
import { McLiveCache, McMatch, McNewsItem, McStandingRow } from '../model/Types';
import { syncMatchReminders } from './Reminder';

const DOMAIN: number = 0xA0020;

const UA: string = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';
const SITE_BASE: string = 'https://site.web.api.espn.com/apis/site/v2/sports/soccer';
const TABLE_BASE: string = 'https://site.web.api.espn.com/apis/v2/sports/soccer';
const NEWS_BASE: string = 'https://site.api.espn.com/apis/site/v2/sports/soccer';

interface McLiveLeague {
  key: string;
  slug: string;
}

const LEAGUES: McLiveLeague[] = [
  { key: 'laliga', slug: 'esp.1' },
  { key: 'epl', slug: 'eng.1' },
  { key: 'bundesliga', slug: 'ger.1' },
  { key: 'seriea', slug: 'ita.1' },
  { key: 'ligue1', slug: 'fra.1' },
  { key: 'ucl', slug: 'uefa.champions' },
];

interface EspnStatusType {
  state?: string;
  detail?: string;
}

interface EspnStatus {
  type?: EspnStatusType;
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

function monthKeys(): string[] {
  const keys: string[] = [];
  const now = new Date();
  for (let offset = -1; offset <= 1; offset++) {
    const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() + offset, 1));
    const year = date.getUTCFullYear();
    const month = `${date.getUTCMonth() + 1}`.padStart(2, '0');
    keys.push(`${year}${month}`);
  }
  return keys;
}

interface McCstParts {
  date: string;
  time: string;
  month: string;
  weekday: number;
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

let refreshToken: number = 0;
let activeRequests: http.HttpRequest[] = [];

function abortActive(): void {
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

function monthOf(offset: number): string {
  const now = new Date();
  const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() + offset, 1));
  const year = date.getUTCFullYear();
  const month = `${date.getUTCMonth() + 1}`.padStart(2, '0');
  return `${year}${month}`;
}

interface LeagueFetch {
  key: string;
  ok: boolean;
  patches: Record<string, McMatch>;
  table: McStandingRow[];
}

async function fetchLeague(s: AppStore, site: string, tableBase: string, league: McLiveLeague): Promise<LeagueFetch> {
  const result: LeagueFetch = { key: league.key, ok: false, patches: {}, table: [] };
  for (let m = -1; m <= 1; m++) {
    const url = `${site}/${league.slug}/scoreboard?dates=${monthOf(m)}&limit=400`;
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
    result.ok = true;
    for (let ei = 0; ei < events.length; ei++) {
      const patch = patchFrom(league.key, events[ei]);
      if (patch !== undefined) {
        result.patches[`${league.key}:${patch.event_id ?? ''}`] = patch;
      }
    }
  }
  const tableText = await getJson(`${tableBase}/${league.slug}/standings`);
  const rows = parseStandings(tableText);
  const base = s.snapshot.standings ?? {};
  const existing = base[league.key] ?? [];
  if (rows.length >= 10 && existing.length <= rows.length) {
    result.table = rows;
  }
  return result;
}

export async function refreshLive(force: boolean = false): Promise<void> {
  const s: AppStore = store();
  if (!force && s.hasFreshLive()) {
    return;
  }
  refreshToken += 1;
  const token = refreshToken;
  abortActive();
  s.refreshing = true;
  s.liveNote = '';
  const mirror = s.mirror.trim().replace(/\/+$/, '');
  const site = mirror.length > 0 ? `${mirror}/apis/site/v2/sports/soccer` : SITE_BASE;
  const tableBase = mirror.length > 0 ? `${mirror}/apis/v2/sports/soccer` : TABLE_BASE;
  const newsBase = mirror.length > 0 ? site : NEWS_BASE;
  let okLeagues = 0;

  const homeKey = s.leagueOfHome();
  const priority: McLiveLeague[] = LEAGUES.filter((item: McLiveLeague): boolean => item.key === homeKey);
  const head: McLiveLeague = priority.length > 0 ? priority[0] : LEAGUES[0];
  const rest: McLiveLeague[] = LEAGUES.filter((item: McLiveLeague): boolean => item.key !== head.key);

  const first = await fetchLeague(s, site, tableBase, head);
  if (token !== refreshToken) {
    return;
  }
  if (first.ok) {
    okLeagues += 1;
    s.replaceLeaguePatches(first.key, first.patches);
  }
  if (first.table.length > 0) {
    s.replaceStandings(first.key, first.table);
  }

  let newsPath = 'all';
  for (let i = 0; i < LEAGUES.length; i++) {
    if (LEAGUES[i].key === homeKey) {
      newsPath = LEAGUES[i].slug;
    }
  }
  const newsText = await getJson(`${newsBase}/${newsPath}/news?team=${s.homeId}&limit=20`);
  if (token !== refreshToken) {
    return;
  }
  const news = parseNews(newsText);
  if (news.length > 0) {
    s.liveNews = news;
    s.newsItems = news;
  }

  for (let i = 0; i < rest.length; i += 3) {
    const chunk: McLiveLeague[] = rest.slice(i, i + 3);
    const results = await Promise.all(chunk.map((league: McLiveLeague): Promise<LeagueFetch> => fetchLeague(s, site, tableBase, league)));
    if (token !== refreshToken) {
      return;
    }
    for (let r = 0; r < results.length; r++) {
      const item = results[r];
      if (item.ok) {
        okLeagues += 1;
        s.replaceLeaguePatches(item.key, item.patches);
      }
      if (item.table.length > 0) {
        s.replaceStandings(item.key, item.table);
      }
    }
  }

  const now = new Date();
  const stampMs = now.getTime();
  const stamp = `${now.getFullYear()}-${`${now.getMonth() + 1}`.padStart(2, '0')}-${`${now.getDate()}`.padStart(2, '0')} ${`${now.getHours()}`.padStart(2, '0')}:${`${now.getMinutes()}`.padStart(2, '0')}`;
  s.liveAt = stamp;
  s.liveAtMs = stampMs;
  const matchCount = Object.keys(s.liveMatches).length;
  const tableCount = Object.keys(s.liveStandings).length;
  s.liveNote = s.lang === 'en' ? `${matchCount} matches · ${tableCount} tables` : `${matchCount} 场比赛 · ${tableCount} 张积分榜`;
  if (okLeagues === 0) {
    s.liveNote = s.lang === 'en' ? 'ESPN unreachable, using bundled data' : '无法连接 ESPN，继续使用内嵌数据';
  }
  s.refreshing = false;

  const ctx = s.context();
  if (ctx !== undefined && okLeagues > 0) {
    const cache: McLiveCache = {
      at: stamp,
      at_ms: stampMs,
      provider: s.provider,
      matches: s.liveMatches,
      standings: s.liveStandings,
      news: s.liveNews,
    };
    try {
      const file = await fileIo.open(ctx.filesDir + '/live.json', fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      await fileIo.write(file.fd, JSON.stringify(cache));
      fileIo.closeSync(file);
    } catch (error) {
      s.liveNote = s.lang === 'en' ? 'Cache write failed' : '缓存写入失败';
    }
  }
  if (okLeagues > 0) {
    syncMatchReminders();
  }
}
