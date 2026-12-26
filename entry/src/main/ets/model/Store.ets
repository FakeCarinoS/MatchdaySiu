import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { i18n } from '@kit.LocalizationKit';

import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { McPalette, glassCard, glassSoft, mixToward, palette, setWallpaperAccent, tintedPalette, wallPalette, withAlpha } from '../common/Theme';
import {
  McClubFile,
  McLiveCache,
  McCacheEntry,
  McCardEntry,
  McCardsFile,
  McClubTeam,
  McEvent,
  McMarketFile,
  McMarketPlayer,
  McMatch,
  McNewsFile,
  McNewsItem,
  McNamesFile,
  McZhNamesFile,
  McPhotosFile,
  McSnapshot,
  McSide,
  McSquadTeam,
  McSquadsFile,
  McStandingRow,
  McTeamNews,
  McTeamRef,
  McTeamStats,
  McTeamStatsFile,
  McTimelineFile,
  McTransfersFile,
  McTransferTeam,
  CustomNameOverride,
  CustomNameOverrides,
  McCustomNameView,
} from './Types';

const DOMAIN: number = 0xA0000;

export const HOME_CARDS: string[] = ['next', 'last', 'standing', 'scorers', 'squad', 'quick'];

export const MODULES: string[] = [
  'home',
  'fixtures',
  'standings',
  'squad',
  'teamdata',
  'club',
  'news',
  'settings',
];

export const DOCK_MIN: number = 2;
export const DOCK_MAX: number = 5;
export const REFRESH_MIN_MINUTES: number = 5;
export const REFRESH_MAX_MINUTES: number = 60;

@ObservedV2
export class AppStore {
  @Trace ready: boolean = false;
  @Trace failed: string = '';
  @Trace module: string = 'home';
  @Trace contentTop: number = 0;
  @Trace contentBottom: number = 0;
  @Trace homeId: string = '83';
  @Trace lang: string = 'system';
  @Trace theme: string = 'paper';
  @Trace customBg: string = '#EEF3E8';
  @Trace frosted: boolean = true;
  @Trace glass: number = 2;
  @Trace glassStrength: number = 62;
  @Trace cardOpacity: number = 100;
  @Trace effectMode: string = 'synthetic';
  @Trace imStyle: number = 1;
  @Trace homeCards: string[] = [];
  @Trace dockModules: string[] = [];
  @Trace dockStyle: string = 'float';
  @Trace dockCollapsed: boolean = false;
  @Trace notifyMatch: boolean = true;
  @Trace notifyScore: boolean = true;
  @Trace notifyNews: boolean = false;
  @Trace quietStart: number = 23;
  @Trace quietEnd: number = 7;
  @Trace autoTheme: boolean = false;
  lastScroll: number = 0;
  scrollTimer: number = -1;
  @Trace netRefresh: boolean = true;
  @Trace refreshMinutes: number = 10;
  @Trace proxy: string = '';
  @Trace provider: string = 'auto';
  @Trace mirror: string = '';
  @Trace fdToken: string = '';
  @Trace tsdbKey: string = '123';
  @Trace bgUri: string = '';
  @Trace fontScale: number = 1;
  @Trace bgVeilStrength: number = 62;
  @Trace glow: boolean = false;
  @Trace nickname: string = '';
  @Trace avatarUri: string = '';
  @Trace avatarPreset: string = '';
  @Trace quickHidden: string[] = [];
  @Trace pendingMatchId: string = '';
  @Trace settingsPage: string = '';
  @Trace overlayDepth: number = 0;
  @Trace newsReaderOpen: boolean = false;
  @Trace lookAt: number = 0;
  @Trace wallAccent: string = '#0A59F7';
  @Trace wallSoft: string = '#E8F0FE';
  @Trace wallHero: string = '#0B2B5B';
  navStack: NavPathStack = new NavPathStack();
  @Trace followIds: string[] = [];
  @Trace favMatches: string[] = [];
  @Trace favNews: string[] = [];
  @Trace liveAt: string = '';
  @Trace liveAtMs: number = 0;
  @Trace liveNote: string = '';
  @Trace refreshing: boolean = false;
  @Trace teamPicker: boolean = false;
  @Trace layout: string = 'compact';
  @Trace widthVp: number = 360;
  @Trace heightVp: number = 780;
  @Trace readNews: string[] = [];
  @Trace homeMatches: McMatch[] = [];
  @Trace liveMatches: Record<string, McMatch> = {};
  @Trace liveStandings: Record<string, McStandingRow[]> = {};
  @Trace liveNews: McNewsItem[] = [];
  @Trace newsItems: McNewsItem[] = [];
  @Trace photos: Record<string, string> = {};
  private photoLoadedShards: Set<number> = new Set<number>();
  @Trace monthsVersion: number = 0;
  @Trace customNames: CustomNameOverrides = { version: 1, byId: {}, byAlias: {} };

  snapshot: McSnapshot = {};
  squads: McSquadsFile = {};
  clubs: McClubFile = {};
  transfers: McTransfersFile = {};
  stats: McTeamStatsFile = {};
  newsFile: McNewsFile = {};
  market: McMarketFile = {};
  cardIndex: Record<string, McCardEntry> = {};
  names: McNamesFile = {};
  zhNames: McZhNamesFile = {};

  private ctx?: common.UIAbilityContext;
  private prefs?: preferences.Preferences;
  private teamIndex: Map<string, McTeamRef> = new Map<string, McTeamRef>();
  private matchCache: McMatch[] = [];
  private matchDirty: boolean = true;
  private loadedMonths: Record<string, boolean> = {};
  private monthMatches: McMatch[] = [];
  private timelineData?: Record<string, McEvent[]>;
  private timelineLoading: boolean = false;
  private slimData: boolean = false;

  async init(context: common.UIAbilityContext): Promise<void> {
    this.ctx = context;
    this.failed = '';
    hilog.info(DOMAIN, 'matchday', 'init: start');
    try {
      const bg = context.filesDir + '/background.img';
      if (fileIo.accessSync(bg)) {
        this.bgUri = bg;
      }
    } catch (error) {
      this.bgUri = '';
    }
    try {
      const meta = JSON.parse(this.readRaw(context, 'data/meta.json')) as McSnapshot;
      this.snapshot = meta;
      const tables = JSON.parse(this.readRaw(context, 'data/standings.json')) as Record<string, McStandingRow[]>;
      this.snapshot.standings = tables;
      this.slimData = true;
      this.loadInitialMonths();
    } catch (error) {
      const err = error as Error;
      if (this.loadLegacySnapshot(context) <= 0) {
        this.failed = `${err.message}`;
        hilog.error(DOMAIN, 'matchday', 'init: snapshot failed %{public}s', this.failed);
        return;
      }
    }
    try {
      this.squads = JSON.parse(this.readRaw(context, 'data/squads.json')) as McSquadsFile;
    } catch (error) {
      this.squads = {};
    }
    try {
      this.clubs = JSON.parse(this.readRaw(context, 'data/club_info.json')) as McClubFile;
    } catch (error) {
      this.clubs = {};
    }
    try {
      this.transfers = JSON.parse(this.readRaw(context, 'data/transfers.json')) as McTransfersFile;
    } catch (error) {
      this.transfers = {};
    }
    try {
      this.market = JSON.parse(this.readRaw(context, 'data/market_values.json')) as McMarketFile;
    } catch (error) {
      this.market = {};
    }
    try {
      this.names = JSON.parse(this.readRaw(context, 'data/player_names.json')) as McNamesFile;
    } catch (error) {
      this.names = {};
    }
    try {
      this.zhNames = JSON.parse(this.readRaw(context, 'data/player_names_zh.json')) as McZhNamesFile;
    } catch (error) {
      this.zhNames = {};
    }
    this.cardIndex = {};
    try {
      const cards = JSON.parse(this.readRaw(context, 'data/cards.json')) as McCardsFile;
      const teams = cards.teams ?? {};
      const teamIds = Object.keys(teams);
      for (let i = 0; i < teamIds.length; i++) {
        const table = teams[teamIds[i]] ?? {};
        const playerIds = Object.keys(table);
        for (let j = 0; j < playerIds.length; j++) {
          this.cardIndex[playerIds[j]] = table[playerIds[j]];
        }
      }
    } catch (error) {
      this.cardIndex = {};
    }
    try {
      this.stats = JSON.parse(this.readRaw(context, 'data/team_stats.json')) as McTeamStatsFile;
    } catch (error) {
      this.stats = {};
    }
    try {
      this.newsFile = JSON.parse(this.readRaw(context, 'data/hotnews.json')) as McNewsFile;
    } catch (error) {
      this.newsFile = {};
    }
    this.ready = true;
    this.rebuildIndex();
    const teams = this.snapshot.home_teams ?? [];
    if (teams.length > 0) {
      const preferred = this.snapshot.default_home_id ?? teams[0].team_id ?? '83';
      this.setHome(preferred);
    }
    this.loadLiveCache();
    this.loadNews();
    hilog.info(DOMAIN, 'matchday', 'init: data ready');
    this.prefs = await this.prefsWithTimeout(context, 3000);
    if (this.prefs === undefined) {
      hilog.warn(DOMAIN, 'matchday', 'init: preferences unavailable, using defaults');
      return;
    }
    try {
      await this.loadSettings();
      hilog.info(DOMAIN, 'matchday', 'init: settings loaded');
    } catch (error) {
      hilog.warn(DOMAIN, 'matchday', 'init: settings load failed');
    }
  }

  private prefsWithTimeout(context: common.UIAbilityContext, ms: number): Promise<preferences.Preferences | undefined> {
    return new Promise<preferences.Preferences | undefined>((resolve: (value: preferences.Preferences | undefined) => void) => {
      let settled: boolean = false;
      const timer = setTimeout(() => {
        if (!settled) {
          settled = true;
          resolve(undefined);
        }
      }, ms);
      preferences.getPreferences(context, 'matchday')
        .then((prefs: preferences.Preferences) => {
          if (!settled) {
            settled = true;
            clearTimeout(timer);
            resolve(prefs);
          }
        })
        .catch(() => {
          if (!settled) {
            settled = true;
            clearTimeout(timer);
            resolve(undefined);
          }
        });
    });
  }

  private loadLegacySnapshot(context: common.UIAbilityContext): number {
    try {
      const text = this.readRaw(context, 'data/snapshot.json');
      const legacy = JSON.parse(text) as McSnapshot;
      this.snapshot = legacy;
      this.slimData = false;
      this.monthMatches = legacy.matches ?? [];
      return this.monthMatches.length;
    } catch (error) {
      return 0;
    }
  }

  private static monthKeyOf(date: Date): string {
    return `${date.getFullYear()}-${`${date.getMonth() + 1}`.padStart(2, '0')}`;
  }

  months(): string[] {
    return this.snapshot.months ?? [];
  }

  monthCount(month: string): number {
    const counts = this.snapshot.month_counts ?? {};
    return counts[month] ?? 0;
  }

  totalMatches(): number {
    if (this.slimData) {
      return this.snapshot.total_matches ?? this.monthMatches.length;
    }
    return (this.snapshot.matches ?? []).length;
  }

  resolvedLang(): string {
    if (this.lang === 'zh' || this.lang === 'en') {
      return this.lang;
    }
    try {
      const sys = i18n.System.getSystemLanguage();
      return sys.toLowerCase().startsWith('zh') ? 'zh' : 'en';
    } catch (error) {
      return 'zh';
    }
  }

  text(resName: string, zh: string, en: string): string {
    const explicit = this.lang === 'zh' || this.lang === 'en';
    if (!explicit && this.ctx !== undefined) {
      try {
        const value = this.ctx.resourceManager.getStringByNameSync(resName);
        if (value.length > 0) {
          return value;
        }
      } catch (error) {
        // fall back to inline dictionary
      }
    }
    return this.resolvedLang() === 'en' ? en : zh;
  }

  dataStampText(): string {
    if (this.liveAtMs > 0 && this.liveAt.length > 0) {
      const prefix = this.text('stamp_live_prefix', '实时数据 · 截至', 'Live data · updated');
      return `${prefix} ${this.liveAt}`;
    }
    const snap = this.snapshot.generated_local ?? '';
    if (snap.length > 0) {
      const prefix = this.text('stamp_snapshot_prefix', '内嵌快照 ·', 'Bundled snapshot ·');
      return `${prefix} ${snap}`;
    }
    return this.text('stamp_snapshot_plain', '内嵌快照', 'Bundled snapshot');
  }

  hasMonth(month: string): boolean {
    return this.loadedMonths[month] === true;
  }

  monthsLoaded(): number {
    return Object.keys(this.loadedMonths).length;
  }

  private loadInitialMonths(): void {
    const all = this.months();
    if (all.length === 0) {
      return;
    }
    const now = new Date();
    const current = AppStore.monthKeyOf(now);
    const prev = AppStore.monthKeyOf(new Date(now.getFullYear(), now.getMonth() - 1, 1));
    const next = AppStore.monthKeyOf(new Date(now.getFullYear(), now.getMonth() + 1, 1));
    const wanted: string[] = [];
    if (all.indexOf(current) >= 0) {
      wanted.push(current);
    }
    if (all.indexOf(next) >= 0) {
      wanted.push(next);
    }
    if (all.indexOf(prev) >= 0) {
      wanted.push(prev);
    }
    if (wanted.length === 0) {
      wanted.push(all[0]);
    }
    this.ensureMonths(wanted);
  }

  ensureMonths(list: string[]): number {
    if (!this.slimData) {
      return this.monthMatches.length;
    }
    let added = 0;
    for (let i = 0; i < list.length; i++) {
      const month = list[i];
      if (this.loadedMonths[month] === true || (this.snapshot.month_counts ?? {})[month] === undefined) {
        continue;
      }
      try {
        const rows = JSON.parse(this.readRaw(this.requireCtx(), `data/matches/${month}.json`)) as McMatch[];
        for (let j = 0; j < rows.length; j++) {
          this.monthMatches.push(rows[j]);
        }
        this.loadedMonths[month] = true;
        added += rows.length;
      } catch (error) {
        hilog.warn(DOMAIN, 'matchday', 'month load failed %{public}s', month);
      }
    }
    if (added > 0) {
      this.monthMatches.sort((a: McMatch, b: McMatch): number => {
        return (a.start_utc ?? '').localeCompare(b.start_utc ?? '');
      });
      this.invalidateMatches();
      this.recomputeHome();
      this.monthsVersion += 1;
    }
    return added;
  }

  ensureAllMonths(): void {
    if (!this.slimData) {
      return;
    }
    const all = this.months();
    if (this.monthsLoaded() >= all.length) {
      return;
    }
    this.ensureMonths(all);
  }

  ensureNextMonth(): boolean {
    if (!this.slimData) {
      return false;
    }
    const all = this.months();
    const current = AppStore.monthKeyOf(new Date());
    const forward: string[] = [];
    for (let i = 0; i < all.length; i++) {
      const month = all[i];
      if (month > current && this.loadedMonths[month] !== true) {
        forward.push(month);
      }
    }
    if (forward.length > 0) {
      return this.ensureMonths([forward[0]]) > 0;
    }
    for (let i = 0; i < all.length; i++) {
      if (this.loadedMonths[all[i]] !== true) {
        return this.ensureMonths([all[i]]) > 0;
      }
    }
    return false;
  }

  private requireCtx(): common.UIAbilityContext {
    const ctx = this.ctx;
    if (ctx === undefined) {
      throw new Error('store context not ready');
    }
    return ctx;
  }

  timelineOf(m: McMatch): McEvent[] {
    if (this.timelineData !== undefined) {
      const key = `${m.competition ?? ''}:${m.event_id ?? ''}`;
      return this.timelineData[key] ?? (m.timeline ?? []);
    }
    return m.timeline ?? [];
  }

  ensureTimelines(): void {
    if (this.timelineData !== undefined || this.timelineLoading || this.ctx === undefined) {
      return;
    }
    this.timelineLoading = true;
    try {
      const file = JSON.parse(this.readRaw(this.ctx, 'data/match_timeline.json')) as McTimelineFile;
      this.timelineData = file.matches ?? {};
    } catch (error) {
      this.timelineData = {};
    }
    this.timelineLoading = false;
    this.monthsVersion += 1;
  }

  private readRaw(context: common.UIAbilityContext, name: string): string {
    const bytes: Uint8Array = context.resourceManager.getRawFileContentSync(name);
    const decoder = util.TextDecoder.create('utf-8');
    return decoder.decodeToString(bytes);
  }

  private loadLiveCache(): void {
    if (this.ctx === undefined) {
      return;
    }
    const path = this.ctx.filesDir + '/live.json';
    if (!fileIo.accessSync(path)) {
      return;
    }
    try {
      const text = fileIo.readTextSync(path);
      const cache = JSON.parse(text) as McLiveCache;
      const provider = cache.provider ?? 'espn';
      const same = provider === this.provider ||
        (provider === 'espn' && this.provider === 'espn_mirror') ||
        (provider === 'espn_mirror' && this.provider === 'espn');
      if (!same) {
        return;
      }
      this.liveAt = cache.at ?? '';
      this.liveAtMs = cache.at_ms ?? this.parseStamp(cache.at ?? '');
      this.applyLive(cache.matches ?? {}, cache.standings ?? {}, cache.news ?? []);
    } catch (error) {
      this.liveNote = '';
    }
  }

  private parseStamp(stamp: string): number {
    const norm = stamp.trim().replace(' ', 'T');
    if (norm.length === 0) {
      return 0;
    }
    const ms = Date.parse(norm);
    return Number.isNaN(ms) ? 0 : ms;
  }

  loadPhotos(): void {
    for (let b = 0; b < 16; b++) {
      this.ensurePhotoShard(b);
    }
  }

  prefetchPhotos(ids: string[]): void {
    for (let i = 0; i < ids.length; i++) {
      this.ensurePhotoShard(this.photoBucket(ids[i]));
    }
  }

  private photoBucket(id: string): number {
    const n = Number.parseInt(id, 10);
    if (!Number.isNaN(n)) {
      return Math.abs(n) % 16;
    }
    let sum = 0;
    for (let i = 0; i < id.length; i++) {
      sum += id.charCodeAt(i);
    }
    return sum % 16;
  }

  private ensurePhotoShard(bucket: number): void {
    if (this.ctx === undefined || this.photoLoadedShards.has(bucket)) {
      return;
    }
    this.photoLoadedShards.add(bucket);
    try {
      const file = JSON.parse(this.readRaw(this.ctx, `data/player_photos_${bucket}.json`)) as McPhotosFile;
      const part = file.photos ?? {};
      const keys = Object.keys(part);
      for (let i = 0; i < keys.length; i++) {
        this.photos[keys[i]] = part[keys[i]];
      }
    } catch (error) {
      this.photoLoadedShards.delete(bucket);
    }
  }

  photoUrl(id: string): string {
    if (id.length === 0) {
      return '';
    }
    const value = this.photos[id];
    return value === undefined ? '' : value;
  }

  rebuildIndex(): void {
    this.teamIndex.clear();
    const teams = this.snapshot.home_teams ?? [];
    for (let i = 0; i < teams.length; i++) {
      const team = teams[i];
      const id = (team.team_id ?? '').length > 0 ? team.team_id : team.id;
      if (id === undefined) {
        continue;
      }
      this.teamIndex.set(id, team);
    }
  }

  teams(): McTeamRef[] {
    return this.snapshot.home_teams ?? [];
  }

  teamIdOf(team: McTeamRef): string {
    return (team.team_id ?? '').length > 0 ? (team.team_id ?? '') : (team.id ?? '');
  }

  team(id: string): McTeamRef | undefined {
    return this.teamIndex.get(id);
  }

  homeTeam(): McTeamRef | undefined {
    return this.team(this.homeId);
  }

  displayName(id: string): string {
    const team = this.team(id);
    if (team === undefined) {
      return id;
    }
    return this.teamLabel(team);
  }

  private customCache: McPalette | undefined = undefined;
  private customCacheKey: string = '';

  private homeUpCache: McMatch | undefined = undefined;
  private homeUpKey: string = '';
  private homeLastCache: McMatch | undefined = undefined;
  private homeLastKey: string = '';
  private standingsCache: Record<string, McStandingRow[]> = {};
  private standingsVersion: number = 0;
  private matchVersion: number = 0;
  private colorModeApplied: number = -1;

  themePalette(): McPalette {
    if (this.theme === 'custom') {
      if (this.customCache === undefined || this.customCacheKey !== this.customBg) {
        this.customCache = tintedPalette(this.customBg);
        this.customCacheKey = this.customBg;
      }
      return this.customCache;
    }
    if (this.theme === 'wall') {
      if (this.wallPaletteCache === undefined) {
        this.wallPaletteCache = wallPalette(this.wallAccent, this.wallSoft, this.wallHero);
      }
      return this.wallPaletteCache;
    }
    return palette(this.theme);
  }

  teamLabel(team: McTeamRef): string {
    if (this.resolvedLang() === 'en' && (team.name_en ?? '').length > 0) {
      return team.name_en ?? '';
    }
    return team.name ?? '';
  }

  logoPath(teamId: string): string {
    return `logos_small/${teamId}.png`;
  }

  competitionName(key: string): string {
    const comps = this.snapshot.competitions ?? {};
    const comp = comps[key];
    if (comp === undefined) {
      return key;
    }
    return comp.name ?? key;
  }

  competitionKeys(): string[] {
    const order = this.snapshot.league_order ?? [];
    if (order.length > 0) {
      return order;
    }
    return ['laliga', 'epl', 'bundesliga', 'seriea', 'ligue1', 'ucl'];
  }

  standings(key: string): McStandingRow[] {
    const cacheKey = `${key}|${this.standingsVersion}|${this.lang}`;
    const hit = this.standingsCache[cacheKey];
    if (hit !== undefined) {
      return hit;
    }
    const rows = this.computeStandings(key);
    this.standingsCache[cacheKey] = rows;
    return rows;
  }

  private bumpStandings(): void {
    this.standingsVersion += 1;
    this.standingsCache = {};
  }

  private computeStandings(key: string): McStandingRow[] {
    const live = this.liveStandings[key];
    if (live !== undefined && live.length > 0) {
      for (let i = 0; i < live.length; i++) {
        live[i] = this.localizeRow(live[i]);
      }
      return key === 'ucl' ? this.rankLeaguePhase(live) : live;
    }
    const all = this.snapshot.standings ?? {};
    const rows = all[key] ?? [];
    return key === 'ucl' ? this.rankLeaguePhase(rows) : rows;
  }

  private rankLeaguePhase(rows: McStandingRow[]): McStandingRow[] {
    const copy = rows.slice();
    copy.sort((a: McStandingRow, b: McStandingRow): number => {
      const pts = (b.pts ?? 0) - (a.pts ?? 0);
      if (pts !== 0) {
        return pts;
      }
      const gd = (b.gd ?? 0) - (a.gd ?? 0);
      if (gd !== 0) {
        return gd;
      }
      const gf = (b.gf ?? 0) - (a.gf ?? 0);
      if (gf !== 0) {
        return gf;
      }
      const wins = (b.w ?? 0) - (a.w ?? 0);
      if (wins !== 0) {
        return wins;
      }
      const lost = (a.l ?? 0) - (b.l ?? 0);
      if (lost !== 0) {
        return lost;
      }
      return (a.name ?? '').localeCompare(b.name ?? '');
    });
    const out: McStandingRow[] = [];
    for (let i = 0; i < copy.length; i++) {
      const row: McStandingRow = copy[i];
      row.rank = i + 1;
      out.push(row);
    }
    return out;
  }

  leagueOfHome(): string {
    const team = this.homeTeam();
    return team === undefined ? 'laliga' : (team.league ?? 'laliga');
  }

  setHome(id: string): void {
    this.homeId = id;
    this.recomputeHome();
    this.loadNews();
    this.saveSettings();
  }

  recomputeHome(): void {
    const all = this.baseMatches();
    const list: McMatch[] = [];
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      const home = m.home?.id ?? '';
      const away = m.away?.id ?? '';
      if (home === this.homeId || away === this.homeId) {
        list.push(m);
      }
    }
    list.sort((a: McMatch, b: McMatch): number => {
      return (a.start_utc ?? '').localeCompare(b.start_utc ?? '');
    });
    this.homeMatches = list;
  }

  baseMatches(): McMatch[] {
    return this.slimData ? this.monthMatches : (this.snapshot.matches ?? []);
  }

  matches(): McMatch[] {
    if (!this.matchDirty) {
      return this.matchCache;
    }
    const base = this.baseMatches();
    if (Object.keys(this.liveMatches).length === 0) {
      this.matchCache = base;
      this.matchDirty = false;
      return this.matchCache;
    }
    const out: McMatch[] = [];
    for (let i = 0; i < base.length; i++) {
      const m = base[i];
      const key = `${m.competition ?? ''}:${m.event_id ?? ''}`;
      const patch = this.liveMatches[key];
      out.push(patch === undefined ? m : this.localizeMatch(patch));
    }
    this.matchCache = out;
    this.matchDirty = false;
    return out;
  }

  homeUpcoming(): McMatch | undefined {
    const key = `${this.homeId}|${this.matchVersion}|${this.liveAtMs}|${Math.floor(Date.now() / 60000)}`;
    if (key === this.homeUpKey) {
      return this.homeUpCache;
    }
    this.homeUpKey = key;
    const all = this.matches();
    const now = Date.now();
    let best: McMatch | undefined = undefined;
    let bestMs = 0;
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      const mine = (m.home?.id ?? '') === this.homeId || (m.away?.id ?? '') === this.homeId;
      if (!mine) {
        continue;
      }
      const ms = Date.parse(m.start_utc ?? '');
      if (Number.isNaN(ms)) {
        continue;
      }
      if (ms + 10800000 < now) {
        continue;
      }
      if (best === undefined || ms < bestMs) {
        best = m;
        bestMs = ms;
      }
    }
    this.homeUpCache = best;
    return best;
  }

  homeLastResult(): McMatch | undefined {
    const key = `${this.homeId}|${this.matchVersion}|${this.liveAtMs}|${Math.floor(Date.now() / 60000)}`;
    if (key === this.homeLastKey) {
      return this.homeLastCache;
    }
    this.homeLastKey = key;
    const all = this.matches();
    const now = Date.now();
    let best: McMatch | undefined = undefined;
    let bestMs = 0;
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      const mine = (m.home?.id ?? '') === this.homeId || (m.away?.id ?? '') === this.homeId;
      if (!mine) {
        continue;
      }
      const ms = Date.parse(m.start_utc ?? '');
      if (Number.isNaN(ms) || ms > now) {
        continue;
      }
      if ((m.home_score ?? -1) < 0 || (m.away_score ?? -1) < 0) {
        continue;
      }
      if (best === undefined || ms > bestMs) {
        best = m;
        bestMs = ms;
      }
    }
    this.homeLastCache = best;
    return best;
  }

  rankOf(comp: string, teamId: string): number {
    const rows = this.standings(comp);
    for (let i = 0; i < rows.length; i++) {
      if ((rows[i].team_id ?? '') === teamId) {
        return rows[i].rank ?? 0;
      }
    }
    return 0;
  }

  invalidateMatches(): void {
    this.matchDirty = true;
    this.matchVersion += 1;
    this.homeUpKey = '';
    this.homeLastKey = '';
  }

  liveStaleMs(): number {
    if (this.liveAtMs <= 0) {
      return Number.MAX_SAFE_INTEGER;
    }
    return Date.now() - this.liveAtMs;
  }

  hasFreshLive(): boolean {
    const ttl = Math.max(5, Math.round(this.refreshMinutes)) * 60000;
    return this.liveStaleMs() < ttl;
  }

  matchIsLive(m: McMatch): boolean {
    return (m.match_status ?? '') === 'live';
  }

  matchIsFinal(m: McMatch): boolean {
    if (this.matchIsLive(m)) {
      return false;
    }
    if (m.is_past ?? false) {
      return true;
    }
    const start = Date.parse(m.start_utc ?? '');
    if (Number.isNaN(start)) {
      return false;
    }
    return Date.now() > start + 130 * 60000;
  }

  replaceLeaguePatches(league: string, patches: Record<string, McMatch>): void {
    const next: Record<string, McMatch> = {};
    const prefix = `${league}:`;
    const oldKeys = Object.keys(this.liveMatches);
    for (let i = 0; i < oldKeys.length; i++) {
      if (!oldKeys[i].startsWith(prefix)) {
        next[oldKeys[i]] = this.liveMatches[oldKeys[i]];
      }
    }
    const newKeys = Object.keys(patches);
    for (let i = 0; i < newKeys.length; i++) {
      next[newKeys[i]] = patches[newKeys[i]];
    }
    this.liveMatches = next;
    this.invalidateMatches();
    this.recomputeHome();
  }

  replaceStandings(league: string, rows: McStandingRow[]): void {
    const next: Record<string, McStandingRow[]> = {};
    const oldKeys = Object.keys(this.liveStandings);
    for (let i = 0; i < oldKeys.length; i++) {
      next[oldKeys[i]] = this.liveStandings[oldKeys[i]];
    }
    if (rows.length > 0) {
      next[league] = rows;
    }
    this.liveStandings = next;
    this.bumpStandings();
  }

  private localizeSide(side: McSide | undefined): McSide | undefined {
    if (side === undefined) {
      return undefined;
    }
    const id = (side.team_id ?? '').length > 0 ? (side.team_id ?? '') : (side.id ?? '');
    const ref = this.team(id);
    if (ref === undefined) {
      return side;
    }
    side.name = ref.name ?? side.name;
    side.name_en = ref.name_en ?? side.name_en;
    side.abbr = ref.abbr ?? side.abbr;
    side.logo_path = ref.logo_path ?? side.logo_path;
    return side;
  }

  private localizeMatch(match: McMatch): McMatch {
    match.home = this.localizeSide(match.home);
    match.away = this.localizeSide(match.away);
    return match;
  }

  private localizeRow(row: McStandingRow): McStandingRow {
    const ref = this.team(row.team_id ?? '');
    if (ref === undefined) {
      return row;
    }
    row.name = ref.name ?? row.name;
    row.name_en = ref.name_en ?? row.name_en;
    row.abbr = ref.abbr ?? row.abbr;
    row.logo_path = ref.logo_path ?? row.logo_path;
    return row;
  }

  applyLive(matches: Record<string, McMatch>, standings: Record<string, McStandingRow[]>, news: McNewsItem[]): void {    const next: Record<string, McMatch> = {};
    const oldKeys = Object.keys(this.liveMatches);
    for (let i = 0; i < oldKeys.length; i++) {
      next[oldKeys[i]] = this.liveMatches[oldKeys[i]];
    }
    const newKeys = Object.keys(matches);
    for (let i = 0; i < newKeys.length; i++) {
      next[newKeys[i]] = this.localizeMatch(matches[newKeys[i]]);
    }
    this.liveMatches = next;
    const rows: Record<string, McStandingRow[]> = {};
    const oldRowKeys = Object.keys(this.liveStandings);
    for (let i = 0; i < oldRowKeys.length; i++) {
      rows[oldRowKeys[i]] = this.liveStandings[oldRowKeys[i]];
    }
    const newRowKeys = Object.keys(standings);
    for (let i = 0; i < newRowKeys.length; i++) {
      const list = standings[newRowKeys[i]];
      const fixed: McStandingRow[] = [];
      for (let j = 0; j < list.length; j++) {
        fixed.push(this.localizeRow(list[j]));
      }
      rows[newRowKeys[i]] = fixed;
    }
    this.liveStandings = rows;
    this.bumpStandings();
    if (news.length > 0) {
      this.liveNews = news;
      this.newsItems = news;
    }
    this.invalidateMatches();
    this.recomputeHome();
  }

  nextMatch(): McMatch | undefined {
    const list = this.homeMatches;
    const now = new Date().toISOString();
    for (let i = 0; i < list.length; i++) {
      if (!(list[i].is_past ?? false) && (list[i].start_utc ?? '') >= now) {
        return list[i];
      }
    }
    return undefined;
  }

  lastMatch(): McMatch | undefined {
    const list = this.homeMatches;
    for (let i = list.length - 1; i >= 0; i--) {
      if (list[i].is_past ?? false) {
        return list[i];
      }
    }
    return undefined;
  }

  squad(teamId: string): McSquadTeam | undefined {
    const teams = this.squads.teams ?? {};
    return teams[teamId];
  }

  club(teamId: string): McClubTeam | undefined {
    const teams = this.clubs.teams ?? {};
    return teams[teamId];
  }

  transferTeam(teamId: string): McTransferTeam | undefined {
    const teams = this.transfers.teams ?? {};
    return teams[teamId];
  }

  marketOf(playerId: string): McMarketPlayer | undefined {
    if (playerId.length === 0) {
      return undefined;
    }
    const players = this.market.players ?? {};
    return players[playerId];
  }

  playerValue(playerId: string): number {
    const hit = this.marketOf(playerId);
    return hit === undefined ? 0 : (hit.value ?? 0);
  }

  cardOf(playerId: string): McCardEntry | undefined {
    if (playerId.length === 0) {
      return undefined;
    }
    return this.cardIndex[playerId];
  }

  private nameKey(text: string): string {
    const lowered = text.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
    return lowered.split('-').join(' ').split('\'').join(' ').split('.').join(' ').split('’').join(' ')
      .split(/\s+/).filter((part: string) => part.length > 0).join(' ');
  }

  customNameFor(id: string, fallback: string): string {
    if (id.length > 0) {
      const byId = this.customNames.byId[id];
      if (byId !== undefined && byId.display.length > 0) {
        return byId.display;
      }
    }
    if (fallback.length > 0) {
      const byAlias = this.customNames.byAlias[this.nameKey(fallback)];
      if (byAlias !== undefined && byAlias.display.length > 0) {
        return byAlias.display;
      }
    }
    return '';
  }

  private cleanCustomDisplay(value: string): string {
    return value.replace(/[\r\n\t]/g, ' ').trim().slice(0, 24);
  }

  setCustomPlayerName(id: string, fallback: string, display: string): void {
    const clean = this.cleanCustomDisplay(display);
    if (clean.length === 0) {
      this.clearCustomPlayerName(id, fallback);
      return;
    }
    const aliasKey = fallback.length > 0 ? this.nameKey(fallback) : '';
    const entry: CustomNameOverride = {
      display: clean,
      updatedAt: Date.now(),
      source: fallback,
      aliasKey: aliasKey,
    };
    const nextById: Record<string, CustomNameOverride> = {};
    const oldByIdKeys = Object.keys(this.customNames.byId);
    for (let i = 0; i < oldByIdKeys.length; i++) {
      nextById[oldByIdKeys[i]] = this.customNames.byId[oldByIdKeys[i]];
    }
    const nextByAlias: Record<string, CustomNameOverride> = {};
    const oldAliasKeys = Object.keys(this.customNames.byAlias);
    for (let i = 0; i < oldAliasKeys.length; i++) {
      nextByAlias[oldAliasKeys[i]] = this.customNames.byAlias[oldAliasKeys[i]];
    }
    if (id.length > 0) {
      nextById[id] = entry;
    }
    if (aliasKey.length > 0) {
      nextByAlias[aliasKey] = entry;
    }
    this.customNames = { version: 1, byId: nextById, byAlias: nextByAlias };
    this.saveCustomNames();
  }

  clearCustomPlayerName(id: string, fallback: string): void {
    const nextById: Record<string, CustomNameOverride> = {};
    const oldByIdKeys = Object.keys(this.customNames.byId);
    for (let i = 0; i < oldByIdKeys.length; i++) {
      if (oldByIdKeys[i] !== id) {
        nextById[oldByIdKeys[i]] = this.customNames.byId[oldByIdKeys[i]];
      }
    }
    const aliasKey = fallback.length > 0 ? this.nameKey(fallback) : '';
    const nextByAlias: Record<string, CustomNameOverride> = {};
    const oldAliasKeys = Object.keys(this.customNames.byAlias);
    for (let i = 0; i < oldAliasKeys.length; i++) {
      if (oldAliasKeys[i] !== aliasKey) {
        nextByAlias[oldAliasKeys[i]] = this.customNames.byAlias[oldAliasKeys[i]];
      }
    }
    this.customNames = { version: 1, byId: nextById, byAlias: nextByAlias };
    this.saveCustomNames();
  }

  clearAllCustomNames(): void {
    this.customNames = { version: 1, byId: {}, byAlias: {} };
    this.saveCustomNames();
  }

  customNameList(): McCustomNameView[] {
    const out: McCustomNameView[] = [];
    const coveredAlias: string[] = [];
    const idKeys = Object.keys(this.customNames.byId);
    for (let i = 0; i < idKeys.length; i++) {
      const entry = this.customNames.byId[idKeys[i]];
      const aliasKey = entry.aliasKey ?? '';
      if (aliasKey.length > 0) {
        coveredAlias.push(aliasKey);
      }
      out.push({
        id: idKeys[i],
        aliasKey: aliasKey,
        display: entry.display,
        source: entry.source ?? '',
        updatedAt: entry.updatedAt,
      });
    }
    const aliasKeys = Object.keys(this.customNames.byAlias);
    for (let i = 0; i < aliasKeys.length; i++) {
      if (coveredAlias.indexOf(aliasKeys[i]) >= 0) {
        continue;
      }
      const entry = this.customNames.byAlias[aliasKeys[i]];
      out.push({
        id: '',
        aliasKey: aliasKeys[i],
        display: entry.display,
        source: entry.source ?? aliasKeys[i],
        updatedAt: entry.updatedAt,
      });
    }
    out.sort((a: McCustomNameView, b: McCustomNameView): number => b.updatedAt - a.updatedAt);
    return out;
  }

  private async loadCustomNames(): Promise<void> {
    if (this.prefs === undefined) {
      return;
    }
    try {
      const raw = await this.prefs.get('customNameOverrides', '');
      const text = raw as string;
      if (text.length === 0) {
        return;
      }
      const parsed = JSON.parse(text) as CustomNameOverrides;
      const byId: Record<string, CustomNameOverride> = {};
      const byAlias: Record<string, CustomNameOverride> = {};
      const srcById = parsed.byId ?? {};
      const idKeys = Object.keys(srcById);
      for (let i = 0; i < idKeys.length; i++) {
        const entry = srcById[idKeys[i]];
        const clean = this.cleanCustomDisplay(entry.display ?? '');
        if (clean.length > 0) {
          byId[idKeys[i]] = {
            display: clean,
            updatedAt: entry.updatedAt ?? 0,
            source: entry.source ?? '',
            aliasKey: entry.aliasKey ?? '',
          };
        }
      }
      const srcByAlias = parsed.byAlias ?? {};
      const aliasKeys = Object.keys(srcByAlias);
      for (let i = 0; i < aliasKeys.length; i++) {
        const entry = srcByAlias[aliasKeys[i]];
        const clean = this.cleanCustomDisplay(entry.display ?? '');
        if (clean.length > 0) {
          byAlias[aliasKeys[i]] = {
            display: clean,
            updatedAt: entry.updatedAt ?? 0,
            source: entry.source ?? '',
            aliasKey: aliasKeys[i],
          };
        }
      }
      this.customNames = { version: 1, byId: byId, byAlias: byAlias };
    } catch (error) {
      this.customNames = { version: 1, byId: {}, byAlias: {} };
    }
  }

  private saveCustomNames(): void {
    if (this.prefs === undefined) {
      return;
    }
    const raw = JSON.stringify(this.customNames);
    try {
      this.prefs.putSync('customNameOverrides', raw);
      this.prefs.flush();
    } catch (error) {
      this.prefs.put('customNameOverrides', raw).then(() => {
        if (this.prefs !== undefined) {
          this.prefs.flush();
        }
      });
    }
  }

  playerName(id: string, fallback: string): string {
    const custom = this.customNameFor(id, fallback);
    if (custom.length > 0) {
      return custom;
    }
    const canonical = this.canonicalName(fallback);
    const zh = this.zhName(id, canonical);
    if (zh.length > 0) {
      return zh;
    }
    const entry = (this.names.players ?? {})[id];
    if (entry !== undefined && (entry.name ?? '').length > 0) {
      return entry.name ?? canonical;
    }
    return canonical;
  }

  private zhName(id: string, canonical: string): string {
    if (this.resolvedLang() !== 'zh') {
      return '';
    }
    const byId = (this.zhNames.players ?? {})[id];
    if (byId !== undefined && byId.length > 0) {
      return byId;
    }
    const byName = (this.zhNames.aliases ?? {})[this.nameKey(canonical)];
    return byName === undefined ? '' : byName;
  }

  playerShort(id: string, fallback: string): string {
    const custom = this.customNameFor(id, fallback);
    if (custom.length > 0) {
      const parts = custom.split('·');
      return parts.length > 1 ? parts[parts.length - 1] : custom;
    }
    const full = this.playerName(id, fallback);
    const zh = this.zhName(id, full);
    if (zh.length > 0) {
      const parts = zh.split('·');
      return parts.length > 1 ? parts[parts.length - 1] : zh;
    }
    if (full.length <= 12) {
      return full;
    }
    const words = full.split(' ');
    if (words.length > 1 && words[words.length - 1].length > 1) {
      return words[words.length - 1];
    }
    return full;
  }

  coachName(id: string, fallback: string): string {
    if (this.resolvedLang() !== 'zh' || fallback.length === 0) {
      return fallback;
    }
    const byId = (this.zhNames.coaches ?? {})[id];
    if (byId !== undefined && byId.length > 0) {
      return byId;
    }
    const byName = (this.zhNames.coaches ?? {})[this.nameKey(fallback)];
    return byName === undefined ? fallback : byName;
  }

  clubName(raw: string): string {
    if (this.resolvedLang() !== 'zh' || raw.length === 0) {
      return raw;
    }
    const key = this.nameKey(raw);
    const hit = (this.zhNames.clubs ?? {})[key];
    if (hit !== undefined && hit.length > 0) {
      return hit;
    }
    const alias = (this.zhNames.aliases ?? {})[key];
    return alias === undefined ? raw : alias;
  }

  canonicalName(text: string): string {
    if (text.length === 0) {
      return text;
    }
    const key = this.nameKey(text);
    const customAlias = this.customNames.byAlias[key];
    if (customAlias !== undefined && customAlias.display.length > 0) {
      return customAlias.display;
    }
    const zhHit = (this.zhNames.aliases ?? {})[key];
    if (zhHit !== undefined && this.resolvedLang() === 'zh') {
      return zhHit;
    }
    const aliases = this.names.aliases ?? {};
    const hit = aliases[key];
    return hit === undefined ? text : hit;
  }

  teamStats(teamId: string): McTeamStats | undefined {
    const teams = this.stats.teams ?? {};
    return teams[teamId];
  }

  loadNews(): void {
    const teams = this.newsFile.teams ?? {};
    const block: McTeamNews | undefined = teams[this.homeId];
    this.newsItems = block === undefined ? [] : (block.items ?? []);
  }

  isRead(id: string): boolean {
    return this.readNews.indexOf(id) >= 0;
  }

  markRead(id: string): void {
    if (this.isRead(id)) {
      return;
    }
    const next = this.readNews.slice();
    next.push(id);
    this.readNews = next;
    this.saveSettings();
  }

  unreadCount(): number {
    let count = 0;
    for (let i = 0; i < this.newsItems.length; i++) {
      const id = `${this.newsItems[i].id ?? 0}`;
      if (!this.isRead(id)) {
        count += 1;
      }
    }
    return count;
  }

  async loadSettings(): Promise<void> {
    if (this.prefs === undefined) {
      return;
    }
    await this.loadCustomNames();
    const raw = await this.prefs.get('settings', '{}');
    const text = raw as string;
    if (text.length > 0) {
      try {
        const map = JSON.parse(text) as Record<string, string | number | boolean>;
        const rawLang = this.str(map['lang'], 'system');
        this.lang = rawLang === 'zh' || rawLang === 'en' ? rawLang : 'system';
        this.theme = this.str(map['theme'], 'paper');
        this.customBg = this.str(map['customBg'], '#EEF3E8');
        if (this.theme === 'wall' && this.bgUri.length > 0) {
          this.refreshWallAccent(this.bgUri);
        }
        this.frosted = this.bool(map['frosted'], true);
        const glassLevel = this.num(map['glass'], 2);
        this.glass = Number.isNaN(glassLevel) ? 2 : Math.min(3, Math.max(0, Math.round(glassLevel)));
        const strength = this.num(map['glassStrength'], 62);
        this.glassStrength = Number.isNaN(strength) ? 62 : Math.min(100, Math.max(0, Math.round(strength)));
        const cardAlpha = this.num(map['cardOpacity'], 100);
        this.cardOpacity = Number.isNaN(cardAlpha) ? 100 : Math.min(100, Math.max(50, Math.round(cardAlpha)));
        this.effectMode = this.str(map['effectMode'], 'synthetic');
        const imLevel = this.num(map['imStyle'], 1);
        this.imStyle = Number.isNaN(imLevel) ? 1 : Math.min(4, Math.max(0, Math.round(imLevel)));
        this.dockStyle = this.str(map['dockStyle'], 'float');
        const dockRaw = this.str(map['dockModules'], '');
        this.dockModules = this.sanitizeDock(dockRaw.length > 0 ? dockRaw.split('|') : []);
        const cardRaw = this.str(map['homeCards'], '');
        this.homeCards = cardRaw.length > 0 ? cardRaw.split('|') : [];
        this.bgVeilStrength = this.num(map['bgVeil'], 62);
        this.glow = this.bool(map['glow'], false);
        this.nickname = this.str(map['nickname'], '');
        this.avatarUri = this.str(map['avatar'], '');
        this.avatarPreset = this.str(map['avatarPreset'], '');
        const quickRaw = this.str(map['quickHide'], '');
        this.quickHidden = quickRaw.length > 0 ? quickRaw.split('|') : [];
        const followRaw = this.str(map['follow'], '');
        this.followIds = followRaw.length > 0 ? followRaw.split('|') : [];
        const favMatchRaw = this.str(map['favMatches'], '');
        this.favMatches = favMatchRaw.length > 0 ? favMatchRaw.split('|') : [];
        const favNewsRaw = this.str(map['favNews'], '');
        this.favNews = favNewsRaw.length > 0 ? favNewsRaw.split('|') : [];
        this.notifyMatch = this.bool(map['notifyMatch'], true);
        this.notifyScore = this.bool(map['notifyScore'], true);
        this.notifyNews = this.bool(map['notifyNews'], false);
        this.quietStart = this.num(map['quietStart'], 23);
        this.quietEnd = this.num(map['quietEnd'], 7);
        this.autoTheme = this.bool(map['autoTheme'], false);
        this.netRefresh = this.bool(map['netRefresh'], true);
        const refreshMins = this.num(map['refreshMinutes'], 10);
        this.refreshMinutes = Number.isNaN(refreshMins)
          ? 10
          : Math.min(REFRESH_MAX_MINUTES, Math.max(REFRESH_MIN_MINUTES, Math.round(refreshMins)));
        this.proxy = this.str(map['proxy'], '');
        const rawProvider = this.str(map['provider'], 'auto');
        this.provider = rawProvider === 'espn_mirror' ? 'auto' : rawProvider;
        this.mirror = this.str(map['mirror'], '');
        const readRaw = this.str(map['readNews'], '');
        this.readNews = readRaw.length > 0 ? readRaw.split('|') : [];
        const scale = this.num(map['fontScale'], 1);
        this.fontScale = Number.isNaN(scale) ? 1 : Math.min(1.2, Math.max(0.9, Math.round(scale * 10) / 10));
        this.applyColorMode();
        this.applyFontScale();
      } catch (error) {
        this.readNews = [];
      }
    }
  }

  private str(value: string | number | boolean | undefined, fallback: string): string {
    if (value === undefined) {
      return fallback;
    }
    return typeof value === 'string' ? value : `${value}`;
  }

  private num(value: string | number | boolean | undefined, fallback: number): number {
    if (value === undefined) {
      return fallback;
    }
    return typeof value === 'number' ? value : Number.parseFloat(`${value}`);
  }

  private bool(value: string | number | boolean | undefined, fallback: boolean): boolean {
    if (value === undefined) {
      return fallback;
    }
    return typeof value === 'boolean' ? value : `${value}` === 'true';
  }

  saveSettings(): void {
    if (this.prefs === undefined) {
      return;
    }
    const map: Record<string, string | number | boolean> = {
      'lang': this.lang,
      'theme': this.theme,
      'customBg': this.customBg,
      'frosted': this.frosted,
      'glass': this.glass,
      'glassStrength': this.glassStrength,
      'cardOpacity': this.cardOpacity,
      'effectMode': this.effectMode,
      'imStyle': this.imStyle,
      'dockStyle': this.dockStyle,
      'dockModules': this.dockModules.join('|'),
      'homeCards': this.homeCards.join('|'),
      'bgVeil': `${this.bgVeilStrength}`,
      'glow': this.glow ? '1' : '0',
      'nickname': this.nickname,
      'avatar': this.avatarUri,
      'avatarPreset': this.avatarPreset,
      'quickHide': this.quickHidden.join('|'),
      'follow': this.followIds.join('|'),
      'favMatches': this.favMatches.join('|'),
      'favNews': this.favNews.join('|'),
      'notifyMatch': this.notifyMatch,
      'notifyScore': this.notifyScore,
      'notifyNews': this.notifyNews,
      'quietStart': this.quietStart,
      'quietEnd': this.quietEnd,
      'autoTheme': this.autoTheme,
      'netRefresh': this.netRefresh,
      'refreshMinutes': this.refreshMinutes,
      'provider': this.provider,
      'mirror': this.mirror,
      'readNews': this.readNews.join('|'),
      'fontScale': `${this.fontScale}`,
    };
    this.applyColorMode();
    try {
      this.prefs.putSync('settings', JSON.stringify(map));
      this.prefs.flush();
    } catch (error) {
      this.prefs.put('settings', JSON.stringify(map)).then(() => {
        if (this.prefs !== undefined) {
          this.prefs.flush();
        }
      });
    }
  }

  context(): common.UIAbilityContext | undefined {
    return this.ctx;
  }

  applyColorMode(): void {
    if (this.ctx === undefined) {
      return;
    }
    const mode = this.theme === 'night' ? 1 : 0;
    if (mode === this.colorModeApplied) {
      return;
    }
    try {
      this.ctx.getApplicationContext().setColorMode(
        mode === 1 ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK : ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
      this.colorModeApplied = mode;
    } catch (error) {
      hilog.warn(0x0001, 'Store', 'setColorMode failed');
    }
  }

  applyFontScale(): void {
    if (this.ctx === undefined) {
      return;
    }
    const scale = Number.isNaN(this.fontScale) ? 1 : Math.min(1.2, Math.max(0.9, this.fontScale));
    try {
      this.ctx.getApplicationContext().setFontSizeScale(scale);
    } catch (error) {
      hilog.warn(0x0001, 'Store', 'setFontSizeScale failed');
    }
  }

  setFontScale(scale: number): void {
    const value = Number.isNaN(scale) ? 1 : Math.min(1.2, Math.max(0.9, Math.round(scale * 10) / 10));
    this.fontScale = value;
    this.applyFontScale();
    this.saveSettings();
  }

  switchProvider(next: string): void {
    if (next === this.provider) {
      return;
    }
    this.provider = next;
    this.clearCache('live');
    this.saveSettings();
  }

  resetAppearance(): void {
    this.theme = 'paper';
    this.autoTheme = false;
    this.customBg = '#EEF3E8';
    this.frosted = true;
    this.glass = 2;
    this.glassStrength = 62;
    this.cardOpacity = 100;
    this.effectMode = 'synthetic';
    this.imStyle = 1;
    this.bgVeilStrength = 62;
    this.glow = false;
    this.dockStyle = 'float';
    this.dockModules = [];
    this.dockCollapsed = false;
    this.homeCards = [];
    this.quickHidden = [];
    this.fontScale = 1;
    this.clearCache('background');
    this.applyColorMode();
    this.applyFontScale();
    this.saveSettings();
  }

  resetAllSettings(): void {
    this.resetAppearance();
    this.lang = 'system';
    this.netRefresh = true;
    this.refreshMinutes = 10;
    this.provider = 'auto';
    this.mirror = '';
    this.notifyMatch = true;
    this.notifyScore = true;
    this.notifyNews = false;
    this.quietStart = 23;
    this.quietEnd = 7;
    this.readNews = [];
    this.followIds = [];
    this.favMatches = [];
    this.favNews = [];
    this.nickname = '';
    this.avatarUri = '';
    this.avatarPreset = '';
    this.homeId = this.snapshot.default_home_id ?? '83';
    this.clearCache('live');
    this.saveSettings();
  }

  clearAllData(): void {
    this.resetAllSettings();
    this.clearAllCustomNames();
    this.clearCache('all');
    this.liveNews = [];
    this.loadNews();
    this.saveSettings();
  }

  cardOpacityFactor(): number {
    const value = Number.isNaN(this.cardOpacity) ? 100 : this.cardOpacity;
    return Math.min(100, Math.max(50, value)) / 100;
  }

  surface(): string {
    const pal: McPalette = palette(this.theme);
    const factor = this.cardOpacityFactor();
    if (!this.frosted || this.glass <= 0) {
      return factor >= 0.999 ? pal.card : withAlpha(pal.card, factor);
    }
    const alpha = (0.82 - this.strengthRatio() * 0.44) * factor;
    return withAlpha(pal.card, alpha);
  }

  surfaceSoft(): string {
    const pal: McPalette = palette(this.theme);
    const factor = this.cardOpacityFactor();
    if (!this.frosted || this.glass <= 0) {
      return factor >= 0.999 ? pal.cardSoft : withAlpha(pal.cardSoft, factor);
    }
    const alpha = (0.78 - this.strengthRatio() * 0.46) * factor;
    return withAlpha(pal.cardSoft, alpha);
  }

  surfaceStrong(): string {
    const pal: McPalette = palette(this.theme);
    const alpha = 0.62 + 0.36 * this.cardOpacityFactor();
    return withAlpha(pal.card, alpha);
  }

  edgeColor(): string {
    return withAlpha('#FFFFFF', this.frosted ? 0.3 : 0.08);
  }

  bgVeil(): number {
    if (!this.frosted || this.glass <= 0) {
      return 0;
    }
    const base = this.bgUri.length > 0 ? this.bgVeilStrength / 100 * 0.62 : this.strengthRatio() * 0.42;
    return base;
  }

  displayNickname(): string {
    if (this.nickname.length > 0) {
      return this.nickname;
    }
    const suffix = this.text('fan_suffix', '球迷', ' fan');
    return `${this.displayName(this.homeId)}${this.resolvedLang() === 'zh' ? suffix : ` ${suffix}`}`;
  }

  followList(): string[] {
    const out: string[] = [this.homeId];
    for (let i = 0; i < this.followIds.length; i++) {
      const id = this.followIds[i];
      if (id.length > 0 && out.indexOf(id) < 0) {
        out.push(id);
      }
    }
    return out;
  }

  followToggle(id: string): void {
    if (id === this.homeId) {
      return;
    }
    const list = this.followList().slice();
    const at = list.indexOf(id);
    if (at >= 0) {
      list.splice(at, 1);
    } else {
      list.push(id);
    }
    const extra: string[] = [];
    for (let i = 0; i < list.length; i++) {
      if (list[i] !== this.homeId) {
        extra.push(list[i]);
      }
    }
    this.followIds = extra;
    this.saveSettings();
  }

  favMatchIds(): string[] {
    return this.favMatches.slice();
  }

  favMatchToggle(id: string): void {
    if (id.length === 0) {
      return;
    }
    const list = this.favMatches.slice();
    const at = list.indexOf(id);
    if (at >= 0) {
      list.splice(at, 1);
    } else {
      list.push(id);
    }
    this.favMatches = list;
    this.saveSettings();
  }

  favNewsIds(): string[] {
    return this.favNews.slice();
  }

  favNewsToggle(id: string): void {
    if (id.length === 0) {
      return;
    }
    const list = this.favNews.slice();
    const at = list.indexOf(id);
    if (at >= 0) {
      list.splice(at, 1);
    } else {
      list.push(id);
    }
    this.favNews = list;
    this.saveSettings();
  }

  matchById(id: string): McMatch | undefined {
    const list = this.matches();
    for (let i = 0; i < list.length; i++) {
      if ((list[i].id ?? '') === id || (list[i].event_id ?? '') === id) {
        return list[i];
      }
    }
    return undefined;
  }

  newsById(id: string): McNewsItem | undefined {
    for (let i = 0; i < this.newsItems.length; i++) {
      if (`${this.newsItems[i].id ?? i}` === id) {
        return this.newsItems[i];
      }
    }
    return undefined;
  }

  bgBlur(): BlurStyle {
    if (!this.frosted || this.glass <= 0) {
      return BlurStyle.NONE;
    }
    const ratio = this.strengthRatio();
    if (ratio < 0.15) {
      return BlurStyle.NONE;
    }
    if (ratio < 0.4) {
      return BlurStyle.BACKGROUND_THIN;
    }
    if (ratio < 0.72) {
      return BlurStyle.BACKGROUND_REGULAR;
    }
    return BlurStyle.BACKGROUND_THICK;
  }

  strengthRatio(): number {
    return this.glassStrength / 100;
  }

  effectRadius(): number {
    if (!this.frosted || this.glass <= 0) {
      return 0;
    }
    return Math.round(2 + this.strengthRatio() * 10);
  }

  cardEffect(): BackgroundEffectOptions {
    const radius = this.effectRadius();
    const opts: BackgroundEffectOptions = {
      radius: radius,
      saturation: radius > 0 ? 1 + this.strengthRatio() * 0.5 : 1,
      brightness: radius > 0 ? 1 + this.strengthRatio() * 0.06 : 1,
    };
    return opts;
  }

  rowEffect(): BackgroundEffectOptions {
    const radius = Math.min(4, this.effectRadius());
    const opts: BackgroundEffectOptions = {
      radius: radius,
      saturation: radius > 0 ? 1 + this.strengthRatio() * 0.25 : 1,
      brightness: 1,
    };
    return opts;
  }

  cardBlur(): BlurStyle {
    if (!this.frosted || this.glass <= 0 || this.effectMode !== 'native') {
      return BlurStyle.NONE;
    }
    if (this.glassStrength > 75) {
      return BlurStyle.COMPONENT_ULTRA_THICK;
    }
    if (this.glassStrength > 35) {
      return BlurStyle.COMPONENT_THICK;
    }
    return BlurStyle.COMPONENT_THIN;
  }

  homeCardList(): string[] {
    const picked: string[] = [];
    for (let i = 0; i < this.homeCards.length; i++) {
      const key = this.homeCards[i];
      if (HOME_CARDS.indexOf(key) >= 0 && picked.indexOf(key) < 0) {
        picked.push(key);
      }
    }
    if (picked.length === 0) {
      return HOME_CARDS.slice();
    }
    return picked;
  }

  homeCardHas(key: string): boolean {
    return this.homeCardList().indexOf(key) >= 0;
  }

  homeCardToggle(key: string, on: boolean): void {
    const list = this.homeCardList().slice();
    const at = list.indexOf(key);
    if (on && at < 0) {
      list.push(key);
    } else if (!on && at >= 0) {
      if (list.length <= 1) {
        return;
      }
      list.splice(at, 1);
    } else {
      return;
    }
    this.homeCards = list;
    this.saveSettings();
  }

  homeCardMove(from: number, to: number): void {
    const list = this.homeCardList().slice();
    if (from < 0 || from >= list.length || to < 0 || to >= list.length || from === to) {
      return;
    }
    const moved = list.splice(from, 1)[0];
    list.splice(to, 0, moved);
    this.homeCards = list;
    this.saveSettings();
  }

  homeCardReset(): void {
    this.homeCards = HOME_CARDS.slice();
    this.saveSettings();
  }

  quickKeys(): string[] {
    return ['fixtures', 'standings', 'squad', 'teamdata', 'club', 'news', 'settings'];
  }

  quickVisible(): string[] {
    const out: string[] = [];
    const keys = this.quickKeys();
    for (let i = 0; i < keys.length; i++) {
      if (this.quickHidden.indexOf(keys[i]) < 0) {
        out.push(keys[i]);
      }
    }
    return out;
  }

  quickHiddenKeys(): string[] {
    const out: string[] = [];
    const keys = this.quickKeys();
    for (let i = 0; i < keys.length; i++) {
      if (this.quickHidden.indexOf(keys[i]) >= 0) {
        out.push(keys[i]);
      }
    }
    return out;
  }

  quickToggle(key: string): void {
    const list = this.quickHidden.slice();
    const at = list.indexOf(key);
    if (at >= 0) {
      list.splice(at, 1);
    } else {
      list.push(key);
    }
    this.quickHidden = list;
    this.saveSettings();
  }

  private sanitizeDock(raw: string[]): string[] {
    const out: string[] = [];
    for (let i = 0; i < raw.length; i++) {
      const key = raw[i];
      if (key === 'home' || key === 'settings' || MODULES.indexOf(key) < 0 || out.indexOf(key) >= 0) {
        continue;
      }
      out.push(key);
      if (out.length >= DOCK_MAX - 2) {
        break;
      }
    }
    return out;
  }

  dockList(): string[] {
    const extras: string[] = [];
    for (let i = 0; i < this.dockModules.length; i++) {
      const key = this.dockModules[i];
      if (key !== 'home' && key !== 'settings' && MODULES.indexOf(key) >= 0 && extras.indexOf(key) < 0) {
        extras.push(key);
      }
    }
    if (extras.length === 0) {
      extras.push('fixtures', 'standings', 'squad');
    }
    const picked: string[] = ['home'];
    const slots = DOCK_MAX - 2;
    for (let i = 0; i < extras.length && picked.length - 1 < slots; i++) {
      picked.push(extras[i]);
    }
    picked.push('settings');
    return picked;
  }

  dockHas(key: string): boolean {
    return this.dockList().indexOf(key) >= 0;
  }

  dockToggle(key: string): boolean {
    const list = this.dockList().slice();
    const at = list.indexOf(key);
    if (at >= 0) {
      if (key === 'settings' || key === 'home') {
        return false;
      }
      if (list.length <= DOCK_MIN) {
        return false;
      }
      list.splice(at, 1);
    } else {
      if (list.length >= DOCK_MAX) {
        return false;
      }
      list.push(key);
    }
    this.dockModules = list;
    if (list.indexOf(this.module) < 0) {
      this.module = 'home';
    }
    this.saveSettings();
    return true;
  }

  dockCanAdd(): boolean {
    return this.dockList().length < DOCK_MAX;
  }

  dockCanRemove(): boolean {
    return this.dockList().length > DOCK_MIN;
  }

  dockMove(from: number, to: number): void {
    const list = this.dockList().slice();
    if (from < 1 || to < 1 || from >= list.length || to >= list.length || from === to) {
      return;
    }
    const item = list.splice(from, 1)[0];
    list.splice(to, 0, item);
    this.dockModules = list;
    this.saveSettings();
  }

  private fileSize(path: string): number {
    try {
      if (!fileIo.accessSync(path)) {
        return 0;
      }
      const stat = fileIo.statSync(path);
      return stat.size;
    } catch (error) {
      return 0;
    }
  }

  cacheEntries(): McCacheEntry[] {
    const out: McCacheEntry[] = [];
    if (this.ctx === undefined) {
      return out;
    }
    const dir = this.ctx.filesDir;
    const live = this.fileSize(dir + '/live.json');
    const bg = this.fileSize(dir + '/background.img');
    const ics = this.fileSize(dir + '/export.ics');
    out.push({ key: 'live', label: this.text('cache_live', '联网缓存 live.json', 'Live cache live.json'), size: live });
    out.push({ key: 'background', label: this.text('cache_background', '自定义背景图', 'Custom background'), size: bg });
    out.push({ key: 'export', label: this.text('cache_export', '导出文件 .ics', 'Exported file .ics'), size: ics });
    out.push({ key: 'photos', label: this.text('cache_photos', '球员照片内存缓存', 'Player photo memory cache'), size: this.photosSizeEstimate() });
    return out;
  }

  private photosSizeEstimate(): number {
    let bytes = 0;
    const ids = Object.keys(this.photos);
    for (let i = 0; i < ids.length; i++) {
      bytes += this.photos[ids[i]].length;
    }
    return bytes;
  }

  cacheTotal(): number {
    const list = this.cacheEntries();
    let total = 0;
    for (let i = 0; i < list.length; i++) {
      total += list[i].size;
    }
    return total;
  }

  clearCache(kind: string): void {
    if (this.ctx === undefined) {
      return;
    }
    const dir = this.ctx.filesDir;
    if (kind === 'live' || kind === 'all') {
      try {
        if (fileIo.accessSync(dir + '/live.json')) {
          fileIo.unlinkSync(dir + '/live.json');
        }
      } catch (error) {
        hilog.warn(DOMAIN, 'fc', 'clear live cache failed');
      }
      this.liveAt = '';
      this.liveAtMs = 0;
      this.liveNote = '';
      this.liveMatches = {};
      this.liveStandings = {};
      this.bumpStandings();
      this.invalidateMatches();
      this.recomputeHome();
    }
    if (kind === 'export' || kind === 'all') {
      try {
        if (fileIo.accessSync(dir + '/export.ics')) {
          fileIo.unlinkSync(dir + '/export.ics');
        }
      } catch (error) {
        hilog.warn(DOMAIN, 'fc', 'clear export failed');
      }
    }
    if (kind === 'photos' || kind === 'all') {
      this.photos = {};
    }
    if (kind === 'background' || kind === 'all') {
      try {
        if (fileIo.accessSync(dir + '/background.img')) {
          fileIo.unlinkSync(dir + '/background.img');
        }
      } catch (error) {
        hilog.warn(DOMAIN, 'fc', 'clear background failed');
      }
      this.bgUri = '';
    }
  }

  setBackground(uri: string): void {
    this.bgUri = uri;
    if (this.theme === 'wall') {
      this.refreshWallAccent(uri);
    }
  }

  refreshWallAccent(uri: string): void {
    if (uri.length === 0) {
      this.applyWallAccent('#0A59F7');
      return;
    }
    const path = uri.replace('file://', '');
    try {
      const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      const source = image.createImageSource(file.fd);
      const opts: image.DecodingOptions = { desiredSize: { width: 24, height: 24 } };
      const pm = source.createPixelMapSync(opts);
      const buf = new ArrayBuffer(pm.getPixelBytesNumber());
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      let r = 0;
      let g = 0;
      let b = 0;
      let count = 0;
      for (let i = 0; i + 3 < bytes.length; i += 4) {
        r += bytes[i];
        g += bytes[i + 1];
        b += bytes[i + 2];
        count += 1;
      }
      pm.release();
      source.release();
      fileIo.closeSync(file);
      if (count === 0) {
        return;
      }
      this.applyWallAccent(this.prettyAccent(r / count, g / count, b / count));
    } catch (error) {
      hilog.warn(DOMAIN, 'fc', 'wall accent sampling failed');
    }
  }

  private wallPaletteCache?: McPalette;

  private applyWallAccent(accent: string): void {
    this.wallPaletteCache = undefined;
    this.wallAccent = accent;
    this.wallSoft = mixToward(accent, '#FFFFFF', 0.88);
    this.wallHero = mixToward(accent, '#000000', 0.72);
    setWallpaperAccent(accent);
  }

  private prettyAccent(r0: number, g0: number, b0: number): string {
    let r = Math.round(r0);
    let g = Math.round(g0);
    let b = Math.round(b0);
    const max = Math.max(r, Math.max(g, b));
    const min = Math.min(r, Math.min(g, b));
    let sat = max === 0 ? 0 : (max - min) / max;
    if (sat < 0.28) {
      sat = 0.28;
    }
    const lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
    const scale = lum > 0.62 ? 0.62 / lum : (lum < 0.34 ? 0.34 / Math.max(0.05, lum) : 1);
    const gray = (r + g + b) / 3;
    r = Math.round(Math.min(255, Math.max(0, gray + (r - gray) * 1.35) * scale));
    g = Math.round(Math.min(255, Math.max(0, gray + (g - gray) * 1.35) * scale));
    b = Math.round(Math.min(255, Math.max(0, gray + (b - gray) * 1.35) * scale));
    const two = (v: number): string => Math.round(v).toString(16).padStart(2, '0');
    return `#${two(r)}${two(g)}${two(b)}`;
  }

  noteScrollStart(): void {
    if (this.scrollTimer !== -1) {
      clearTimeout(this.scrollTimer);
      this.scrollTimer = -1;
    }
    if (!this.dockCollapsed) {
      this.dockCollapsed = true;
    }
  }

  noteScrollStop(): void {
    if (this.scrollTimer !== -1) {
      clearTimeout(this.scrollTimer);
      this.scrollTimer = -1;
    }
    this.scrollTimer = setTimeout(() => {
      this.scrollTimer = -1;
      if (this.dockCollapsed) {
        this.dockCollapsed = false;
      }
    }, 650);
  }
}

let storeInstance: AppStore | undefined = undefined;

export function store(): AppStore {
  if (storeInstance === undefined) {
    storeInstance = new AppStore();
  }
  return storeInstance;
}
