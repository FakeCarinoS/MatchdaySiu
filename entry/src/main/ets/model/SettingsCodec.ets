import { HOME_CARDS, REFRESH_MAX_MINUTES, REFRESH_MIN_MINUTES } from './StoreConfig';
import {
  ACCENT_MODES,
  APPEARANCE_MODES,
  DEFAULT_ACCENT_HEX,
  sanitizeAccentHex,
  sanitizeAccentMode,
  sanitizeAppearanceMode,
  sanitizeHex,
  THEME_IDS,
} from '../common/Theme';
import { DENSITY_OPTIONS, normalizeLineHeight } from '../common/VisualTokens';
import { BG_PRESET_IDS, BG_SOURCES, DEFAULT_BG_PRESET } from '../common/Backgrounds';
import {
  SCHEMA_VERSION,
  SETTING_DEFAULTS_STR,
  getDefaultBool,
  getDefaultNum,
  getDefaultStr,
  isPortableKey,
  joinPipeList,
  LAYOUT_PRESET_VALID,
  parsePipeList,
  sanitizeBool,
  sanitizeDockModuleList,
  sanitizeEnum,
  sanitizeHomeCardList,
  sanitizeNumber,
  sanitizeQuickHiddenList,
  sanitizeQuickOrderList,
  sanitizeText,
} from './SettingSchema';

export const EXPORT_KIND: string = 'matchdaysiu-settings';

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
  appearanceMode: string;
  accentMode: string;
  accentHex: string;
  bgSource: string;
  bgPreset: string;
  density: string;
  lineHeightScale: number;
  reduceMotion: boolean;
  haptic: boolean;
  layoutPreset: string;
  quickOrder: string[];

  refreshWallAccent(uri: string): void;

  applyColorMode(): void;

  applyFontScale(): void;

  syncAppearance(): void;
}

export interface McResetTarget extends McSettingsTarget {
  clearCache(kind: string): void;
}

export interface McPortablePayload {
  schemaVersion: number;
  kind: string;
  settings: Record<string, string | number | boolean>;
}

export interface McImportResult {
  ok: boolean;
  applied: number;
  ignored: string[];
  adjusted: string[];
  error: string;
}

interface McPortableRaw {
  schemaVersion?: number;
  kind?: string;
  settings?: Record<string, string | number | boolean>;
}

function numberStatus(raw: string | number | boolean | undefined, min: number, max: number): string {
  if (raw === undefined) {
    return 'ignored';
  }
  if (typeof raw === 'number') {
    if (Number.isNaN(raw) || raw < min || raw > max) {
      return 'adjusted';
    }
    return 'applied';
  }
  if (typeof raw === 'string') {
    const value = Number.parseFloat(raw);
    if (Number.isNaN(value) || value < min || value > max) {
      return 'adjusted';
    }
    return 'applied';
  }
  return 'adjusted';
}

function boolStatus(raw: string | number | boolean | undefined): string {
  if (raw === undefined) {
    return 'ignored';
  }
  if (typeof raw === 'boolean') {
    return 'applied';
  }
  if (typeof raw === 'number') {
    return raw === 1 || raw === 0 ? 'applied' : 'adjusted';
  }
  const text = `${raw}`.trim().toLowerCase();
  if (text === 'true' || text === 'false' || text === '1' || text === '0' || text === 'yes' || text === 'no'
    || text === 'on' || text === 'off') {
    return 'applied';
  }
  return 'adjusted';
}

function enumStatus(raw: string | number | boolean | undefined, allowed: string[]): string {
  if (raw === undefined) {
    return 'ignored';
  }
  const text = `${raw}`;
  return allowed.indexOf(text) >= 0 ? 'applied' : 'adjusted';
}

export function sanitizeDockModules(raw: string[]): string[] {
  return sanitizeDockModuleList(raw);
}

function applyKeyValue(target: McSettingsTarget, key: string, raw: string | number | boolean | undefined): string {
  if (raw === undefined) {
    return 'ignored';
  }
  if (key === 'lang') {
    const status = enumStatus(raw, ['system', 'zh', 'en']);
    target.lang = sanitizeEnum(raw, ['system', 'zh', 'en'], getDefaultStr('lang', 'system'));
    return status;
  }
  if (key === 'theme') {
    const status = enumStatus(raw, THEME_IDS);
    target.theme = sanitizeEnum(raw, THEME_IDS, 'paper');
    return status;
  }
  if (key === 'customBg') {
    target.customBg = sanitizeHex(sanitizeText(raw, '#EEF3E8'), '#EEF3E8');
    return 'applied';
  }
  if (key === 'appearanceMode') {
    const status = enumStatus(raw, APPEARANCE_MODES);
    target.appearanceMode = sanitizeAppearanceMode(sanitizeText(raw, getDefaultStr('appearanceMode', 'light')));
    return status;
  }
  if (key === 'autoTheme') {
    const status = boolStatus(raw);
    target.autoTheme = sanitizeBool(raw, getDefaultBool('autoTheme', false));
    return status;
  }
  if (key === 'accentMode') {
    const status = enumStatus(raw, ACCENT_MODES);
    target.accentMode = sanitizeAccentMode(sanitizeText(raw, getDefaultStr('accentMode', 'theme')));
    return status;
  }
  if (key === 'accentHex') {
    const text = sanitizeText(raw, DEFAULT_ACCENT_HEX);
    const valid = sanitizeHex(text, '');
    target.accentHex = valid.length > 0 ? sanitizeAccentHex(text) : DEFAULT_ACCENT_HEX;
    return valid.length > 0 ? 'applied' : 'adjusted';
  }
  if (key === 'bgSource') {
    const status = enumStatus(raw, BG_SOURCES);
    target.bgSource = sanitizeEnum(raw, BG_SOURCES, getDefaultStr('bgSource', 'theme'));
    return status;
  }
  if (key === 'bgPreset') {
    const status = enumStatus(raw, BG_PRESET_IDS);
    target.bgPreset = sanitizeEnum(raw, BG_PRESET_IDS, DEFAULT_BG_PRESET);
    return status;
  }
  if (key === 'bgVeil') {
    const status = numberStatus(raw, 0, 100);
    target.bgVeilStrength = sanitizeNumber(raw, 0, 100, getDefaultNum('bgVeil', 62), true);
    return status;
  }
  if (key === 'glow') {
    const status = boolStatus(raw);
    target.glow = sanitizeBool(raw, getDefaultBool('glow', false));
    return status;
  }
  if (key === 'frosted') {
    const status = boolStatus(raw);
    target.frosted = sanitizeBool(raw, getDefaultBool('frosted', true));
    return status;
  }
  if (key === 'glass') {
    const status = numberStatus(raw, 0, 3);
    target.glass = sanitizeNumber(raw, 0, 3, getDefaultNum('glass', 2), true);
    return status;
  }
  if (key === 'glassStrength') {
    const status = numberStatus(raw, 0, 100);
    target.glassStrength = sanitizeNumber(raw, 0, 100, getDefaultNum('glassStrength', 62), true);
    return status;
  }
  if (key === 'cardOpacity') {
    const status = numberStatus(raw, 50, 100);
    target.cardOpacity = sanitizeNumber(raw, 50, 100, getDefaultNum('cardOpacity', 100), true);
    return status;
  }
  if (key === 'effectMode') {
    const status = enumStatus(raw, ['synthetic', 'native']);
    target.effectMode = sanitizeEnum(raw, ['synthetic', 'native'], getDefaultStr('effectMode', 'synthetic'));
    return status;
  }
  if (key === 'imStyle') {
    const status = numberStatus(raw, 0, 4);
    target.imStyle = sanitizeNumber(raw, 0, 4, getDefaultNum('imStyle', 1), true);
    return status;
  }
  if (key === 'fontScale') {
    const status = numberStatus(raw, 0.9, 1.2);
    target.fontScale = Math.round(sanitizeNumber(raw, 0.9, 1.2, getDefaultNum('fontScale', 1), false) * 10) / 10;
    return status;
  }
  if (key === 'density') {
    const status = enumStatus(raw, DENSITY_OPTIONS);
    target.density = sanitizeEnum(raw, DENSITY_OPTIONS, getDefaultStr('density', 'standard'));
    return status;
  }
  if (key === 'lineHeightScale') {
    const status = numberStatus(raw, 1.0, 1.3);
    target.lineHeightScale = normalizeLineHeight(sanitizeNumber(raw, 1.0, 1.3, getDefaultNum('lineHeightScale', 1), false));
    return status;
  }
  if (key === 'reduceMotion') {
    const status = boolStatus(raw);
    target.reduceMotion = sanitizeBool(raw, getDefaultBool('reduceMotion', false));
    return status;
  }
  if (key === 'haptic') {
    const status = boolStatus(raw);
    target.haptic = sanitizeBool(raw, getDefaultBool('haptic', true));
    return status;
  }
  if (key === 'homeCards') {
    const rawList = parsePipeList(sanitizeText(raw, ''));
    target.homeCards = sanitizeHomeCardList(rawList);
    return 'applied';
  }
  if (key === 'dockModules') {
    const rawList = parsePipeList(sanitizeText(raw, ''));
    target.dockModules = sanitizeDockModuleList(rawList);
    return 'applied';
  }
  if (key === 'dockStyle') {
    const text = sanitizeText(raw, 'float');
    target.dockStyle = text.length > 0 ? text : 'float';
    return 'applied';
  }
  if (key === 'dockMode') {
    const status = enumStatus(raw, ['smart', 'orb', 'dock']);
    target.dockMode = sanitizeEnum(raw, ['smart', 'orb', 'dock'], getDefaultStr('dockMode', 'smart'));
    return status;
  }
  if (key === 'dockGrip') {
    const status = boolStatus(raw);
    target.dockGrip = sanitizeBool(raw, getDefaultBool('dockGrip', true));
    return status;
  }
  if (key === 'quickHide') {
    const rawList = parsePipeList(sanitizeText(raw, ''));
    target.quickHidden = sanitizeQuickHiddenList(rawList);
    return 'applied';
  }
  if (key === 'quickOrder') {
    const rawList = parsePipeList(sanitizeText(raw, ''));
    target.quickOrder = sanitizeQuickOrderList(rawList);
    return 'applied';
  }
  if (key === 'layoutPreset') {
    const status = enumStatus(raw, LAYOUT_PRESET_VALID);
    target.layoutPreset = sanitizeEnum(raw, LAYOUT_PRESET_VALID, getDefaultStr('layoutPreset', 'custom'));
    return status;
  }
  if (key === 'notifyMatch') {
    const status = boolStatus(raw);
    target.notifyMatch = sanitizeBool(raw, getDefaultBool('notifyMatch', true));
    return status;
  }
  if (key === 'notifyScore') {
    const status = boolStatus(raw);
    target.notifyScore = sanitizeBool(raw, getDefaultBool('notifyScore', true));
    return status;
  }
  if (key === 'notifyNews') {
    const status = boolStatus(raw);
    target.notifyNews = sanitizeBool(raw, getDefaultBool('notifyNews', false));
    return status;
  }
  if (key === 'notifyLiveView') {
    const status = boolStatus(raw);
    target.notifyLiveView = sanitizeBool(raw, getDefaultBool('notifyLiveView', true));
    return status;
  }
  if (key === 'quietStart') {
    const status = numberStatus(raw, 0, 23);
    target.quietStart = sanitizeNumber(raw, 0, 23, getDefaultNum('quietStart', 23), true);
    return status;
  }
  if (key === 'quietEnd') {
    const status = numberStatus(raw, 0, 23);
    target.quietEnd = sanitizeNumber(raw, 0, 23, getDefaultNum('quietEnd', 7), true);
    return status;
  }
  if (key === 'netRefresh') {
    const status = boolStatus(raw);
    target.netRefresh = sanitizeBool(raw, getDefaultBool('netRefresh', true));
    return status;
  }
  if (key === 'refreshMinutes') {
    const status = numberStatus(raw, REFRESH_MIN_MINUTES, REFRESH_MAX_MINUTES);
    target.refreshMinutes = sanitizeNumber(raw, REFRESH_MIN_MINUTES, REFRESH_MAX_MINUTES,
      getDefaultNum('refreshMinutes', 10), true);
    return status;
  }
  if (key === 'proxy') {
    target.proxy = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'provider') {
    const text = sanitizeText(raw, 'auto');
    if (text === 'espn_mirror') {
      target.provider = 'auto';
      return 'applied';
    }
    const status = enumStatus(raw, ['auto', 'espn', 'mirror']);
    target.provider = sanitizeEnum(raw, ['auto', 'espn', 'mirror'], getDefaultStr('provider', 'auto'));
    return status === 'applied' || text === 'espn_mirror' ? 'applied' : 'adjusted';
  }
  if (key === 'mirror') {
    target.mirror = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'homeId') {
    const text = sanitizeText(raw, getDefaultStr('homeId', '83'));
    target.homeId = text.length > 0 ? text : getDefaultStr('homeId', '83');
    return 'applied';
  }
  if (key === 'nickname') {
    target.nickname = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'avatar') {
    target.avatarUri = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'avatarPreset') {
    target.avatarPreset = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'bgUri') {
    target.bgUri = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'follow') {
    target.followIds = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'favMatches') {
    target.favMatches = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'favNews') {
    target.favNews = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'favPlayers') {
    target.favPlayers = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'favCoaches') {
    target.favCoaches = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'recentViews') {
    target.recentViews = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'searchHistory') {
    const list = parsePipeList(sanitizeText(raw, ''));
    target.searchHistory = list.length > 8 ? list.slice(0, 8) : list;
    return 'applied';
  }
  if (key === 'readNews') {
    target.readNews = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'seenHints') {
    target.seenHints = parsePipeList(sanitizeText(raw, ''));
    return 'applied';
  }
  if (key === 'feedDay') {
    target.feedDay = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'feedVersion') {
    target.feedVersion = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'feedAt') {
    target.feedAt = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'feedAtMs') {
    const status = numberStatus(raw, 0, Number.MAX_SAFE_INTEGER);
    target.feedAtMs = sanitizeNumber(raw, 0, Number.MAX_SAFE_INTEGER, 0, false);
    return status;
  }
  if (key === 'eurCnyRate') {
    const status = numberStatus(raw, 1, 20);
    target.eurCnyRate = sanitizeNumber(raw, 1, 20, getDefaultNum('eurCnyRate', 7.8), false);
    return status;
  }
  if (key === 'eurCnyDate') {
    target.eurCnyDate = sanitizeText(raw, '');
    return 'applied';
  }
  if (key === 'schemaVersion') {
    return 'ignored';
  }
  return 'ignored';
}

function deriveAppearanceMode(map: Record<string, string | number | boolean>): string {
  const auto = sanitizeBool(map['autoTheme'], false);
  if (auto) {
    return 'auto';
  }
  const theme = sanitizeEnum(map['theme'], THEME_IDS, 'paper');
  if (theme === 'night') {
    return 'dark';
  }
  return 'light';
}

export function applyStoredSettings(target: McSettingsTarget, text: string): void {
  if (text.length === 0) {
    return;
  }
  let map: Record<string, string | number | boolean>;
  try {
    const parsed = JSON.parse(text) as Record<string, string | number | boolean>;
    if (parsed === null || parsed === undefined) {
      return;
    }
    map = parsed;
  } catch (error) {
    return;
  }
  try {
    const keys = Object.keys(map);
    const versionRaw = map['schemaVersion'];
    const version = versionRaw === undefined ? 1 : sanitizeNumber(versionRaw, 0, 999, 1, false);
    for (let i = 0; i < keys.length; i++) {
      const key = keys[i];
      if (key === 'dockAutoHide' || key === 'appearanceMode' || key === 'schemaVersion') {
        continue;
      }
      applyKeyValue(target, key, map[key]);
    }
    const hasAppearance = Object.keys(map).indexOf('appearanceMode') >= 0;
    if (version < SCHEMA_VERSION || !hasAppearance) {
      if (hasAppearance) {
        target.appearanceMode = sanitizeAppearanceMode(sanitizeText(map['appearanceMode'], 'light'));
      } else {
        target.appearanceMode = deriveAppearanceMode(map);
      }
    } else {
      target.appearanceMode = sanitizeAppearanceMode(sanitizeText(map['appearanceMode'], 'light'));
    }
    if (Object.keys(map).indexOf('dockMode') < 0) {
      const oldAuto = map['dockAutoHide'];
      if (oldAuto !== undefined) {
        target.dockMode = sanitizeBool(oldAuto, true) ? 'smart' : 'dock';
      }
    }
    target.autoTheme = target.appearanceMode === 'auto';
    if (target.theme === 'wall' && target.bgUri.length > 0) {
      target.refreshWallAccent(target.bgUri);
    }
    target.applyColorMode();
    target.applyFontScale();
    target.syncAppearance();
  } catch (error) {
    return;
  }
}

export function serializeSettings(target: McSettingsTarget): string {
  const map: Record<string, string | number | boolean> = {
    'schemaVersion': SCHEMA_VERSION,
    'lang': target.lang,
    'theme': target.theme,
    'customBg': target.customBg,
    'appearanceMode': target.appearanceMode,
    'autoTheme': target.autoTheme,
    'accentMode': target.accentMode,
    'accentHex': target.accentHex,
    'bgSource': target.bgSource,
    'bgPreset': target.bgPreset,
    'bgVeil': target.bgVeilStrength,
    'glow': target.glow,
    'frosted': target.frosted,
    'glass': target.glass,
    'glassStrength': target.glassStrength,
    'cardOpacity': target.cardOpacity,
    'effectMode': target.effectMode,
    'imStyle': target.imStyle,
    'fontScale': target.fontScale,
    'density': target.density,
    'lineHeightScale': target.lineHeightScale,
    'reduceMotion': target.reduceMotion,
    'haptic': target.haptic,
    'homeCards': joinPipeList(target.homeCards),
    'dockModules': joinPipeList(target.dockModules),
    'dockStyle': target.dockStyle,
    'dockMode': target.dockMode,
    'dockGrip': target.dockGrip,
    'quickHide': joinPipeList(target.quickHidden),
    'quickOrder': joinPipeList(target.quickOrder),
    'layoutPreset': target.layoutPreset,
    'notifyMatch': target.notifyMatch,
    'notifyScore': target.notifyScore,
    'notifyNews': target.notifyNews,
    'notifyLiveView': target.notifyLiveView,
    'quietStart': target.quietStart,
    'quietEnd': target.quietEnd,
    'netRefresh': target.netRefresh,
    'refreshMinutes': target.refreshMinutes,
    'proxy': target.proxy,
    'provider': target.provider,
    'mirror': target.mirror,
    'homeId': target.homeId,
    'nickname': target.nickname,
    'avatar': target.avatarUri,
    'avatarPreset': target.avatarPreset,
    'bgUri': target.bgUri,
    'follow': joinPipeList(target.followIds),
    'favMatches': joinPipeList(target.favMatches),
    'favNews': joinPipeList(target.favNews),
    'favPlayers': joinPipeList(target.favPlayers),
    'favCoaches': joinPipeList(target.favCoaches),
    'recentViews': joinPipeList(target.recentViews),
    'searchHistory': joinPipeList(target.searchHistory),
    'readNews': joinPipeList(target.readNews),
    'seenHints': joinPipeList(target.seenHints),
    'feedDay': target.feedDay,
    'feedVersion': target.feedVersion,
    'feedAt': target.feedAt,
    'feedAtMs': target.feedAtMs,
    'eurCnyRate': target.eurCnyRate,
    'eurCnyDate': target.eurCnyDate,
  };
  return JSON.stringify(map);
}

export function exportPortableSettings(target: McSettingsTarget): string {
  const full = JSON.parse(serializeSettings(target)) as Record<string, string | number | boolean>;
  const out: Record<string, string | number | boolean> = {};
  const keys = Object.keys(full);
  for (let i = 0; i < keys.length; i++) {
    const key = keys[i];
    if (isPortableKey(key)) {
      out[key] = full[key];
    }
  }
  const payload: McPortablePayload = {
    schemaVersion: SCHEMA_VERSION,
    kind: EXPORT_KIND,
    settings: out,
  };
  return JSON.stringify(payload);
}

function importResult(ok: boolean, applied: number, ignored: string[], adjusted: string[], error: string): McImportResult {
  return {
    ok: ok,
    applied: applied,
    ignored: ignored,
    adjusted: adjusted,
    error: error,
  };
}

export function importPortableSettings(target: McSettingsTarget, text: string): McImportResult {
  const trimmed = text.trim();
  if (trimmed.length === 0) {
    return importResult(false, 0, [], [], 'empty');
  }
  let parsed: McPortableRaw;
  try {
    parsed = JSON.parse(trimmed) as McPortableRaw;
  } catch (error) {
    return importResult(false, 0, [], [], 'invalid_json');
  }
  if (parsed === null || parsed === undefined) {
    return importResult(false, 0, [], [], 'invalid_format');
  }
  const kind = typeof parsed.kind === 'string' ? parsed.kind : '';
  if (kind !== EXPORT_KIND) {
    return importResult(false, 0, [], [], 'wrong_kind');
  }
  const version = typeof parsed.schemaVersion === 'number' ? parsed.schemaVersion : 0;
  if (version < 1) {
    return importResult(false, 0, [], [], 'invalid_format');
  }
  if (version > SCHEMA_VERSION) {
    return importResult(false, 0, [], [], 'unsupported_version');
  }
  const settings = parsed.settings;
  if (settings === undefined || settings === null) {
    return importResult(false, 0, [], [], 'invalid_format');
  }
  const keys = Object.keys(settings);
  let applied = 0;
  const ignored: string[] = [];
  const adjusted: string[] = [];
  try {
    for (let i = 0; i < keys.length; i++) {
      const key = keys[i];
      if (!isPortableKey(key)) {
        ignored.push(key);
        continue;
      }
      const status = applyKeyValue(target, key, settings[key]);
      if (status === 'ignored') {
        ignored.push(key);
      } else if (status === 'adjusted') {
        adjusted.push(key);
        applied += 1;
      } else {
        applied += 1;
      }
    }
    target.autoTheme = target.appearanceMode === 'auto';
    if (target.theme === 'wall' && target.bgUri.length > 0) {
      target.refreshWallAccent(target.bgUri);
    }
    target.applyColorMode();
    target.applyFontScale();
    target.syncAppearance();
  } catch (error) {
    return importResult(false, applied, ignored, adjusted, 'apply_failed');
  }
  return importResult(true, applied, ignored, adjusted, '');
}

export function resetAppearanceFields(target: McResetTarget): void {
  target.theme = getDefaultStr('theme', 'paper');
  target.appearanceMode = getDefaultStr('appearanceMode', 'light');
  target.autoTheme = false;
  target.customBg = SETTING_DEFAULTS_STR['customBg'] ?? '#EEF3E8';
  target.accentMode = getDefaultStr('accentMode', 'theme');
  target.accentHex = getDefaultStr('accentHex', DEFAULT_ACCENT_HEX);
  target.bgSource = getDefaultStr('bgSource', 'theme');
  target.bgPreset = getDefaultStr('bgPreset', DEFAULT_BG_PRESET);
  target.bgVeilStrength = getDefaultNum('bgVeil', 62);
  target.frosted = getDefaultBool('frosted', true);
  target.glass = getDefaultNum('glass', 2);
  target.glassStrength = getDefaultNum('glassStrength', 62);
  target.cardOpacity = getDefaultNum('cardOpacity', 100);
  target.effectMode = getDefaultStr('effectMode', 'synthetic');
  target.imStyle = getDefaultNum('imStyle', 1);
  target.glow = getDefaultBool('glow', false);
  target.fontScale = getDefaultNum('fontScale', 1);
  target.density = getDefaultStr('density', 'standard');
  target.lineHeightScale = getDefaultNum('lineHeightScale', 1);
  target.reduceMotion = getDefaultBool('reduceMotion', false);
  target.haptic = getDefaultBool('haptic', true);
}

export function resetLayoutFields(target: McResetTarget): void {
  target.homeCards = HOME_CARDS.slice();
  target.dockModules = ['fixtures', 'standings', 'squad'];
  target.dockStyle = 'float';
  target.dockMode = 'smart';
  target.dockGrip = true;
  target.quickHidden = [];
  target.quickOrder = [];
  target.layoutPreset = 'default';
}

export function resetAllSettingsFields(target: McResetTarget, defaultHomeId: string): void {
  resetAppearanceFields(target);
  target.homeCards = [];
  target.dockModules = [];
  target.dockStyle = getDefaultStr('dockStyle', 'float');
  target.dockMode = getDefaultStr('dockMode', 'smart');
  target.dockGrip = getDefaultBool('dockGrip', true);
  target.quickHidden = [];
  target.quickOrder = [];
  target.layoutPreset = getDefaultStr('layoutPreset', 'custom');
  target.lang = 'system';
  target.netRefresh = true;
  target.refreshMinutes = 10;
  target.proxy = '';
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
