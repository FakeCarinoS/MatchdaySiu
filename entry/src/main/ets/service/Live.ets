import { fileIo } from '@kit.CoreFileKit';
import { AppStore, store } from '../model/Store';
import { McLiveCache, McMatch, McStandingRow } from '../model/Types';
import { syncMatchReminders } from './Reminder';
import { pushNotice } from './Notify';
import { syncLiveView } from './LiveView';
import { EspnProvider } from './provider/EspnProvider';
import { MatchProvider, ProviderLeague } from './provider/MatchProvider';

const LEAGUES: ProviderLeague[] = [
  { key: 'laliga', slug: 'esp.1' },
  { key: 'epl', slug: 'eng.1' },
  { key: 'bundesliga', slug: 'ger.1' },
  { key: 'seriea', slug: 'ita.1' },
  { key: 'ligue1', slug: 'fra.1' },
  { key: 'eng2', slug: 'eng.2' },
  { key: 'ucl', slug: 'uefa.champions' },
];

interface LeagueFetch {
  key: string;
  ok: boolean;
  patches: Record<string, McMatch>;
  table: McStandingRow[];
}

let refreshToken: number = 0;

async function fetchLeague(provider: MatchProvider, s: AppStore, league: ProviderLeague): Promise<LeagueFetch> {
  const fixtures = await provider.fetchFixtures(league);
  const base = s.snapshot.standings ?? {};
  const existing = base[league.key] ?? [];
  const standings = await provider.fetchStandings(league, existing.length);
  return {
    key: league.key,
    ok: fixtures.ok,
    patches: fixtures.patches,
    table: standings.rows,
  };
}

function createProvider(s: AppStore): MatchProvider {
  return new EspnProvider(s.provider, s.mirror);
}

export async function testLiveSource(): Promise<string> {
  const s: AppStore = store();
  const provider = createProvider(s);
  try {
    const result = await provider.fetchStandings(LEAGUES[0], 0);
    provider.abort();
    return result.rows.length > 0 ? 'ok' : 'fail';
  } catch (error) {
    provider.abort();
    return 'fail';
  }
}

export async function refreshLive(force: boolean = false): Promise<void> {
  const s: AppStore = store();
  if (!force && s.hasFreshLive()) {
    return;
  }
  refreshToken += 1;
  const token = refreshToken;
  const provider = createProvider(s);
  provider.abort();
  s.refreshing = true;
  s.liveNote = '';
  let okLeagues = 0;
  const prevLive: Record<string, McMatch> = {};
  const oldKeys = Object.keys(s.liveMatches);
  for (let i = 0; i < oldKeys.length; i++) {
    prevLive[oldKeys[i]] = s.liveMatches[oldKeys[i]];
  }
  const prevNewsIds: string[] = [];
  for (let i = 0; i < s.newsItems.length; i++) {
    prevNewsIds.push(`${s.newsItems[i].id ?? 0}`);
  }

  const homeKey = s.leagueOfHome();
  const priority: ProviderLeague[] = LEAGUES.filter((item: ProviderLeague): boolean => item.key === homeKey);
  const head: ProviderLeague = priority.length > 0 ? priority[0] : LEAGUES[0];
  const rest: ProviderLeague[] = LEAGUES.filter((item: ProviderLeague): boolean => item.key !== head.key);

  const first = await fetchLeague(provider, s, head);
  if (token !== refreshToken) {
    provider.abort();
    return;
  }
  if (first.ok) {
    okLeagues += 1;
    s.replaceLeaguePatches(first.key, first.patches);
  }
  if (first.table.length > 0) {
    s.replaceStandings(first.key, first.table);
  }

  let newsSlug = 'all';
  for (let i = 0; i < LEAGUES.length; i++) {
    if (LEAGUES[i].key === homeKey) {
      newsSlug = LEAGUES[i].slug;
    }
  }
  const news = await provider.fetchNews(s.homeId, homeKey, newsSlug, 20);
  if (token !== refreshToken) {
    provider.abort();
    return;
  }
  const freshNews: string[] = [];
  if (news.length > 0) {
    for (let i = 0; i < news.length; i++) {
      const id = `${news[i].id ?? 0}`;
      if (prevNewsIds.length > 0 && prevNewsIds.indexOf(id) < 0) {
        freshNews.push(news[i].headline ?? '');
      }
    }
    s.liveNews = news;
    s.newsItems = news;
  }

  for (let i = 0; i < rest.length; i += 3) {
    const chunk: ProviderLeague[] = rest.slice(i, i + 3);
    const results = await Promise.all(
      chunk.map((league: ProviderLeague): Promise<LeagueFetch> => fetchLeague(provider, s, league))
    );
    if (token !== refreshToken) {
      provider.abort();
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
  if (okLeagues > 0) {
    s.liveAt = stamp;
    s.liveAtMs = stampMs;
  }
  const matchCount = Object.keys(s.liveMatches).length;
  const tableCount = Object.keys(s.liveStandings).length;
  s.liveNote = `${matchCount}${s.text('live_matches_suffix', ' 场比赛 · ', ' matches · ')}${tableCount}${s.text('live_tables_suffix', ' 张积分榜', ' tables')}`;
  if (okLeagues === 0) {
    s.liveNote = s.text('live_unreachable', '数据源不可用，继续使用内嵌数据', 'Source unreachable, using bundled data');
  }
  s.refreshing = false;

  const ctx = s.context();
  if (ctx !== undefined && okLeagues > 0) {
    if (s.notifyScore) {
      const changes: string[] = [];
      const liveKeys = Object.keys(s.liveMatches);
      for (let i = 0; i < liveKeys.length; i++) {
        const nowMatch = s.liveMatches[liveKeys[i]];
        const oldMatch = prevLive[liveKeys[i]];
        if (oldMatch === undefined) {
          continue;
        }
        const isHome = nowMatch.home?.id === s.homeId || nowMatch.away?.id === s.homeId;
        const changed = (oldMatch.score_text ?? '') !== (nowMatch.score_text ?? '') ||
          (oldMatch.match_status ?? '') !== (nowMatch.match_status ?? '');
        if (isHome && changed) {
          changes.push(`${nowMatch.home?.name ?? ''} ${nowMatch.score_text ?? ''} ${nowMatch.away?.name ?? ''}`);
        }
      }
      if (changes.length > 0) {
        const title = s.text('notice_score_title', '主队比分更新', 'Home team score update');
        await pushNotice(ctx, title, changes.slice(0, 3).join(' · '));
      }
    }
    if (s.notifyNews && freshNews.length > 0) {
      const title = s.text('notice_news_title', '主队有新动态', 'New team news');
      await pushNotice(ctx, title, freshNews.slice(0, 2).join(' · '));
    }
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
      s.liveNote = s.text('live_cache_failed', '缓存写入失败', 'Cache write failed');
    }
  }
  if (okLeagues > 0) {
    syncMatchReminders();
  }
  syncLiveView(s).catch(() => {
  });
}
