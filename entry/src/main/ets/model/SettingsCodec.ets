import { DOCK_MAX, MODULES, REFRESH_MAX_MINUTES, REFRESH_MIN_MINUTES } from './StoreConfig';

export interface McSettingsTarget {
  lang: string;
  theme: string;
  customBg: string;
  frosted: boolean;
  glass: number;
  glassStrength: number;
  cardOpacity: number;
  effectMode: string;
  imStyle: number;
  homeCards: string[];
  dockModules: string[];
  dockStyle: string;
  dockMode: string;
  dockGrip: boolean;
  bgVeilStrength: number;
  glow: boolean;
  nickname: string;
  avatarUri: string;
  avatarPreset: string;
  quickHidden: string[];
  followIds: string[];
  favMatches: string[];
  favNews: string[];
  favPlayers: string[];
  favCoaches: string[];
  recentViews: string[];
  searchHistory: string[];
  notifyMatch: boolean;
  notifyScore: boolean;
  notifyNews: boolean;
  notifyLiveView: boolean;
  quietStart: number;
  quietEnd: number;
  autoTheme: boolean;
  netRefresh: boolean;
  refreshMinutes: number;
  proxy: string;
  provider: string;
  mirror: string;
  readNews: string[];
  fontScale: number;
  homeId: string;
  bgUri: string;
  feedDay: string;
  feedVersion: string;
  feedAt: string;
  feedAtMs: number;
  eurCnyRate: number;
  eurCnyDate: string;
  seenHints: string[];

  refreshWallAccent(uri: string): void;

  applyColorMode(): void;

  applyFontScale(): void;
}

export interface McResetTarget extends McSettingsTarget {
  clearCache(kind: string): void;
}

function str(value: string | number | boolean | undefined, fallback: string): string {
  if (value === undefined) {
    return fallback;
  }
  return typeof value === 'string' ? value : `${value}`;
}

function num(value: string | number | boolean | undefined, fallback: number): number {
  if (value === undefined) {
    return fallback;
  }
  return typeof value === 'number' ? value : Number.parseFloat(`${value}`);
}

function bool(value: string | number | boolean | undefined, fallback: boolean): boolean {
  if (value === undefined) {
    return fallback;
  }
  return typeof value === 'boolean' ? value : `${value}` === 'true';
}

export function sanitizeDockModules(raw: string[]): string[] {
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

export function applyStoredSettings(target: McSettingsTarget, text: string): void {
  if (text.length === 0) {
    return;
  }
  try {
    const map = JSON.parse(text) as Record<string, string | number | boolean>;
    const rawLang = str(map['lang'], 'system');
    target.lang = rawLang === 'zh' || rawLang === 'en' ? rawLang : 'system';
    target.theme = str(map['theme'], 'paper');
    target.customBg = str(map['customBg'], '#EEF3E8');
    if (target.theme === 'wall' && target.bgUri.length > 0) {
      target.refreshWallAccent(target.bgUri);
    }
    target.frosted = bool(map['frosted'], true);
    const glassLevel = num(map['glass'], 2);
    target.glass = Number.isNaN(glassLevel) ? 2 : Math.min(3, Math.max(0, Math.round(glassLevel)));
    const strength = num(map['glassStrength'], 62);
    target.glassStrength = Number.isNaN(strength) ? 62 : Math.min(100, Math.max(0, Math.round(strength)));
    const cardAlpha = num(map['cardOpacity'], 100);
    target.cardOpacity = Number.isNaN(cardAlpha) ? 100 : Math.min(100, Math.max(50, Math.round(cardAlpha)));
    target.effectMode = str(map['effectMode'], 'synthetic');
    const imLevel = num(map['imStyle'], 1);
    target.imStyle = Number.isNaN(imLevel) ? 1 : Math.min(4, Math.max(0, Math.round(imLevel)));
    target.dockStyle = str(map['dockStyle'], 'float');
    const rawDockMode = str(map['dockMode'], '');
    if (rawDockMode === 'smart' || rawDockMode === 'orb' || rawDockMode === 'dock') {
      target.dockMode = rawDockMode;
    } else {
      const oldAuto = map['dockAutoHide'];
      target.dockMode = (oldAuto === false || oldAuto === 'false') ? 'dock' : 'smart';
    }
    target.dockGrip = bool(map['dockGrip'], true);
    const dockRaw = str(map['dockModules'], '');
    target.dockModules = sanitizeDockModules(dockRaw.length > 0 ? dockRaw.split('|') : []);
    const cardRaw = str(map['homeCards'], '');
    target.homeCards = cardRaw.length > 0 ? cardRaw.split('|') : [];
    target.bgVeilStrength = num(map['bgVeil'], 62);
    target.glow = bool(map['glow'], false);
    target.nickname = str(map['nickname'], '');
    target.avatarUri = str(map['avatar'], '');
    target.avatarPreset = str(map['avatarPreset'], '');
    const quickRaw = str(map['quickHide'], '');
    target.quickHidden = quickRaw.length > 0 ? quickRaw.split('|') : [];
    const followRaw = str(map['follow'], '');
    target.followIds = followRaw.length > 0 ? followRaw.split('|') : [];
    const favMatchRaw = str(map['favMatches'], '');
    target.favMatches = favMatchRaw.length > 0 ? favMatchRaw.split('|') : [];
    const favNewsRaw = str(map['favNews'], '');
    target.favNews = favNewsRaw.length > 0 ? favNewsRaw.split('|') : [];
    const favPlayersRaw = str(map['favPlayers'], '');
    target.favPlayers = favPlayersRaw.length > 0 ? favPlayersRaw.split('|') : [];
    const favCoachesRaw = str(map['favCoaches'], '');
    target.favCoaches = favCoachesRaw.length > 0 ? favCoachesRaw.split('|') : [];
    const recentRaw = str(map['recentViews'], '');
    target.recentViews = recentRaw.length > 0 ? recentRaw.split('|') : [];
    const searchRaw = str(map['searchHistory'], '');
    target.searchHistory = searchRaw.length > 0 ? searchRaw.split('|').slice(0, 8) : [];
    target.notifyMatch = bool(map['notifyMatch'], true);
    target.notifyScore = bool(map['notifyScore'], true);
    target.notifyNews = bool(map['notifyNews'], false);
    target.notifyLiveView = bool(map['notifyLiveView'], true);
    target.quietStart = num(map['quietStart'], 23);
    target.quietEnd = num(map['quietEnd'], 7);
    target.autoTheme = bool(map['autoTheme'], false);
    target.netRefresh = bool(map['netRefresh'], true);
    const refreshMins = num(map['refreshMinutes'], 10);
    target.refreshMinutes = Number.isNaN(refreshMins)
      ? 10
      : Math.min(REFRESH_MAX_MINUTES, Math.max(REFRESH_MIN_MINUTES, Math.round(refreshMins)));
    target.proxy = str(map['proxy'], '');
    const rawProvider = str(map['provider'], 'auto');
    target.provider = rawProvider === 'espn_mirror' ? 'auto' : rawProvider;
    target.mirror = str(map['mirror'], '');
    target.feedDay = str(map['feedDay'], '');
    target.feedVersion = str(map['feedVersion'], '');
    target.feedAt = str(map['feedAt'], '');
    const feedMs = num(map['feedAtMs'], 0);
    target.feedAtMs = Number.isNaN(feedMs) ? 0 : feedMs;
    const fxRate = num(map['eurCnyRate'], 7.8);
    target.eurCnyRate = Number.isNaN(fxRate) || fxRate < 1 || fxRate > 20 ? 7.8 : fxRate;
    target.eurCnyDate = str(map['eurCnyDate'], '');
    const hintRaw = str(map['seenHints'], '');
    target.seenHints = hintRaw.length > 0 ? hintRaw.split('|') : [];
    const readRaw = str(map['readNews'], '');
    target.readNews = readRaw.length > 0 ? readRaw.split('|') : [];
    const scale = num(map['fontScale'], 1);
    target.fontScale = Number.isNaN(scale) ? 1 : Math.min(1.2, Math.max(0.9, Math.round(scale * 10) / 10));
    target.applyColorMode();
    target.applyFontScale();
  } catch (error) {
    target.readNews = [];
  }
}

export function serializeSettings(target: McSettingsTarget): string {
  const map: Record<string, string | number | boolean> = {
    'lang': target.lang,
    'theme': target.theme,
    'customBg': target.customBg,
    'frosted': target.frosted,
    'glass': target.glass,
    'glassStrength': target.glassStrength,
    'cardOpacity': target.cardOpacity,
    'effectMode': target.effectMode,
    'imStyle': target.imStyle,
    'dockStyle': target.dockStyle,
    'dockModules': target.dockModules.join('|'),
    'dockMode': target.dockMode,
    'dockGrip': target.dockGrip,
    'homeCards': target.homeCards.join('|'),
    'bgVeil': `${target.bgVeilStrength}`,
    'glow': target.glow ? '1' : '0',
    'nickname': target.nickname,
    'avatar': target.avatarUri,
    'avatarPreset': target.avatarPreset,
    'quickHide': target.quickHidden.join('|'),
    'follow': target.followIds.join('|'),
    'favMatches': target.favMatches.join('|'),
    'favNews': target.favNews.join('|'),
    'favPlayers': target.favPlayers.join('|'),
    'favCoaches': target.favCoaches.join('|'),
    'recentViews': target.recentViews.join('|'),
    'searchHistory': target.searchHistory.join('|'),
    'notifyMatch': target.notifyMatch,
    'notifyScore': target.notifyScore,
    'notifyNews': target.notifyNews,
    'notifyLiveView': target.notifyLiveView,
    'quietStart': target.quietStart,
    'quietEnd': target.quietEnd,
    'autoTheme': target.autoTheme,
    'netRefresh': target.netRefresh,
    'refreshMinutes': target.refreshMinutes,
    'provider': target.provider,
    'mirror': target.mirror,
    'feedDay': target.feedDay,
    'feedVersion': target.feedVersion,
    'feedAt': target.feedAt,
    'feedAtMs': `${target.feedAtMs}`,
    'eurCnyRate': `${target.eurCnyRate}`,
    'eurCnyDate': target.eurCnyDate,
    'seenHints': target.seenHints.join('|'),
    'readNews': target.readNews.join('|'),
    'fontScale': `${target.fontScale}`,
  };
  return JSON.stringify(map);
}

export function resetAppearanceFields(target: McResetTarget): void {
  target.theme = 'paper';
  target.autoTheme = false;
  target.customBg = '#EEF3E8';
  target.frosted = true;
  target.glass = 2;
  target.glassStrength = 62;
  target.cardOpacity = 100;
  target.effectMode = 'synthetic';
  target.imStyle = 1;
  target.bgVeilStrength = 62;
  target.glow = false;
  target.dockStyle = 'float';
  target.dockMode = 'smart';
  target.dockGrip = true;
  target.dockModules = [];
  target.homeCards = [];
  target.quickHidden = [];
  target.fontScale = 1;
}

export function resetAllSettingsFields(target: McResetTarget, defaultHomeId: string): void {
  resetAppearanceFields(target);
  target.lang = 'system';
  target.netRefresh = true;
  target.refreshMinutes = 10;
  target.provider = 'auto';
  target.mirror = '';
  target.notifyMatch = true;
  target.notifyScore = true;
  target.notifyNews = false;
  target.notifyLiveView = true;
  target.quietStart = 23;
  target.quietEnd = 7;
  target.readNews = [];
  target.followIds = [];
  target.favMatches = [];
  target.favNews = [];
  target.favPlayers = [];
  target.favCoaches = [];
  target.recentViews = [];
  target.searchHistory = [];
  target.nickname = '';
  target.avatarUri = '';
  target.avatarPreset = '';
  target.homeId = defaultHomeId;
  target.feedDay = '';
  target.feedVersion = '';
  target.feedAt = '';
  target.feedAtMs = 0;
  target.eurCnyRate = 7.8;
  target.eurCnyDate = '';
  target.seenHints = [];
}
