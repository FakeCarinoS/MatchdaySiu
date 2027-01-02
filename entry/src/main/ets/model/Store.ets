import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { i18n } from '@kit.LocalizationKit';

import { fileIo } from '@kit.CoreFileKit';
import {
  applyStoredSettings,
  exportPortableSettings,
  importPortableSettings,
  McImportResult,
  McResetTarget,
  McSettingsTarget,
  resetAllSettingsFields,
  resetAppearanceFields,
  resetLayoutFields,
  serializeSettings,
} from './SettingsCodec';
import { image } from '@kit.ImageKit';
import {
  DEFAULT_ACCENT_HEX,
  glassCard,
  glassSoft,
  McAccentInput,
  McPalette,
  mixToward,
  palette,
  resolveAccentPalette,
  resolveThemeMode,
  resolveThemePalette,
  sanitizeAccentHex,
  sanitizeAccentMode,
  sanitizeAppearanceMode,
  setWallpaperAccent,
  themeSpecOf,
  tintedPalette,
  wallPalette,
  withAlpha,
} from '../common/Theme';
import {
  computeBgBlur,
  computeBgVeil,
  computeCardBlur,
  computeCardEffect,
  computeEdgeColor,
  computeEffectRadius,
  computeRowEffect,
  computeSurface,
  computeSurfaceSoft,
  computeSurfaceStrong,
  McSurfaceConfig,
  surfaceConfigOf,
  surfaceStrengthRatio,
} from '../common/SurfaceEngine';
import { setHapticEnabled, setReduceMotion } from '../common/MotionPrefs';
import { McBgResolution, resolveBackground } from '../common/Backgrounds';
import { McSearchResult, sanitizeBgPresetValue, sanitizeBgSourceValue, sanitizeDensityValue, sanitizeLineHeightValue, searchSettingDefs } from './SettingSchema';
import {
  McClubFile,
  McClubProfile,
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
  McStreamLink,
  McExploreClub,
  McExploreCoach,
  McExplorePlayer,
  McExploreRecent,
  McPlayer,
  McTransfersFile,
  McTransferTeam,
  CustomNameOverride,
  CustomNameOverrides,
  McCustomNameView,
  McCareerFile,
  McCareerPlayer,
  McCareerSeason,
  McFeedSnapshot,
  McLiveDetail,
} from './Types';
import {
  canonicalNameFrom,
  cleanCityText,
  cleanCustomDisplay,
  clubNameFrom,
  coachNameFrom,
  countryNameFrom,
  customNameFor,
  listCustomNames,
  parseCustomNames,
  playerNameFrom,
  playerShortFrom,
  nameKey,
  putCustomName,
  removeCustomName,
  stadiumNameFrom,
} from './NameCatalog';
import {
  DOCK_MAX,
  DOCK_MIN,
  HOME_CARDS,
  McLayoutPreset,
  MODULES,
  QUICK_KEYS,
  REFRESH_MAX_MINUTES,
  REFRESH_MIN_MINUTES,
  layoutPresetById,
  layoutPresets,
} from './StoreConfig';

const DOMAIN: number = 0xA0000;

@ObservedV2
export class AppStore implements McResetTarget {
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
  @Trace dockMode: string = 'smart';
  @Trace dockGrip: boolean = true;
  @Trace notifyMatch: boolean = true;
  @Trace notifyScore: boolean = true;
  @Trace notifyNews: boolean = false;
  @Trace notifyLiveView: boolean = true;
  @Trace quietStart: number = 23;
  @Trace quietEnd: number = 7;
  @Trace autoTheme: boolean = false;
  @Trace appearanceMode: string = 'light';
  @Trace accentMode: string = 'theme';
  @Trace accentHex: string = '#0A59F7';
  @Trace bgSource: string = 'theme';
  @Trace bgPreset: string = 'aurora';
  @Trace density: string = 'standard';
  @Trace lineHeightScale: number = 1;
  @Trace reduceMotion: boolean = false;
  @Trace haptic: boolean = true;
  @Trace layoutPreset: string = 'custom';
  @Trace quickOrder: string[] = [];
  @Trace systemDark: boolean = false;
  lastScroll: number = 0;
  scrollTimer: number = -1;
  private lazySaveTimer: number = -1;
  private bgAvailUri: string = '';
  private bgAvailValue: boolean = false;
  private bgAvailChecked: boolean = false;
  private bgResCache: McBgResolution | undefined = undefined;
  private bgResKey: string = '';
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
  @Trace pendingStreamUrl: string = '';
  @Trace pendingStreamTitle: string = '';
  @Trace streamLinks: Record<string, McStreamLink> = {};
  @Trace playingStreamUrl: string = '';
  @Trace playingStreamTitle: string = '';
  @Trace lookAt: number = 0;
  @Trace wallAccent: string = '#0A59F7';
  @Trace wallSoft: string = '#E8F0FE';
  @Trace wallHero: string = '#0B2B5B';
  navStack: NavPathStack = new NavPathStack();
  @Trace pendingExploreKind: string = '';
  @Trace pendingExploreId: string = '';
  @Trace followIds: string[] = [];
  @Trace favMatches: string[] = [];
  @Trace favNews: string[] = [];
  @Trace favPlayers: string[] = [];
  @Trace favCoaches: string[] = [];
  @Trace recentViews: string[] = [];
  @Trace searchHistory: string[] = [];
  @Trace celebration: number = 0;
  exploreTab: string = 'all';
  exploreQuery: string = '';
  explorePosFilter: string = '';
  exploreSubPosFilter: string = '';
  exploreLeagueFilter: string = '';
  explorePlayerSort: string = 'value';
  exploreVisibleCount: number = 30;
  @Trace liveAt: string = '';
  @Trace liveAtMs: number = 0;
  @Trace liveNote: string = '';
  @Trace refreshing: boolean = false;
  @Trace feedDay: string = '';
  @Trace feedVersion: string = '';
  @Trace feedAt: string = '';
  @Trace feedAtMs: number = 0;
  @Trace feedState: string = '';
  @Trace feedFlash: boolean = false;
  @Trace feedMessage: string = '';
  @Trace eurCnyRate: number = 7.8;
  @Trace eurCnyDate: string = '';
  @Trace liveCenterDetail: McLiveDetail | undefined = undefined;
  @Trace liveCenterTick: number = 0;
  @Trace seenHints: string[] = [];
  @Trace exploreSheetOpen: boolean = false;
  @Trace exploreRowMenuOpen: boolean = false;
  @Trace fixturesSheetOpen: boolean = false;
  @Trace closeSheetToken: number = 0;
  fixComp: string = 'all';
  fixStatus: string = 'all';
  fixFocus: string = 'all';
  fixMonth: string = '';
  fixConfirmedOnly: boolean = false;
  fixViewMode: string = 'list';
  fixPickedDate: string = '';
  fixQuery: string = '';
  fixScroll: number = 0;
  standingsComp: string = '';
  standingsNearOnly: boolean = false;
  exploreScroll: number = 0;
  homeScroll: number = 0;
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
  @Trace dataVersion: number = 0;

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
  careers: McCareerFile = {};

  private ctx?: common.UIAbilityContext;
  private prefs?: preferences.Preferences;
  private teamIndex: Map<string, McTeamRef> = new Map<string, McTeamRef>();
  private matchCache: McMatch[] = [];
  private matchDirty: boolean = true;
  private loadedMonths: Record<string, boolean> = {};
  private monthMatches: McMatch[] = [];
  private timelineData?: Record<string, McEvent[]>;
  private feedTimelines: Record<string, McEvent[]> = {};
  private timelineLoading: boolean = false;
  private slimData: boolean = false;
  private exploreCacheKey: string = '';
  private explorePlayerList: McExplorePlayer[] = [];
  private exploreCoachList: McExploreCoach[] = [];
  private exploreClubList: McExploreClub[] = [];
  private noCustomNames: CustomNameOverrides = { version: 1, byId: {}, byAlias: {} };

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
    this.ready = true;
    this.rebuildIndex();
    const teams = this.snapshot.home_teams ?? [];
    if (teams.length > 0) {
      const preferred = this.snapshot.default_home_id ?? teams[0].team_id ?? '83';
      this.setHome(preferred);
    }
    this.loadFeedCache();
    this.loadLiveCache();
    hilog.info(DOMAIN, 'matchday', 'init: base data ready');
    this.prefs = await this.prefsWithTimeout(context, 3000);
    if (this.prefs !== undefined) {
      try {
        await this.loadSettings();
        hilog.info(DOMAIN, 'matchday', 'init: settings loaded');
      } catch (error) {
        hilog.warn(DOMAIN, 'matchday', 'init: settings load failed');
      }
    } else {
      hilog.warn(DOMAIN, 'matchday', 'init: preferences unavailable, using defaults');
    }
    this.loadDeferredData(context);
  }

  private nextFrame(): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(() => {
        resolve();
      }, 0);
    });
  }

  private async loadDeferredData(context: common.UIAbilityContext): Promise<void> {
    await this.nextFrame();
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
    this.dataVersion += 1;
    await this.nextFrame();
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
    this.dataVersion += 1;
    await this.nextFrame();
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
    try {
      this.careers = JSON.parse(this.readRaw(context, 'data/player_careers.json')) as McCareerFile;
    } catch (error) {
      this.careers = {};
    }
    this.loadNews();
    this.dataVersion += 1;
    this.writeCardCache();
    hilog.info(DOMAIN, 'matchday', 'init: deferred data ready');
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
    const key = `${m.competition ?? ''}:${m.event_id ?? ''}`;
    if (m.timeline !== undefined && m.timeline.length > 0) {
      return m.timeline;
    }
    if (this.liveCenterDetail !== undefined && this.liveCenterDetail.events.length > 0 &&
      key === `${this.liveCenterDetail.comp}:${this.liveCenterDetail.event_id}`) {
      return this.liveCenterDetail.events;
    }
    if (this.feedTimelines[key] !== undefined) {
      return this.feedTimelines[key];
    }
    if (this.timelineData !== undefined) {
      return this.timelineData[key] ?? [];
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

  private loadFeedCache(): void {
    if (this.ctx === undefined) {
      return;
    }
    const path = this.ctx.filesDir + '/feed.json';
    if (!fileIo.accessSync(path)) {
      return;
    }
    try {
      const text = fileIo.readTextSync(path);
      const snap = JSON.parse(text) as McFeedSnapshot;
      this.applyFeedSnapshot(snap, false);
    } catch (error) {
      hilog.warn(DOMAIN, 'matchday', 'feed cache load failed');
    }
  }

  applyFeedSnapshot(snap: McFeedSnapshot, persist: boolean = true): void {
    const matches = snap.matches ?? {};
    const standings = snap.standings ?? {};
    this.applyLive(matches, standings, []);
    const timelines = snap.timelines ?? {};
    const keys = Object.keys(timelines);
    for (let i = 0; i < keys.length; i++) {
      this.feedTimelines[keys[i]] = timelines[keys[i]];
    }
    this.feedVersion = snap.version ?? '';
    this.feedAt = (snap.generated_at_cst ?? '').length > 0 ? (snap.generated_at_cst ?? '') : (snap.generated_at_utc ?? '');
    const parsed = this.parseStamp(snap.generated_at_utc ?? '');
    this.feedAtMs = parsed > 0 ? parsed : Date.now();
    this.dataVersion += 1;
    if (persist) {
      this.writeFeedCache(snap).catch(() => {
      });
    }
  }

  private async writeFeedCache(snap: McFeedSnapshot): Promise<void> {
    const ctx = this.ctx;
    if (ctx === undefined) {
      return;
    }
    try {
      const file = await fileIo.open(ctx.filesDir + '/feed.json',
        fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      await fileIo.write(file.fd, JSON.stringify(snap));
      fileIo.closeSync(file);
    } catch (error) {
      hilog.warn(DOMAIN, 'matchday', 'feed cache write failed');
    }
  }

  setFxRate(rate: number, date: string): void {
    if (Number.isNaN(rate) || rate < 1 || rate > 20) {
      return;
    }
    this.eurCnyRate = Math.round(rate * 10000) / 10000;
    this.eurCnyDate = date;
    this.saveSettings();
  }

  cnyValue(euro: number): number {
    return euro * this.eurCnyRate;
  }

  cnyText(euro: number): string {
    if (euro <= 0 || Number.isNaN(euro)) {
      return '';
    }
    const cny = this.cnyValue(euro);
    if (this.resolvedLang() === 'en') {
      if (cny >= 100000000) {
        return `≈ ¥${(cny / 100000000).toFixed(2)}B`;
      }
      return `≈ ¥${(cny / 1000000).toFixed(1)}M`;
    }
    if (cny >= 100000000) {
      return `≈ ¥${(cny / 100000000).toFixed(2)} 亿`;
    }
    return `≈ ¥${Math.round(cny / 10000)} 万`;
  }

  fxNote(): string {
    const rate = this.eurCnyRate.toFixed(2);
    const datePart = this.eurCnyDate.length > 0 ? ` · ${this.eurCnyDate}` : '';
    if (this.resolvedLang() === 'en') {
      return `Reference rate €1 ≈ ¥${rate}${datePart}`;
    }
    return `参考汇率 €1 ≈ ¥${rate}${datePart}`;
  }

  clearFeedCache(): void {
    const ctx = this.ctx;
    if (ctx === undefined) {
      return;
    }
    const path = ctx.filesDir + '/feed.json';
    if (fileIo.accessSync(path)) {
      try {
        fileIo.unlinkSync(path);
      } catch (error) {
        hilog.warn(DOMAIN, 'matchday', 'feed cache delete failed');
      }
    }
    this.feedTimelines = {};
    this.feedVersion = '';
    this.feedAt = '';
    this.feedAtMs = 0;
    this.feedDay = '';
    this.feedState = '';
    this.feedMessage = '';
  }

  feedStampText(): string {
    if (this.liveAtMs > 0 && this.liveAt.length > 0 && this.liveAtMs >= this.feedAtMs) {
      return `${this.text('stamp_live_prefix', '实时数据 · 截至', 'Live data · updated')} ${this.liveAt}`;
    }
    if (this.feedAtMs > 0 && this.feedAt.length > 0) {
      return `${this.text('stamp_feed_prefix', '每日快照 ·', 'Daily snapshot ·')} ${this.feedAt}`;
    }
    return this.dataStampText();
  }

  livePatchMatch(comp: string, eventId: string, patch: McMatch): void {
    if (comp.length === 0 || eventId.length === 0) {
      return;
    }
    const next: Record<string, McMatch> = {};
    const keys = Object.keys(this.liveMatches);
    for (let i = 0; i < keys.length; i++) {
      next[keys[i]] = this.liveMatches[keys[i]];
    }
    next[`${comp}:${eventId}`] = patch;
    this.liveMatches = next;
    this.invalidateMatches();
    this.recomputeHome();
    this.writeCardCache();
  }

  setLiveCenterDetail(detail: McLiveDetail | undefined): void {
    this.liveCenterDetail = detail;
    this.liveCenterTick += 1;
  }

  careerOf(playerId: string): McCareerPlayer | undefined {
    if (playerId.length === 0) {
      return undefined;
    }
    const map = this.careers.players ?? {};
    return map[playerId];
  }

  careerSeasons(playerId: string): McCareerSeason[] {
    const player = this.careerOf(playerId);
    if (player === undefined) {
      return [];
    }
    return player.seasons ?? [];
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
    const tables = this.snapshot.standings ?? {};
    const keys = Object.keys(tables);
    for (let k = 0; k < keys.length; k++) {
      const league = keys[k];
      const rows = tables[league] ?? [];
      for (let i = 0; i < rows.length; i++) {
        const row = rows[i];
        const id = row.team_id ?? '';
        if (id.length === 0 || this.teamIndex.has(id)) {
          continue;
        }
        const ref: McTeamRef = {
          team_id: id,
          id: id,
          name: row.name ?? '',
          name_en: row.name_en ?? '',
          abbr: row.abbr ?? '',
          color: row.color ?? '',
          logo_path: row.logo_path ?? '',
          league: league,
        };
        this.teamIndex.set(id, ref);
      }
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

  private resolvedCache: McPalette | undefined = undefined;
  private resolvedCacheKey: string = '';

  private homeUpCache: McMatch | undefined = undefined;
  private homeUpKey: string = '';
  private homeLastCache: McMatch | undefined = undefined;
  private homeLastKey: string = '';
  private standingsCache: Record<string, McStandingRow[]> = {};
  private standingsVersion: number = 0;
  private matchVersion: number = 0;
  private colorModeApplied: number = -1;
  private fontScaleApplied: number = -1;

  resolvedDark(): boolean {
    return resolveThemeMode(this.appearanceMode, this.systemDark) === 'dark';
  }

  clubColorHex(): string {
    const team = this.homeTeam();
    if (team === undefined) {
      return '';
    }
    return team.color ?? '';
  }

  private paletteCacheKey(): string {
    const club = this.accentMode === 'club' ? this.clubColorHex() : '';
    return `${this.theme}|${this.appearanceMode}|${this.systemDark}|${this.customBg}|${this.wallAccent}|${this.accentMode}|${this.accentHex}|${club}`;
  }

  invalidatePalette(): void {
    this.resolvedCache = undefined;
    this.resolvedCacheKey = '';
  }

  themePalette(): McPalette {
    const key = this.paletteCacheKey();
    if (this.resolvedCache !== undefined && this.resolvedCacheKey === key) {
      return this.resolvedCache;
    }
    const base = resolveThemePalette(this.theme, this.appearanceMode, this.systemDark, this.customBg,
      this.wallAccent, this.wallSoft, this.wallHero);
    const input: McAccentInput = {
      mode: this.accentMode,
      hex: this.accentHex,
      clubHex: this.clubColorHex(),
      wallHex: this.wallAccent,
    };
    const resolved = resolveAccentPalette(base, input, this.resolvedDark());
    this.resolvedCache = resolved.palette;
    this.resolvedCacheKey = key;
    return resolved.palette;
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
    return ['laliga', 'epl', 'bundesliga', 'seriea', 'ligue1', 'eng2', 'ucl'];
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
    this.writeCardCache();
  }

  private writeCardCache(): void {
    if (this.prefs === undefined) {
      return;
    }
    const next = this.nextMatch();
    const pal = this.themePalette();
    const record: Record<string, string> = {
      'home': 'MatchdaySiu',
      'away': '',
      'score': 'VS',
      'meta': '',
      'matchId': '',
      'bg': pal.bg,
      'card': pal.card,
      'ink': pal.ink,
      'inkSoft': pal.inkSoft,
      'muted': pal.muted,
      'line': pal.line,
      'accent': pal.accent,
      'accentSoft': pal.accentSoft,
      'onAccent': pal.onAccent,
      'dark': this.resolvedDark() ? '1' : '0',
    };
    if (next !== undefined) {
      const home = next.home;
      const away = next.away;
      const en = this.resolvedLang() === 'en';
      record['home'] = en ? (home?.name_en ?? home?.name ?? '') : (home?.name ?? '');
      record['away'] = en ? (away?.name_en ?? away?.name ?? '') : (away?.name ?? '');
      record['score'] = (this.matchIsLive(next) || this.matchIsFinal(next)) ? (next.score_text ?? 'VS') : 'VS';
      const comp = this.competitionName(next.competition ?? '');
      record['meta'] = `${comp} · ${next.date_cst ?? ''} ${next.time_cst ?? ''}`.trim();
      record['matchId'] = next.id ?? next.event_id ?? '';
    }
    try {
      this.prefs.putSync('card_cache', JSON.stringify(record));
      this.prefs.flush();
    } catch (error) {
      hilog.warn(DOMAIN, 'matchday', 'writeCardCache failed');
    }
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
      const key = newKeys[i];
      const incoming = patches[key];
      const old = this.liveMatches[key];
      if (old !== undefined && (incoming.timeline === undefined || incoming.timeline.length === 0) &&
        old.timeline !== undefined && old.timeline.length > 0) {
        incoming.timeline = old.timeline;
      }
      next[key] = incoming;
    }
    this.liveMatches = next;
    this.invalidateMatches();
    this.recomputeHome();
    this.writeCardCache();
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
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return undefined;
    }
    const teams = this.squads.teams ?? {};
    return teams[teamId];
  }

  club(teamId: string): McClubTeam | undefined {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return undefined;
    }
    const teams = this.clubs.teams ?? {};
    return teams[teamId];
  }

  transferTeam(teamId: string): McTransferTeam | undefined {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return undefined;
    }
    const teams = this.transfers.teams ?? {};
    return teams[teamId];
  }

  marketOf(playerId: string): McMarketPlayer | undefined {
    const stamp = this.dataVersion;
    if (stamp < 0 || playerId.length === 0) {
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
    const stamp = this.dataVersion;
    if (stamp < 0 || playerId.length === 0) {
      return undefined;
    }
    return this.cardIndex[playerId];
  }

  isFavPlayer(id: string): boolean {
    return id.length > 0 && this.favPlayers.indexOf(id) >= 0;
  }

  toggleFavPlayer(id: string): void {
    if (id.length === 0) {
      return;
    }
    const list = this.favPlayers.slice();
    const at = list.indexOf(id);
    if (at >= 0) {
      list.splice(at, 1);
    } else {
      list.push(id);
      this.celebration += 1;
    }
    this.favPlayers = list;
    this.saveSettings();
  }

  isFavCoach(id: string): boolean {
    return id.length > 0 && this.favCoaches.indexOf(id) >= 0;
  }

  toggleFavCoach(id: string): void {
    if (id.length === 0) {
      return;
    }
    const list = this.favCoaches.slice();
    const at = list.indexOf(id);
    if (at >= 0) {
      list.splice(at, 1);
    } else {
      list.push(id);
      this.celebration += 1;
    }
    this.favCoaches = list;
    this.saveSettings();
  }

  clubFollowed(id: string): boolean {
    return id.length > 0 && (id === this.homeId || this.followIds.indexOf(id) >= 0);
  }

  toggleClubFollow(id: string): void {
    if (id.length === 0 || id === this.homeId) {
      return;
    }
    const wasFollowing = this.clubFollowed(id);
    this.followToggle(id);
    if (!wasFollowing && this.clubFollowed(id)) {
      this.celebration += 1;
    }
  }

  addSearchHistory(raw: string): void {
    const term = raw.trim();
    if (term.length === 0) {
      return;
    }
    const list: string[] = [term];
    for (let i = 0; i < this.searchHistory.length && list.length < 8; i++) {
      const item = this.searchHistory[i];
      if (item.toLowerCase() !== term.toLowerCase()) {
        list.push(item);
      }
    }
    this.searchHistory = list;
    this.saveSettings();
  }

  clearSearchHistory(): void {
    this.searchHistory = [];
    this.saveSettings();
  }

  removeSearchHistory(term: string): void {
    const list: string[] = [];
    for (let i = 0; i < this.searchHistory.length; i++) {
      if (this.searchHistory[i] !== term) {
        list.push(this.searchHistory[i]);
      }
    }
    this.searchHistory = list;
    this.saveSettings();
  }

  hasHint(id: string): boolean {
    return this.seenHints.indexOf(id) >= 0;
  }

  markHintSeen(id: string): void {
    if (id.length === 0 || this.seenHints.indexOf(id) >= 0) {
      return;
    }
    const next = this.seenHints.slice();
    next.push(id);
    this.seenHints = next;
    this.saveSettings();
  }

  pushRecent(kind: string, id: string): void {
    if (kind.length === 0 || id.length === 0) {
      return;
    }
    const key = `${kind}:${id}`;
    const list: string[] = [key];
    for (let i = 0; i < this.recentViews.length && list.length < 12; i++) {
      if (this.recentViews[i] !== key) {
        list.push(this.recentViews[i]);
      }
    }
    this.recentViews = list;
    this.saveSettings();
  }

  recentItems(): McExploreRecent[] {
    const out: McExploreRecent[] = [];
    for (let i = 0; i < this.recentViews.length; i++) {
      const key = this.recentViews[i];
      const at = key.indexOf(':');
      if (at <= 0 || at >= key.length - 1) {
        continue;
      }
      const item: McExploreRecent = {
        kind: key.substring(0, at),
        id: key.substring(at + 1),
      };
      out.push(item);
    }
    return out;
  }

  clearPendingExplore(): void {
    this.pendingExploreKind = '';
    this.pendingExploreId = '';
  }

  explorePlayers(): McExplorePlayer[] {
    this.ensureExplore();
    return this.explorePlayerList;
  }

  exploreCoaches(): McExploreCoach[] {
    this.ensureExplore();
    return this.exploreCoachList;
  }

  exploreClubs(): McExploreClub[] {
    this.ensureExplore();
    return this.exploreClubList;
  }

  private explorePositionGroup(raw: string): string {
    const value = raw.toLowerCase();
    if (value.includes('goalkeeper') || value === 'g') {
      return 'gk';
    }
    if (value.includes('midfield')) {
      return 'mf';
    }
    if (value.includes('back') || value.includes('defender') || value.includes('sweeper')) {
      return 'df';
    }
    if (value.includes('forward') || value.includes('winger') || value.includes('striker')
      || value.includes('attacker')) {
      return 'fw';
    }
    return '';
  }

  private ensureExplore(): void {
    const key = `${this.dataVersion}|${this.lang}|${this.resolvedLang()}|${JSON.stringify(this.customNames)}`;
    if (key === this.exploreCacheKey) {
      return;
    }
    this.exploreCacheKey = key;
    const isZh = this.resolvedLang() === 'zh';
    const clubIdByName = new Map<string, string>();
    const marketClubs = this.market.clubs ?? {};
    const marketClubIds = Object.keys(marketClubs);
    for (let i = 0; i < marketClubIds.length; i++) {
      const id = marketClubIds[i];
      const mc = marketClubs[id];
      const name = mc !== undefined ? (mc.name ?? '') : '';
      if (name.length > 0) {
        clubIdByName.set(nameKey(name), id);
      }
    }
    const clubTeams = this.clubs.teams ?? {};
    const clubIds = Object.keys(clubTeams);
    for (let i = 0; i < clubIds.length; i++) {
      const id = clubIds[i];
      const team = clubTeams[id];
      const profile: McClubProfile = team.profile ?? {};
      const names: string[] = [profile.name ?? '', profile.official_name ?? '', profile.short_name ?? ''];
      for (let j = 0; j < names.length; j++) {
        if (names[j].length > 0) {
          clubIdByName.set(nameKey(names[j]), id);
        }
      }
    }
    const squadsTeams = this.squads.teams ?? {};
    const squadIds = Object.keys(squadsTeams);
    const starterById = new Map<string, McPlayer>();
    const starterTeam = new Map<string, string>();
    for (let i = 0; i < squadIds.length; i++) {
      const teamId = squadIds[i];
      const starters = squadsTeams[teamId].common_starters ?? [];
      for (let j = 0; j < starters.length; j++) {
        const player = starters[j];
        const pid = player.id ?? '';
        if (pid.length > 0 && !starterById.has(pid)) {
          starterById.set(pid, player);
          starterTeam.set(pid, teamId);
        }
      }
    }
    const clubDtos: McExploreClub[] = [];
    const clubById = new Map<string, McExploreClub>();
    for (let i = 0; i < clubIds.length; i++) {
      const id = clubIds[i];
      const team = clubTeams[id];
      const profile: McClubProfile = team.profile ?? {};
      const ref = this.team(id);
      const mc = marketClubs[id];
      const marketName = mc !== undefined ? (mc.name ?? '') : '';
      const raw = (profile.name ?? '').length > 0 ? (profile.name ?? '') : marketName;
      const display = ref !== undefined ? this.teamLabel(ref)
        : clubNameFrom(team.name ?? raw, this.zhNames, isZh);
      const officialRaw = profile.official_name ?? raw;
      let official = clubNameFrom(officialRaw, this.zhNames, isZh);
      if (isZh && official === officialRaw) {
        official = display;
      }
      const dto: McExploreClub = {
        id: id,
        name: display,
        rawName: raw,
        officialName: official,
        league: ref?.league ?? (squadsTeams[id]?.league ?? ''),
        city: cleanCityText(profile.city ?? ''),
        country: countryNameFrom(profile.country ?? '', this.zhNames, isZh),
        stadium: stadiumNameFrom(profile.stadium ?? '', this.zhNames, isZh),
        marketValue: profile.market_value ?? 0,
        avgAge: profile.squad?.averageAge ?? 0,
        squadSize: profile.squad?.size ?? 0,
        logo: this.logoPath(id),
      };
      clubDtos.push(dto);
      clubById.set(id, dto);
    }
    clubDtos.sort((a: McExploreClub, b: McExploreClub): number => b.marketValue - a.marketValue);
    const marketPlayers = this.market.players ?? {};
    const playerIds = Object.keys(marketPlayers);
    const playerDtos: McExplorePlayer[] = [];
    for (let i = 0; i < playerIds.length; i++) {
      const pid = playerIds[i];
      const mp = marketPlayers[pid];
      const sp = starterById.get(pid);
      const marketName = mp.tm_name ?? '';
      const raw = marketName.length > 0 ? marketName : (sp?.name ?? pid);
      const clubRaw = mp.tm_club ?? '';
      let clubId = clubIdByName.get(nameKey(clubRaw)) ?? '';
      if (clubId.length === 0) {
        clubId = starterTeam.get(pid) ?? '';
      }
      const clubDto = clubId.length > 0 ? clubById.get(clubId) : undefined;
      const clubDisplay = clubDto !== undefined ? clubDto.name : clubNameFrom(clubRaw, this.zhNames, isZh);
      const display = this.playerName(pid, raw);
      const enName = playerNameFrom(pid, raw, this.noCustomNames, this.names, this.zhNames, false);
      const zhName = playerNameFrom(pid, raw, this.noCustomNames, this.names, this.zhNames, true);
      let subName = '';
      if (isZh) {
        subName = enName !== display ? enName : '';
      } else {
        subName = zhName !== display ? zhName : '';
      }
      const marketPos = mp.tm_position ?? '';
      const position = marketPos.length > 0 ? marketPos : (sp?.position_name ?? sp?.slot_name ?? '');
      const ref = clubId.length > 0 ? this.team(clubId) : undefined;
      const dto: McExplorePlayer = {
        id: pid,
        rawName: raw,
        name: display,
        subName: subName,
        clubId: clubId,
        clubName: clubDisplay,
        league: ref?.league ?? (squadsTeams[clubId]?.league ?? ''),
        position: position,
        positionGroup: this.explorePositionGroup(position),
        value: mp.value ?? 0,
        image: mp.image ?? '',
        photoId: sp?.photo_id ?? '',
        hasSeason: sp !== undefined,
        jersey: sp?.jersey ?? '',
        age: sp?.age ?? 0,
        foot: sp?.foot ?? '',
        appearances: sp?.appearances ?? 0,
        goals: sp?.goals ?? 0,
        assists: sp?.assists ?? 0,
        starts: sp?.starts ?? 0,
        slotName: sp?.slot_name ?? '',
      };
      playerDtos.push(dto);
    }
    playerDtos.sort((a: McExplorePlayer, b: McExplorePlayer): number => b.value - a.value);
    const coachDtos: McExploreCoach[] = [];
    const seenCoaches = new Set<string>();
    for (let i = 0; i < clubIds.length; i++) {
      const cid = clubIds[i];
      const team = clubTeams[cid];
      const profile: McClubProfile = team.profile ?? {};
      const coach = profile.coach;
      if (coach === undefined || coach === null) {
        continue;
      }
      const coachId = coach.id ?? '';
      const raw = coach.name ?? '';
      if (coachId.length === 0 || raw.length === 0 || seenCoaches.has(coachId)) {
        continue;
      }
      seenCoaches.add(coachId);
      const display = this.coachName(coachId, raw);
      const zhCoach = coachNameFrom(coachId, raw, this.zhNames, true);
      let subName = '';
      if (isZh) {
        subName = raw !== display ? raw : '';
      } else {
        subName = zhCoach !== display ? zhCoach : '';
      }
      const clubDto = clubById.get(cid);
      const ref = this.team(cid);
      const dto: McExploreCoach = {
        id: coachId,
        rawName: raw,
        name: display,
        subName: subName,
        clubId: cid,
        clubName: clubDto !== undefined ? clubDto.name : this.displayName(cid),
        league: ref?.league ?? (squadsTeams[cid]?.league ?? ''),
        since: coach.since ?? '',
        clubValue: profile.market_value ?? 0,
      };
      coachDtos.push(dto);
    }
    coachDtos.sort((a: McExploreCoach, b: McExploreCoach): number => {
      if (b.clubValue !== a.clubValue) {
        return b.clubValue - a.clubValue;
      }
      return a.name.localeCompare(b.name);
    });
    this.exploreClubList = clubDtos;
    this.explorePlayerList = playerDtos;
    this.exploreCoachList = coachDtos;
  }

  customNameFor(id: string, fallback: string): string {
    return customNameFor(this.customNames, id, fallback);
  }

  setCustomPlayerName(id: string, fallback: string, display: string): void {
    const clean = cleanCustomDisplay(display);
    if (clean.length === 0) {
      this.clearCustomPlayerName(id, fallback);
      return;
    }
    this.customNames = putCustomName(this.customNames, id, fallback, clean, Date.now());
    this.saveCustomNames();
  }

  clearCustomPlayerName(id: string, fallback: string): void {
    this.customNames = removeCustomName(this.customNames, id, fallback);
    this.saveCustomNames();
  }

  clearAllCustomNames(): void {
    this.customNames = { version: 1, byId: {}, byAlias: {} };
    this.saveCustomNames();
  }

  customNameList(): McCustomNameView[] {
    return listCustomNames(this.customNames);
  }

  streamOf(matchId: string): McStreamLink | undefined {
    return this.streamLinks[matchId];
  }

  setStream(matchId: string, url: string, title: string): void {
    if (matchId.length === 0 || url.length === 0) {
      return;
    }
    const next: Record<string, McStreamLink> = {};
    const keys = Object.keys(this.streamLinks);
    for (let i = 0; i < keys.length; i++) {
      next[keys[i]] = this.streamLinks[keys[i]];
    }
    next[matchId] = { url: url, title: title, addedAt: Date.now() };
    this.streamLinks = next;
    this.saveStreamLinks();
  }

  removeStream(matchId: string): void {
    if (this.streamLinks[matchId] === undefined) {
      return;
    }
    const next: Record<string, McStreamLink> = {};
    const keys = Object.keys(this.streamLinks);
    for (let i = 0; i < keys.length; i++) {
      if (keys[i] !== matchId) {
        next[keys[i]] = this.streamLinks[keys[i]];
      }
    }
    this.streamLinks = next;
    this.saveStreamLinks();
  }

  clearPendingStream(): void {
    this.pendingStreamUrl = '';
    this.pendingStreamTitle = '';
  }

  playStream(url: string, title: string): void {
    if (url.length === 0) {
      return;
    }
    this.playingStreamTitle = title;
    this.playingStreamUrl = url;
  }

  stopStream(): void {
    this.playingStreamUrl = '';
    this.playingStreamTitle = '';
  }

  streamCount(): number {
    return Object.keys(this.streamLinks).length;
  }

  private async loadStreamLinks(): Promise<void> {
    if (this.prefs === undefined) {
      return;
    }
    try {
      const raw = await this.prefs.get('streamLinks', '');
      const text = raw as string;
      if (text.length === 0) {
        return;
      }
      const parsed = JSON.parse(text) as Record<string, McStreamLink>;
      const out: Record<string, McStreamLink> = {};
      const keys = Object.keys(parsed);
      for (let i = 0; i < keys.length; i++) {
        const key = keys[i];
        const item = parsed[key];
        if (key.length > 0 && item !== undefined && typeof item.url === 'string' && item.url.length > 0) {
          out[key] = {
            url: item.url,
            title: typeof item.title === 'string' ? item.title : '',
            addedAt: typeof item.addedAt === 'number' ? item.addedAt : 0,
          };
        }
      }
      this.streamLinks = out;
    } catch (error) {
      this.streamLinks = {};
    }
  }

  private saveStreamLinks(): void {
    if (this.prefs === undefined) {
      return;
    }
    const raw = JSON.stringify(this.streamLinks);
    try {
      this.prefs.putSync('streamLinks', raw);
      this.prefs.flush();
    } catch (error) {
      this.prefs.put('streamLinks', raw).then(() => {
        if (this.prefs !== undefined) {
          this.prefs.flush();
        }
      });
    }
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
      this.customNames = parseCustomNames(text);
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
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return fallback;
    }
    return playerNameFrom(id, fallback, this.customNames, this.names, this.zhNames, this.resolvedLang() === 'zh');
  }

  playerShort(id: string, fallback: string): string {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return fallback;
    }
    return playerShortFrom(id, fallback, this.customNames, this.names, this.zhNames, this.resolvedLang() === 'zh');
  }

  coachName(id: string, fallback: string): string {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return fallback;
    }
    return coachNameFrom(id, fallback, this.zhNames, this.resolvedLang() === 'zh');
  }

  clubName(raw: string): string {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return raw;
    }
    return clubNameFrom(raw, this.zhNames, this.resolvedLang() === 'zh');
  }

  countryName(raw: string): string {
    return countryNameFrom(raw, this.zhNames, this.resolvedLang() === 'zh');
  }

  stadiumName(raw: string): string {
    return stadiumNameFrom(raw, this.zhNames, this.resolvedLang() === 'zh');
  }

  cityName(raw: string): string {
    return cleanCityText(raw);
  }

  canonicalName(text: string): string {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return text;
    }
    return canonicalNameFrom(text, this.customNames, this.names, this.zhNames, this.resolvedLang() === 'zh');
  }

  teamStats(teamId: string): McTeamStats | undefined {
    const stamp = this.dataVersion;
    if (stamp < 0) {
      return undefined;
    }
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
    await this.loadStreamLinks();
    const raw = await this.prefs.get('settings', '{}');
    const text = raw as string;
    applyStoredSettings(this, text);
    this.syncAppearance();
  }

  saveSettings(): void {
    this.cancelLazySave();
    this.applyColorMode();
    this.flushSettings();
  }

  saveSettingsLazy(): void {
    this.applyColorMode();
    if (this.lazySaveTimer !== -1) {
      clearTimeout(this.lazySaveTimer);
    }
    this.lazySaveTimer = setTimeout(() => {
      this.lazySaveTimer = -1;
      this.flushSettings();
    }, 160);
  }

  flushPendingSettings(): void {
    if (this.lazySaveTimer !== -1) {
      clearTimeout(this.lazySaveTimer);
      this.lazySaveTimer = -1;
      this.applyColorMode();
      this.flushSettings();
    }
  }

  private cancelLazySave(): void {
    if (this.lazySaveTimer !== -1) {
      clearTimeout(this.lazySaveTimer);
      this.lazySaveTimer = -1;
    }
  }

  saveSettingsNow(): void {
    this.saveSettings();
  }

  private flushSettings(): void {
    if (this.prefs === undefined) {
      return;
    }
    const payload = serializeSettings(this);
    try {
      this.prefs.putSync('settings', payload);
      this.prefs.flush();
    } catch (error) {
      this.prefs.put('settings', payload).then(() => {
        if (this.prefs !== undefined) {
          this.prefs.flush();
        }
      });
    }
    this.writeCardCache();
  }

  context(): common.UIAbilityContext | undefined {
    return this.ctx;
  }

  syncMotionPrefs(): void {
    setReduceMotion(this.reduceMotion);
    setHapticEnabled(this.haptic);
  }

  syncAppearance(): void {
    this.invalidatePalette();
    this.syncMotionPrefs();
    this.applyColorMode();
    this.applyFontScale();
  }

  applyColorMode(): void {
    if (this.ctx === undefined) {
      return;
    }
    const dark = resolveThemeMode(this.appearanceMode, this.systemDark) === 'dark';
    const mode = dark ? 1 : 0;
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
    if (scale === this.fontScaleApplied) {
      return;
    }
    try {
      this.ctx.getApplicationContext().setFontSizeScale(scale);
      this.fontScaleApplied = scale;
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
    this.saveSettingsNow();
  }

  resetAppearance(): void {
    resetAppearanceFields(this);
    this.clearCache('background');
    this.invalidatePalette();
    this.syncAppearance();
    this.dockCollapsed = false;
    this.saveSettingsNow();
  }

  resetLayout(): void {
    resetLayoutFields(this);
    this.dockCollapsed = false;
    if (this.dockList().indexOf(this.module) < 0) {
      this.module = 'home';
    }
    this.saveSettingsNow();
  }

  resetAllSettings(): void {
    resetAllSettingsFields(this, this.snapshot.default_home_id ?? '83');
    this.celebration = 0;
    this.exploreTab = 'all';
    this.exploreQuery = '';
    this.explorePosFilter = '';
    this.exploreSubPosFilter = '';
    this.exploreLeagueFilter = '';
    this.explorePlayerSort = 'value';
    this.exploreVisibleCount = 30;
    this.clearCache('background');
    this.clearCache('live');
    this.invalidatePalette();
    this.syncAppearance();
    this.dockCollapsed = false;
    this.saveSettingsNow();
  }

  clearAllData(): void {
    this.resetAllSettings();
    this.clearAllCustomNames();
    this.streamLinks = {};
    this.saveStreamLinks();
    this.clearPendingStream();
    this.stopStream();
    this.clearPendingExplore();
    this.clearCache('all');
    this.liveNews = [];
    this.loadNews();
    this.saveSettingsNow();
  }

  cardOpacityFactor(): number {
    const value = Number.isNaN(this.cardOpacity) ? 100 : this.cardOpacity;
    return Math.min(100, Math.max(50, value)) / 100;
  }

  surfaceConfig(): McSurfaceConfig {
    return surfaceConfigOf(this.frosted, this.glass, this.glassStrength, this.cardOpacity, this.effectMode,
      this.bgUri, this.bgVeilStrength);
  }

  surface(): string {
    return computeSurface(this.themePalette(), this.surfaceConfig());
  }

  surfaceSoft(): string {
    return computeSurfaceSoft(this.themePalette(), this.surfaceConfig());
  }

  surfaceStrong(): string {
    return computeSurfaceStrong(this.themePalette(), this.surfaceConfig());
  }

  edgeColor(): string {
    return computeEdgeColor(this.themePalette(), this.surfaceConfig());
  }

  bgVeil(): number {
    return computeBgVeil(this.surfaceConfig());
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
    return computeBgBlur(this.surfaceConfig());
  }

  strengthRatio(): number {
    return surfaceStrengthRatio(this.surfaceConfig());
  }

  effectRadius(): number {
    return computeEffectRadius(this.surfaceConfig());
  }

  cardEffect(): BackgroundEffectOptions {
    return computeCardEffect(this.surfaceConfig());
  }

  rowEffect(): BackgroundEffectOptions {
    return computeRowEffect(this.surfaceConfig());
  }

  cardBlur(): BlurStyle {
    return computeCardBlur(this.surfaceConfig());
  }

  layoutPresetsList(): McLayoutPreset[] {
    return layoutPresets();
  }

  markLayoutCustom(): void {
    if (this.layoutPreset !== 'custom') {
      this.layoutPreset = 'custom';
    }
  }

  applyLayoutPreset(id: string): boolean {
    const preset = layoutPresetById(id);
    if (preset === undefined) {
      return false;
    }
    this.homeCards = preset.homeCards.slice();
    this.dockModules = preset.dockModules.slice();
    this.dockMode = preset.dockMode;
    this.dockStyle = preset.dockStyle;
    this.quickHidden = preset.quickHidden.slice();
    this.quickOrder = preset.quickOrder.slice();
    this.layoutPreset = preset.id;
    this.dockCollapsed = false;
    if (this.dockList().indexOf(this.module) < 0) {
      this.module = 'home';
    }
    this.saveSettings();
    return true;
  }

  layoutPresetLabel(id: string): string {
    const preset = layoutPresetById(id);
    if (preset === undefined) {
      return this.resolvedLang() === 'en' ? 'Custom' : '自定义';
    }
    return this.resolvedLang() === 'en' ? preset.nameEn : preset.nameZh;
  }

  settingSummaries(): Record<string, string> {
    const en = this.resolvedLang() === 'en';
    const spec = themeSpecOf(this.theme);
    const themeName = spec === undefined
      ? (this.theme === 'custom' ? (en ? 'Custom' : '自定义') : (en ? 'Wallpaper' : '壁纸'))
      : (en ? spec.nameEn : spec.nameZh);
    const mode = this.appearanceMode === 'auto' ? (en ? 'Auto' : '跟随系统')
      : (this.appearanceMode === 'dark' ? (en ? 'Dark' : '深色') : (en ? 'Light' : '浅色'));
    const accentMode = this.accentMode === 'preset' ? (en ? 'Preset' : '预设')
      : (this.accentMode === 'club' ? (en ? 'Club' : '主队')
        : (this.accentMode === 'wall' ? (en ? 'Wallpaper' : '壁纸') : (en ? 'Theme' : '主题')));
    const bgSource = this.bgSource === 'custom' ? (en ? 'Photo' : '照片')
      : (this.bgSource === 'preset' ? (en ? 'Preset' : '预设') : (en ? 'Theme' : '主题'));
    const density = this.density === 'compact' ? (en ? 'Compact' : '紧凑')
      : (this.density === 'comfortable' ? (en ? 'Comfortable' : '舒适') : (en ? 'Standard' : '标准'));
    const dockMode = this.dockMode === 'orb' ? (en ? 'Orb' : '悬浮球')
      : (this.dockMode === 'dock' ? (en ? 'Dock' : '底栏') : (en ? 'Smart' : '智能'));
    const on = en ? 'On' : '开';
    const off = en ? 'Off' : '关';
    const map: Record<string, string> = {
      'theme': themeName,
      'appearanceMode': mode,
      'accentMode': accentMode,
      'accentHex': this.accentHex,
      'bgSource': bgSource,
      'bgPreset': this.bgPreset,
      'bgVeil': `${this.bgVeilStrength}%`,
      'density': density,
      'lineHeightScale': `${this.lineHeightScale.toFixed(2)}x`,
      'fontScale': `${Math.round(this.fontScale * 100)}%`,
      'reduceMotion': this.reduceMotion ? on : off,
      'haptic': this.haptic ? on : off,
      'layoutPreset': this.layoutPresetLabel(this.layoutPreset),
      'dockMode': dockMode,
      'dockGrip': this.dockGrip ? on : off,
      'notifyMatch': this.notifyMatch ? on : off,
      'notifyScore': this.notifyScore ? on : off,
      'notifyNews': this.notifyNews ? on : off,
      'notifyLiveView': this.notifyLiveView ? on : off,
      'netRefresh': this.netRefresh ? on : off,
      'refreshMinutes': `${this.refreshMinutes}${en ? ' min' : ' 分钟'}`,
      'provider': this.provider,
      'proxy': this.proxy.length > 0 ? this.proxy : off,
      'mirror': this.mirror.length > 0 ? this.mirror : off,
      'homeId': this.displayName(this.homeId),
    };
    return map;
  }

  searchSettings(query: string): McSearchResult[] {
    return searchSettingDefs(query, this.resolvedLang(), this.settingSummaries());
  }

  exportPortableText(): string {
    return exportPortableSettings(this);
  }

  importPortableText(text: string): McImportResult {
    const result = importPortableSettings(this, text);
    if (result.ok) {
      this.invalidatePalette();
      this.syncMotionPrefs();
      this.applyColorMode();
      this.applyFontScale();
      this.saveSettingsNow();
    }
    return result;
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
    this.markLayoutCustom();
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
    this.markLayoutCustom();
    this.saveSettings();
  }

  quickReset(): void {
    if (this.quickHidden.length === 0 && this.quickOrder.length === 0) {
      return;
    }
    this.quickHidden = [];
    this.quickOrder = [];
    this.markLayoutCustom();
    this.saveSettings();
  }

  homeCardReset(): void {
    this.homeCards = HOME_CARDS.slice();
    this.markLayoutCustom();
    this.saveSettings();
  }

  quickKeys(): string[] {
    return QUICK_KEYS.slice();
  }

  quickOrderList(): string[] {
    const out: string[] = [];
    const keys = this.quickKeys();
    for (let i = 0; i < this.quickOrder.length; i++) {
      const key = this.quickOrder[i];
      if (keys.indexOf(key) >= 0 && out.indexOf(key) < 0) {
        out.push(key);
      }
    }
    for (let i = 0; i < keys.length; i++) {
      if (out.indexOf(keys[i]) < 0) {
        out.push(keys[i]);
      }
    }
    return out;
  }

  quickVisible(): string[] {
    const out: string[] = [];
    const keys = this.quickOrderList();
    for (let i = 0; i < keys.length; i++) {
      if (this.quickHidden.indexOf(keys[i]) < 0) {
        out.push(keys[i]);
      }
    }
    return out;
  }

  quickHiddenKeys(): string[] {
    const out: string[] = [];
    const keys = this.quickOrderList();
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
    this.markLayoutCustom();
    this.saveSettings();
  }

  quickMove(from: number, to: number): void {
    const list = this.quickOrderList().slice();
    if (from < 0 || from >= list.length || to < 0 || to >= list.length || from === to) {
      return;
    }
    const item = list.splice(from, 1)[0];
    list.splice(to, 0, item);
    this.quickOrder = list;
    this.markLayoutCustom();
    this.saveSettings();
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
    this.markLayoutCustom();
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
    this.markLayoutCustom();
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
    const feed = this.fileSize(dir + '/feed.json');
    const bg = this.fileSize(dir + '/background.img');
    const ics = this.fileSize(dir + '/export.ics');
    out.push({ key: 'live', label: this.text('cache_live', '联网缓存 live.json', 'Live cache live.json'), size: live });
    out.push({ key: 'feed', label: this.text('cache_feed', '每日快照 feed.json', 'Daily snapshot feed.json'), size: feed });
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
      this.liveCenterDetail = undefined;
      this.bumpStandings();
      this.invalidateMatches();
      this.recomputeHome();
    }
    if (kind === 'feed' || kind === 'all') {
      try {
        if (fileIo.accessSync(dir + '/feed.json')) {
          fileIo.unlinkSync(dir + '/feed.json');
        }
      } catch (error) {
        hilog.warn(DOMAIN, 'fc', 'clear feed cache failed');
      }
      this.feedTimelines = {};
      this.feedVersion = '';
      this.feedAt = '';
      this.feedAtMs = 0;
      this.feedState = '';
      this.feedMessage = '';
      this.feedDay = '';
      this.liveMatches = {};
      this.liveStandings = {};
      this.liveCenterDetail = undefined;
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
    this.bgAvailChecked = false;
    this.bgResCache = undefined;
    this.bgResKey = '';
    if (this.theme === 'wall') {
      this.refreshWallAccent(uri);
    }
    this.invalidatePalette();
    this.saveSettings();
  }

  bgFileAvailable(): boolean {
    if (this.bgUri.length === 0) {
      return false;
    }
    if (this.bgAvailChecked && this.bgAvailUri === this.bgUri) {
      return this.bgAvailValue;
    }
    const path = this.bgUri.replace('file://', '');
    let available = false;
    try {
      available = fileIo.accessSync(path);
    } catch (error) {
      available = false;
    }
    this.bgAvailChecked = true;
    this.bgAvailUri = this.bgUri;
    this.bgAvailValue = available;
    return available;
  }

  bgResolution(): McBgResolution {
    const available = this.bgFileAvailable();
    const key = `${this.bgSource}|${this.bgPreset}|${this.bgUri}|${available ? '1' : '0'}`;
    if (this.bgResCache !== undefined && this.bgResKey === key) {
      return this.bgResCache;
    }
    this.bgResCache = resolveBackground(this.bgSource, this.bgPreset, this.bgUri, available);
    this.bgResKey = key;
    return this.bgResCache;
  }

  clearBackground(): void {
    const ctx = this.ctx;
    if (ctx !== undefined) {
      const path = ctx.filesDir + '/background.img';
      try {
        if (fileIo.accessSync(path)) {
          fileIo.unlinkSync(path);
        }
      } catch (error) {
        hilog.warn(DOMAIN, 'matchday', 'clear background failed');
      }
    }
    this.bgUri = '';
    this.bgAvailChecked = false;
    this.bgResCache = undefined;
    this.bgResKey = '';
    if (this.bgSource === 'custom') {
      this.bgSource = 'preset';
    }
    if (this.theme === 'wall') {
      this.refreshWallAccent('');
    }
    this.invalidatePalette();
    this.saveSettings();
  }

  setAppearanceMode(mode: string): void {
    const next = sanitizeAppearanceMode(mode);
    this.appearanceMode = next;
    this.autoTheme = next === 'auto';
    this.invalidatePalette();
    this.syncAppearance();
    this.saveSettings();
  }

  setAccentMode(mode: string): void {
    this.accentMode = sanitizeAccentMode(mode);
    this.invalidatePalette();
    this.saveSettings();
  }

  setAccentHex(hex: string): void {
    this.accentHex = sanitizeAccentHex(hex);
    this.accentMode = 'preset';
    this.invalidatePalette();
    this.saveSettings();
  }

  setBgSource(source: string): void {
    this.bgSource = sanitizeBgSourceValue(source);
    this.invalidatePalette();
    this.saveSettings();
  }

  setBgPreset(preset: string): void {
    this.bgPreset = sanitizeBgPresetValue(preset);
    if (this.bgSource === 'theme') {
      this.bgSource = 'preset';
    }
    this.invalidatePalette();
    this.saveSettings();
  }

  setDensity(density: string): void {
    this.density = sanitizeDensityValue(density);
    this.saveSettings();
  }

  setLineHeightScale(scale: number): void {
    this.lineHeightScale = sanitizeLineHeightValue(scale);
    this.saveSettings();
  }

  setReduceMotion(value: boolean): void {
    this.reduceMotion = value;
    setReduceMotion(value);
    this.saveSettings();
  }

  setHaptic(value: boolean): void {
    this.haptic = value;
    setHapticEnabled(value);
    this.saveSettings();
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
    this.invalidatePalette();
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

  dockGuardUntil: number = 0;

  guardDock(): void {
    this.dockGuardUntil = Date.now() + 500;
  }

  holdDockOpen(): void {
    this.dockCollapsed = false;
    this.guardDock();
  }

  noteScrollStart(): void {
    if (this.scrollTimer !== -1) {
      clearTimeout(this.scrollTimer);
      this.scrollTimer = -1;
    }
    if (Date.now() < this.dockGuardUntil) {
      return;
    }
    if (this.dockMode === 'smart' && !this.dockCollapsed) {
      this.dockCollapsed = true;
    }
  }

  noteScrollStop(): void {
    if (this.scrollTimer !== -1) {
      clearTimeout(this.scrollTimer);
      this.scrollTimer = -1;
    }
  }
}

let storeInstance: AppStore | undefined = undefined;

export function store(): AppStore {
  if (storeInstance === undefined) {
    storeInstance = new AppStore();
  }
  return storeInstance;
}
