import { describe, expect, it } from '@ohos/hypium';
import { icsAlarm, icsDayAfter, icsEscape, icsFold, icsParse, icsPlus, icsStamp } from '../main/ets/service/IcsFormat';
import {
  cleanCustomDisplay,
  customNameFor,
  listCustomNames,
  nameKey,
  playerNameFrom,
  putCustomName,
  removeCustomName,
} from '../main/ets/model/NameCatalog';
import { CustomNameOverrides, McNamesFile, McZhNamesFile } from '../main/ets/model/Types';
import {
  APPEARANCE_MODES,
  ACCENT_MODES,
  DEFAULT_ACCENT_HEX,
  McAccentInput,
  McPalette,
  accentPresets,
  bestOnAccent,
  contrastRatio,
  resolveAccentPalette,
  resolveThemeMode,
  resolveThemePalette,
  sanitizeAccentHex,
  sanitizeHex,
  themeSpecs,
  withAlpha,
} from '../main/ets/common/Theme';
import {
  computeBgBlur,
  computeBgVeil,
  computeCardBlur,
  computeCardEffect,
  computeEdgeColor,
  computeSurface,
  computeSurfaceSoft,
  computeSurfaceStrong,
  surfaceConfigOf,
} from '../main/ets/common/SurfaceEngine';
import {
  DENSITY_OPTIONS,
  LINE_HEIGHT_OPTIONS,
  densitySpec,
  fontSizeOf,
  lineHeightOf,
  lineHeightMultiple,
  normalizeLineHeight,
  sanitizeDensity,
  sanitizeFontScale,
  visualTokens,
} from '../main/ets/common/VisualTokens';
import {
  isHapticEnabled,
  isReduceMotion,
  motionCurveFor,
  motionDuration,
  setHapticEnabled,
  setReduceMotion,
} from '../main/ets/common/MotionPrefs';
import {
  BG_PRESET_IDS,
  BG_SOURCES,
  DEFAULT_BG_PRESET,
  bgPresetById,
  bgPresets,
  resolveBackground,
  sanitizeBgPreset,
  sanitizeBgSource,
} from '../main/ets/common/Backgrounds';
import {
  LAYOUT_PRESET_VALID,
  allSettingKeys,
  getDefaultBool,
  getDefaultNum,
  getDefaultStr,
  isPortableKey,
  keysForReset,
  parsePipeList,
  portableKeys,
  sanitizeBool,
  sanitizeDockModuleList,
  sanitizeHomeCardList,
  sanitizeNumber,
  sanitizeQuickHiddenList,
  sanitizeQuickOrderList,
  searchSettingDefs,
  settingDefByKey,
  settingDefs,
} from '../main/ets/model/SettingSchema';
import {
  EXPORT_KIND,
  McImportResult,
  McPortablePayload,
  McResetTarget,
  McSettingsTarget,
  applyStoredSettings,
  exportPortableSettings,
  importPortableSettings,
  resetAllSettingsFields,
  resetAppearanceFields,
  resetLayoutFields,
  serializeSettings,
} from '../main/ets/model/SettingsCodec';
import {
  HOME_CARDS,
  LAYOUT_PRESET_IDS,
  MODULES,
  QUICK_KEYS,
  layoutPresetById,
  layoutPresets,
} from '../main/ets/model/StoreConfig';

class MockSettingsTarget implements McResetTarget {
  lang: string = 'system';
  theme: string = 'paper';
  customBg: string = '#EEF3E8';
  frosted: boolean = true;
  glass: number = 2;
  glassStrength: number = 62;
  cardOpacity: number = 100;
  effectMode: string = 'synthetic';
  imStyle: number = 1;
  homeCards: string[] = [];
  dockModules: string[] = [];
  dockStyle: string = 'float';
  dockMode: string = 'smart';
  dockGrip: boolean = true;
  bgVeilStrength: number = 62;
  glow: boolean = false;
  nickname: string = '';
  avatarUri: string = '';
  avatarPreset: string = '';
  quickHidden: string[] = [];
  followIds: string[] = [];
  favMatches: string[] = [];
  favNews: string[] = [];
  favPlayers: string[] = [];
  favCoaches: string[] = [];
  recentViews: string[] = [];
  searchHistory: string[] = [];
  notifyMatch: boolean = true;
  notifyScore: boolean = true;
  notifyNews: boolean = false;
  notifyLiveView: boolean = true;
  quietStart: number = 23;
  quietEnd: number = 7;
  autoTheme: boolean = false;
  netRefresh: boolean = true;
  refreshMinutes: number = 10;
  proxy: string = '';
  provider: string = 'auto';
  mirror: string = '';
  readNews: string[] = [];
  fontScale: number = 1;
  homeId: string = '83';
  bgUri: string = '';
  feedDay: string = '';
  feedVersion: string = '';
  feedAt: string = '';
  feedAtMs: number = 0;
  eurCnyRate: number = 7.8;
  eurCnyDate: string = '';
  seenHints: string[] = [];
  appearanceMode: string = 'light';
  accentMode: string = 'theme';
  accentHex: string = DEFAULT_ACCENT_HEX;
  bgSource: string = 'theme';
  bgPreset: string = DEFAULT_BG_PRESET;
  density: string = 'standard';
  lineHeightScale: number = 1;
  reduceMotion: boolean = false;
  haptic: boolean = true;
  layoutPreset: string = 'custom';
  quickOrder: string[] = [];

  refreshWallAccent(uri: string): void {
    this.bgUri = uri;
  }

  applyColorMode(): void {
  }

  applyFontScale(): void {
  }

  syncAppearance(): void {
  }

  clearCache(kind: string): void {
  }
}

function paletteCompleteness(p: McPalette): boolean {
  const values: string[] = [p.bg, p.card, p.cardSoft, p.ink, p.inkSoft, p.muted, p.line, p.accent, p.accentSoft,
    p.navBg, p.navActive, p.heroBg, p.heroInk, p.chip, p.success, p.warning, p.danger, p.info, p.onAccent, p.scrim,
    p.shadow];
  for (let i = 0; i < values.length; i++) {
    if (values[i].length < 4 || values[i].charAt(0) !== '#') {
      return false;
    }
  }
  return true;
}

export default function localUnitTest(): void {
  describe('IcsFormatTest', () => {
    it('escapes special characters', 0, () => {
      expect(icsEscape('a;b,c\\d\ne')).assertEqual('a\\;b\\,c\\\\d\\ne');
    });

    it('formats UTC timestamp', 0, () => {
      expect(icsStamp(Date.UTC(2026, 11, 24, 13, 5, 9))).assertEqual('20261224T130509Z');
    });

    it('parses and adds hours', 0, () => {
      expect(icsParse('20261224T130000Z')).assertEqual(Date.UTC(2026, 11, 24, 13, 0, 0));
      expect(icsParse('bad')).assertEqual(0);
      expect(icsPlus('20261224T130000Z', 2)).assertEqual('20261224T150000Z');
    });

    it('computes the next day across month end', 0, () => {
      expect(icsDayAfter('20261231')).assertEqual('20270101');
      expect(icsDayAfter('202612')).assertEqual('202612');
    });

    it('skips alarms for past matches', 0, () => {
      expect(icsAlarm('20200101T000000Z')).assertEqual('');
      expect(icsAlarm('')).assertEqual('');
    });

    it('folds long lines with continuation space', 0, () => {
      const short = 'SUMMARY:short';
      expect(icsFold(short)).assertEqual(short);
      const long = `SUMMARY:${'x'.repeat(200)}`;
      const folded = icsFold(long);
      expect(folded.length > long.length).assertTrue();
      expect(folded.includes('\r\n ')).assertTrue();
    });
  });

  describe('NameCatalogTest', () => {
    it('normalizes accents and punctuation', 0, () => {
      expect(nameKey('Pedro González-López')).assertEqual('pedro gonzalez lopez');
      expect(nameKey('  O\'Neil.  ')).assertEqual('o neil');
    });

    it('sanitizes custom display names', 0, () => {
      expect(cleanCustomDisplay('  a\nb\tc  ')).assertEqual('a b c');
      expect(cleanCustomDisplay('123456789012345678901234567890')).assertEqual('123456789012345678901234');
    });

    it('prefers id override then alias override', 0, () => {
      const empty: CustomNameOverrides = { version: 1, byId: {}, byAlias: {} };
      const withId = putCustomName(empty, 'p1', 'Pedro González', '佩德罗', 100);
      expect(customNameFor(withId, 'p1', 'Pedro González')).assertEqual('佩德罗');
      expect(customNameFor(withId, '', 'pedro gonzalez')).assertEqual('佩德罗');
      expect(customNameFor(withId, 'p2', 'Other')).assertEqual('');
      const removed = removeCustomName(withId, 'p1', 'Pedro González');
      expect(customNameFor(removed, 'p1', 'Pedro González')).assertEqual('');
      expect(listCustomNames(withId).length).assertEqual(1);
    });

    it('resolves player names with fallback chain', 0, () => {
      const overrides: CustomNameOverrides = { version: 1, byId: {}, byAlias: {} };
      const names: McNamesFile = { players: {}, aliases: {} };
      const zh: McZhNamesFile = { players: { 'p1': '佩德里' }, aliases: {}, coaches: {}, clubs: {} };
      expect(playerNameFrom('p1', 'Pedri', overrides, names, zh, true)).assertEqual('佩德里');
      expect(playerNameFrom('p1', 'Pedri', overrides, names, zh, false)).assertEqual('Pedri');
      const custom = putCustomName(overrides, 'p1', 'Pedri', '小佩', 1);
      expect(playerNameFrom('p1', 'Pedri', custom, names, zh, false)).assertEqual('小佩');
    });
  });

  describe('ThemeSurfaceTest', () => {
    it('provides complete light and dark palettes for every builtin theme', 0, () => {
      const specs = themeSpecs();
      expect(specs.length >= 5).assertTrue();
      for (let i = 0; i < specs.length; i++) {
        expect(paletteCompleteness(specs[i].light)).assertTrue();
        expect(paletteCompleteness(specs[i].dark)).assertTrue();
        expect(specs[i].light.bg === specs[i].dark.bg).assertFalse();
      }
    });

    it('resolves appearance mode against system dark', 0, () => {
      expect(resolveThemeMode('auto', true)).assertEqual('dark');
      expect(resolveThemeMode('auto', false)).assertEqual('light');
      expect(resolveThemeMode('light', true)).assertEqual('light');
      expect(resolveThemeMode('dark', false)).assertEqual('dark');
      expect(resolveThemeMode('bogus', true)).assertEqual('light');
    });

    it('resolves paired palettes for every builtin theme', 0, () => {
      const specs = themeSpecs();
      for (let i = 0; i < specs.length; i++) {
        const light = resolveThemePalette(specs[i].id, 'light', true, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B');
        const dark = resolveThemePalette(specs[i].id, 'dark', false, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B');
        expect(light.bg).assertEqual(specs[i].light.bg);
        expect(dark.bg).assertEqual(specs[i].dark.bg);
        expect(resolveThemePalette(specs[i].id, 'auto', false, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B').bg)
          .assertEqual(specs[i].light.bg);
        expect(resolveThemePalette(specs[i].id, 'auto', true, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B').bg)
          .assertEqual(specs[i].dark.bg);
      }
    });

    it('keeps custom and wall palettes from degrading to the default paper palette', 0, () => {
      const paper = resolveThemePalette('paper', 'light', false, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B');
      const customLight = resolveThemePalette('custom', 'light', false, '#E9EEF7', '#0A59F7', '#E8F0FE', '#0B2B5B');
      const customDark = resolveThemePalette('custom', 'dark', false, '#E9EEF7', '#0A59F7', '#E8F0FE', '#0B2B5B');
      const wall = resolveThemePalette('wall', 'light', false, '#EEF3E8', '#7C4DFF', '#EFE9FF', '#2A1548');
      expect(customLight.bg === paper.bg).assertFalse();
      expect(customDark.bg === paper.bg).assertFalse();
      expect(wall.accent).assertEqual('#7C4DFF');
      const cfg = surfaceConfigOf(true, 2, 62, 100, 'native', '', 62);
      const customSurface = computeSurface(customLight, cfg);
      const paperSurface = computeSurface(paper, cfg);
      expect(customSurface === paperSurface).assertFalse();
      expect(customSurface.startsWith('#')).assertTrue();
    });

    it('derives accent palette with readable contrast and safe fallback', 0, () => {
      const base = resolveThemePalette('paper', 'light', false, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B');
      const presets = accentPresets();
      expect(presets.length >= 4).assertTrue();
      for (let i = 0; i < presets.length; i++) {
        const input: McAccentInput = {
          mode: 'preset',
          hex: presets[i].hex,
          clubHex: '',
          wallHex: '',
        };
        const res = resolveAccentPalette(base, input, false);
        expect(contrastRatio(res.accent, res.palette.bg) >= 3.0).assertTrue();
        expect(res.onAccent === '#FFFFFF' || res.onAccent === '#182431').assertTrue();
        expect(contrastRatio(res.accent, res.onAccent) >= 3.0).assertTrue();
        expect(paletteCompleteness(res.palette)).assertTrue();
      }
      const missingClub: McAccentInput = { mode: 'club', hex: '#000000', clubHex: '', wallHex: '' };
      const clubRes = resolveAccentPalette(base, missingClub, false);
      expect(clubRes.fallback).assertTrue();
      expect(clubRes.accent).assertEqual(base.accent);
      const wallInput: McAccentInput = { mode: 'wall', hex: '#000000', clubHex: '', wallHex: '#2E9E6B' };
      const wallRes = resolveAccentPalette(base, wallInput, false);
      expect(wallRes.accent).assertEqual('#2E9E6B');
      expect(sanitizeAccentHex('bogus')).assertEqual(DEFAULT_ACCENT_HEX);
      expect(sanitizeHex('#abc', '')).assertEqual('#AABBCC');
      expect(bestOnAccent('#000000')).assertEqual('#FFFFFF');
    });

    it('computes surface engine outputs and edge boundaries', 0, () => {
      const p = resolveThemePalette('paper', 'light', false, '#EEF3E8', '#0A59F7', '#E8F0FE', '#0B2B5B');
      const plain = surfaceConfigOf(false, 0, 0, 100, 'synthetic', '', 0);
      expect(computeSurface(p, plain)).assertEqual(p.card);
      expect(computeSurfaceSoft(p, plain)).assertEqual(p.cardSoft);
      expect(computeSurfaceStrong(p, plain)).assertEqual(withAlpha(p.card, 0.96));
      expect(computeBgBlur(plain)).assertEqual(BlurStyle.NONE);
      expect(computeCardBlur(plain)).assertEqual(BlurStyle.NONE);
      expect(computeBgVeil(plain)).assertEqual(0);
      expect(computeEdgeColor(p, plain)).assertEqual(withAlpha(p.ink, 0.08));

      const frosted = surfaceConfigOf(true, 2, 62, 100, 'synthetic', '', 62);
      const s = computeSurface(p, frosted);
      expect(s === p.card).assertFalse();
      expect(s.startsWith('#')).assertTrue();
      expect(computeSurfaceSoft(p, frosted) === p.cardSoft).assertFalse();
      expect(computeSurfaceStrong(p, frosted).startsWith('#')).assertTrue();
      expect(computeBgBlur(frosted)).assertEqual(BlurStyle.BACKGROUND_REGULAR);
      expect(computeBgVeil(frosted) > 0).assertTrue();
      expect(computeCardBlur(frosted)).assertEqual(BlurStyle.NONE);
      const native = surfaceConfigOf(true, 2, 62, 100, 'native', '/bg.img', 80);
      expect(computeCardBlur(native) === BlurStyle.NONE).assertFalse();
      expect(computeBgVeil(native) > 0).assertTrue();
      expect(computeBgVeil(surfaceConfigOf(true, 2, 62, 100, 'native', '/bg.img', 0))).assertEqual(0);
      const effect = computeCardEffect(native);
      expect(effect.radius > 0).assertTrue();
      const clamped = surfaceConfigOf(true, 2, 999, 10, 'synthetic', '', 999);
      expect(computeSurface(p, clamped).startsWith('#')).assertTrue();
      expect(computeBgVeil(clamped) > 0).assertTrue();
    });
  });

  describe('VisualTokensMotionTest', () => {
    it('provides three density tiers with ordered tokens', 0, () => {
      expect(DENSITY_OPTIONS.length).assertEqual(3);
      const compact = densitySpec('compact');
      const standard = densitySpec('standard');
      const comfortable = densitySpec('comfortable');
      expect(compact.cardPadding < standard.cardPadding).assertTrue();
      expect(standard.cardPadding < comfortable.cardPadding).assertTrue();
      expect(compact.rowMinHeight < standard.rowMinHeight).assertTrue();
      expect(standard.rowMinHeight < comfortable.rowMinHeight).assertTrue();
      expect(compact.cardRadius < standard.cardRadius).assertTrue();
      expect(standard.cardRadius < comfortable.cardRadius).assertTrue();
      expect(densitySpec('bogus').id).assertEqual('standard');
      expect(sanitizeDensity('comfortable')).assertEqual('comfortable');
    });

    it('scales font and line height tokens within bounds', 0, () => {
      expect(LINE_HEIGHT_OPTIONS.length).assertEqual(3);
      expect(normalizeLineHeight(1.0)).assertEqual(1.0);
      expect(normalizeLineHeight(1.15)).assertEqual(1.15);
      expect(normalizeLineHeight(1.3)).assertEqual(1.3);
      expect(normalizeLineHeight(Number.NaN)).assertEqual(1.0);
      expect(sanitizeFontScale(5)).assertEqual(1.2);
      expect(sanitizeFontScale(0.1)).assertEqual(0.9);
      expect(sanitizeFontScale(Number.NaN)).assertEqual(1);
      expect(fontSizeOf(13, 1.2)).assertEqual(15.6);
      expect(lineHeightMultiple(1.15) > lineHeightMultiple(1.0)).assertTrue();
      expect(lineHeightOf(13, 1.0) > 13).assertTrue();
      const compact = visualTokens('compact', 1.0, 1);
      const comfy = visualTokens('comfortable', 1.3, 1.2);
      expect(comfy.cardPadding > compact.cardPadding).assertTrue();
      expect(comfy.title > compact.title).assertTrue();
      expect(comfy.lineHeightScale).assertEqual(1.3);
      expect(comfy.sectionTitle > compact.sectionTitle).assertTrue();
    });

    it('syncs motion and haptic preferences with controlled helpers', 0, () => {
      setReduceMotion(true);
      expect(isReduceMotion()).assertTrue();
      expect(motionDuration(240)).assertEqual(0);
      expect(motionCurveFor(32) !== undefined).assertTrue();
      setReduceMotion(false);
      expect(isReduceMotion()).assertFalse();
      expect(motionDuration(240)).assertEqual(240);
      setHapticEnabled(false);
      expect(isHapticEnabled()).assertFalse();
      setHapticEnabled(true);
      expect(isHapticEnabled()).assertTrue();
    });
  });

  describe('BackgroundLayoutTest', () => {
    it('defines solid, gradient and pattern background presets with fallback', 0, () => {
      const presets = bgPresets();
      expect(presets.length >= 3).assertTrue();
      let hasSolid = false;
      let hasGradient = false;
      let hasPattern = false;
      for (let i = 0; i < presets.length; i++) {
        if (presets[i].kind === 'solid') {
          hasSolid = true;
        } else if (presets[i].kind === 'gradient') {
          hasGradient = true;
        } else if (presets[i].kind === 'pattern') {
          hasPattern = true;
        }
      }
      expect(hasSolid).assertTrue();
      expect(hasGradient).assertTrue();
      expect(hasPattern).assertTrue();
      expect(BG_SOURCES.length).assertEqual(3);
      expect(BG_PRESET_IDS.length).assertEqual(presets.length);
      expect(sanitizeBgPreset('bogus')).assertEqual(DEFAULT_BG_PRESET);
      expect(bgPresetById('bogus').id).assertEqual(DEFAULT_BG_PRESET);
      expect(sanitizeBgSource('bogus')).assertEqual('theme');
      const missingCustom = resolveBackground('custom', 'stripes', '/missing.img', false);
      expect(missingCustom.fallback).assertTrue();
      expect(missingCustom.source).assertEqual('preset');
      expect(missingCustom.presetId).assertEqual('stripes');
      const okCustom = resolveBackground('custom', 'stripes', '/bg.img', true);
      expect(okCustom.fallback).assertFalse();
      expect(okCustom.source).assertEqual('custom');
      expect(okCustom.customUri).assertEqual('/bg.img');
      expect(resolveBackground('preset', 'bogus', '', false).presetId).assertEqual(DEFAULT_BG_PRESET);
      expect(resolveBackground('theme', 'paper', '', false).source).assertEqual('theme');
      expect(resolveBackground('bogus', 'paper', '', false).source).assertEqual('theme');
    });

    it('provides layout presets satisfying home/dock/quick constraints', 0, () => {
      expect(LAYOUT_PRESET_IDS.indexOf('default') >= 0).assertTrue();
      expect(LAYOUT_PRESET_IDS.indexOf('matchday') >= 0).assertTrue();
      expect(LAYOUT_PRESET_IDS.indexOf('minimal') >= 0).assertTrue();
      expect(LAYOUT_PRESET_VALID.indexOf('custom') >= 0).assertTrue();
      const presets = layoutPresets();
      expect(presets.length).assertEqual(3);
      for (let i = 0; i < presets.length; i++) {
        const preset = presets[i];
        expect(preset.homeCards.length >= 1).assertTrue();
        for (let j = 0; j < preset.homeCards.length; j++) {
          expect(HOME_CARDS.indexOf(preset.homeCards[j]) >= 0).assertTrue();
        }
        expect(preset.dockModules.length <= 3).assertTrue();
        expect(preset.dockMode === 'smart' || preset.dockMode === 'orb' || preset.dockMode === 'dock').assertTrue();
        for (let k = 0; k < preset.dockModules.length; k++) {
          expect(MODULES.indexOf(preset.dockModules[k]) >= 0).assertTrue();
          expect(preset.dockModules[k] === 'home' || preset.dockModules[k] === 'settings').assertFalse();
        }
        for (let m = 0; m < preset.quickOrder.length; m++) {
          expect(QUICK_KEYS.indexOf(preset.quickOrder[m]) >= 0).assertTrue();
        }
      }
      expect(layoutPresetById('bogus') === undefined).assertTrue();
    });

    it('sanitizes home cards, dock modules and quick order lists', 0, () => {
      expect(sanitizeQuickOrderList(['fixtures', 'fixtures', 'bogus', 'news']).join('|')).assertEqual('fixtures|news');
      expect(sanitizeQuickHiddenList(['news', 'news', 'bogus']).join('|')).assertEqual('news');
      expect(sanitizeHomeCardList(['next', 'next', 'bogus']).join('|')).assertEqual('next');
      expect(sanitizeDockModuleList(['fixtures', 'home', 'settings', 'fixtures', 'news']).join('|'))
        .assertEqual('fixtures|news');
      expect(parsePipeList('a|b|a||c').join('|')).assertEqual('a|b|c');
    });

    it('resets layout fields without touching appearance or personal data', 0, () => {
      const target = new MockSettingsTarget();
      target.theme = 'sand';
      target.accentMode = 'preset';
      target.nickname = 'Keeper';
      target.favMatches = ['m1'];
      target.searchHistory = ['barca'];
      target.layoutPreset = 'minimal';
      target.homeCards = ['next'];
      target.dockModules = ['news'];
      target.quickHidden = ['news'];
      target.quickOrder = ['news'];
      resetLayoutFields(target);
      expect(target.layoutPreset).assertEqual('default');
      expect(target.homeCards.length).assertEqual(HOME_CARDS.length);
      expect(target.quickHidden.length).assertEqual(0);
      expect(target.quickOrder.length).assertEqual(0);
      expect(target.theme).assertEqual('sand');
      expect(target.accentMode).assertEqual('preset');
      expect(target.nickname).assertEqual('Keeper');
      expect(target.favMatches.length).assertEqual(1);
      expect(target.searchHistory.length).assertEqual(1);
    });
  });

  describe('SearchPortableTest', () => {
    it('searches setting defs in Chinese and English with empty fallback', 0, () => {
      const zh = searchSettingDefs('深色', 'zh', {});
      expect(zh.length > 0).assertTrue();
      let hasMode = false;
      for (let i = 0; i < zh.length; i++) {
        if (zh[i].key === 'appearanceMode') {
          hasMode = true;
        }
      }
      expect(hasMode).assertTrue();
      const densityHits = searchSettingDefs('density', 'en', {});
      expect(densityHits.length > 0).assertTrue();
      let hasDensity = false;
      for (let i = 0; i < densityHits.length; i++) {
        if (densityHits[i].key === 'density') {
          hasDensity = true;
        }
      }
      expect(hasDensity).assertTrue();
      const nav = searchSettingDefs('导航', 'zh', {});
      expect(nav.length > 0).assertTrue();
      expect(searchSettingDefs('', 'zh', {}).length).assertEqual(0);
      expect(searchSettingDefs('   ', 'zh', {}).length).assertEqual(0);
      expect(searchSettingDefs('zzzznoresult', 'zh', {}).length).assertEqual(0);
      const summaryHits = searchSettingDefs('标准', 'zh', { 'density': '标准' });
      expect(summaryHits.length > 0).assertTrue();
    });

    it('exports only portable settings with version and kind', 0, () => {
      const target = new MockSettingsTarget();
      target.theme = 'mist';
      target.density = 'compact';
      target.accentMode = 'preset';
      target.accentHex = '#0F766E';
      target.nickname = 'Secret';
      target.bgUri = '/secret/path.img';
      target.favMatches = ['m1'];
      target.readNews = ['n1'];
      target.searchHistory = ['h1'];
      target.proxy = 'http://127.0.0.1:7890';
      const text = exportPortableSettings(target);
      const payload = JSON.parse(text) as McPortablePayload;
      expect(payload.kind).assertEqual(EXPORT_KIND);
      expect(payload.schemaVersion).assertEqual(2);
      const settings: Record<string, string | number | boolean> = payload.settings;
      expect(settings['theme'] as string).assertEqual('mist');
      expect(settings['density'] as string).assertEqual('compact');
      expect(settings['accentHex'] as string).assertEqual('#0F766E');
      expect(settings['proxy'] as string).assertEqual('http://127.0.0.1:7890');
      expect(settings['nickname'] === undefined).assertTrue();
      expect(settings['bgUri'] === undefined).assertTrue();
      expect(settings['favMatches'] === undefined).assertTrue();
      expect(settings['readNews'] === undefined).assertTrue();
      expect(settings['searchHistory'] === undefined).assertTrue();
      const keys = Object.keys(settings);
      for (let i = 0; i < keys.length; i++) {
        expect(isPortableKey(keys[i])).assertTrue();
      }
    });

    it('imports valid portable config and ignores non-portable or unknown keys', 0, () => {
      const source = new MockSettingsTarget();
      source.theme = 'sand';
      source.appearanceMode = 'dark';
      source.autoTheme = false;
      source.density = 'comfortable';
      source.lineHeightScale = 1.3;
      source.reduceMotion = true;
      source.haptic = false;
      source.layoutPreset = 'minimal';
      source.homeCards = ['next', 'quick'];
      source.quickOrder = ['fixtures', 'news'];
      source.quickHidden = ['club'];
      const exported = exportPortableSettings(source);

      const target = new MockSettingsTarget();
      target.nickname = 'Keep me';
      target.favMatches = ['m1'];
      target.readNews = ['n1'];
      target.bgUri = '/keep.img';
      const raw = JSON.parse(exported) as McPortablePayload;
      const settings: Record<string, string | number | boolean> = raw.settings;
      settings['unknownKey'] = 'whatever';
      settings['nickname'] = 'Hacked';
      settings['favMatches'] = 'm9';
      raw.settings = settings;
      const result: McImportResult = importPortableSettings(target, JSON.stringify(raw));
      expect(result.ok).assertTrue();
      expect(result.applied > 0).assertTrue();
      expect(result.ignored.indexOf('unknownKey') >= 0).assertTrue();
      expect(result.ignored.indexOf('nickname') >= 0).assertTrue();
      expect(target.theme).assertEqual('sand');
      expect(target.appearanceMode).assertEqual('dark');
      expect(target.density).assertEqual('comfortable');
      expect(target.lineHeightScale).assertEqual(1.3);
      expect(target.reduceMotion).assertTrue();
      expect(target.haptic).assertFalse();
      expect(target.layoutPreset).assertEqual('minimal');
      expect(target.homeCards.join('|')).assertEqual('next|quick');
      expect(target.quickOrder.join('|')).assertEqual('fixtures|news');
      expect(target.quickHidden.join('|')).assertEqual('club');
      expect(target.nickname).assertEqual('Keep me');
      expect(target.favMatches.join('|')).assertEqual('m1');
      expect(target.readNews.join('|')).assertEqual('n1');
      expect(target.bgUri).assertEqual('/keep.img');
    });

    it('handles invalid, out-of-range, wrong-kind and future-version imports safely', 0, () => {
      const target = new MockSettingsTarget();
      const empty = importPortableSettings(target, '   ');
      expect(empty.ok).assertFalse();
      expect(empty.error).assertEqual('empty');
      const bad = importPortableSettings(target, '{not json');
      expect(bad.ok).assertFalse();
      expect(bad.error).assertEqual('invalid_json');
      const wrongKind = importPortableSettings(target, '{"schemaVersion":2,"kind":"other","settings":{}}');
      expect(wrongKind.ok).assertFalse();
      expect(wrongKind.error).assertEqual('wrong_kind');
      const future = importPortableSettings(target, '{"schemaVersion":99,"kind":"matchdaysiu-settings","settings":{}}');
      expect(future.ok).assertFalse();
      expect(future.error).assertEqual('unsupported_version');
      const noSettings = importPortableSettings(target, '{"schemaVersion":2,"kind":"matchdaysiu-settings"}');
      expect(noSettings.ok).assertFalse();
      expect(noSettings.error).assertEqual('invalid_format');

      const payload = '{"schemaVersion":2,"kind":"matchdaysiu-settings","settings":' +
        '{"density":"bogus","fontScale":99,"cardOpacity":10,"theme":"unknown","accentHex":"nope",' +
        '"appearanceMode":"weird","lineHeightScale":2.5,"layoutPreset":"nope"}}';
      const res = importPortableSettings(target, payload);
      expect(res.ok).assertTrue();
      expect(res.adjusted.indexOf('density') >= 0).assertTrue();
      expect(res.adjusted.indexOf('fontScale') >= 0).assertTrue();
      expect(res.adjusted.indexOf('cardOpacity') >= 0).assertTrue();
      expect(res.adjusted.indexOf('theme') >= 0).assertTrue();
      expect(res.adjusted.indexOf('accentHex') >= 0).assertTrue();
      expect(res.adjusted.indexOf('lineHeightScale') >= 0).assertTrue();
      expect(res.adjusted.indexOf('layoutPreset') >= 0).assertTrue();
      expect(target.density).assertEqual('standard');
      expect(target.fontScale <= 1.2).assertTrue();
      expect(target.cardOpacity).assertEqual(50);
      expect(target.theme).assertEqual('paper');
      expect(target.accentHex).assertEqual(DEFAULT_ACCENT_HEX);
      expect(target.appearanceMode).assertEqual('light');
      expect(target.lineHeightScale <= 1.3).assertTrue();
      expect(target.layoutPreset).assertEqual('custom');
    });
  });

  describe('SchemaMigrationResetTest', () => {
    it('registers every persisted setting in the schema with groups and defaults', 0, () => {
      const required: string[] = ['theme', 'appearanceMode', 'autoTheme', 'accentMode', 'accentHex', 'customBg',
        'bgSource', 'bgPreset', 'bgVeil', 'glow', 'frosted', 'glass', 'glassStrength', 'cardOpacity', 'effectMode',
        'imStyle', 'fontScale', 'density', 'lineHeightScale', 'reduceMotion', 'haptic', 'layoutPreset', 'homeCards',
        'dockModules', 'dockMode', 'dockStyle', 'dockGrip', 'quickHide', 'quickOrder', 'notifyMatch', 'notifyScore',
        'notifyNews', 'notifyLiveView', 'quietStart', 'quietEnd', 'netRefresh', 'refreshMinutes', 'provider',
        'mirror', 'proxy', 'homeId', 'nickname', 'avatar', 'avatarPreset', 'follow', 'favMatches', 'favNews',
        'favPlayers', 'favCoaches', 'recentViews', 'searchHistory', 'readNews', 'seenHints', 'feedDay',
        'feedVersion', 'feedAt', 'feedAtMs', 'eurCnyRate', 'eurCnyDate', 'bgUri', 'lang', 'schemaVersion'];
      const registered = allSettingKeys();
      for (let i = 0; i < required.length; i++) {
        expect(registered.indexOf(required[i]) >= 0).assertTrue();
        expect(settingDefByKey(required[i]) !== undefined).assertTrue();
      }
      const defs = settingDefs();
      for (let j = 0; j < defs.length; j++) {
        expect(defs[j].labelZh.length > 0).assertTrue();
        expect(defs[j].labelEn.length > 0).assertTrue();
        expect(defs[j].group.length > 0).assertTrue();
        expect(defs[j].page.length > 0).assertTrue();
      }
      const portable = portableKeys();
      expect(portable.indexOf('nickname') < 0).assertTrue();
      expect(portable.indexOf('bgUri') < 0).assertTrue();
      expect(portable.indexOf('favMatches') < 0).assertTrue();
      expect(portable.indexOf('readNews') < 0).assertTrue();
      expect(portable.indexOf('searchHistory') < 0).assertTrue();
      expect(isPortableKey('density')).assertTrue();
      expect(isPortableKey('layoutPreset')).assertTrue();
      expect(keysForReset('appearance').indexOf('density') >= 0).assertTrue();
      expect(keysForReset('appearance').indexOf('homeCards') < 0).assertTrue();
      expect(keysForReset('layout').indexOf('homeCards') >= 0).assertTrue();
      expect(keysForReset('layout').indexOf('theme') < 0).assertTrue();
      expect(getDefaultStr('theme', 'x')).assertEqual('paper');
      expect(getDefaultStr('appearanceMode', 'x')).assertEqual('light');
      expect(getDefaultNum('lineHeightScale', 0)).assertEqual(1);
      expect(getDefaultBool('haptic', false)).assertTrue();
    });

    it('migrates v1 settings including autoTheme, theme and legacy keys', 0, () => {
      const target = new MockSettingsTarget();
      const v1 = '{"theme":"night","autoTheme":false,"dockAutoHide":false,"quickHide":"news|club",' +
        '"proxy":"http://proxy.local:8080","glow":"1","glass":2}';
      applyStoredSettings(target, v1);
      expect(target.theme).assertEqual('night');
      expect(target.appearanceMode).assertEqual('dark');
      expect(target.autoTheme).assertFalse();
      expect(target.dockMode).assertEqual('dock');
      expect(target.quickHidden.join('|')).assertEqual('news|club');
      expect(target.proxy).assertEqual('http://proxy.local:8080');
      expect(target.glow).assertTrue();

      const autoTarget = new MockSettingsTarget();
      applyStoredSettings(autoTarget, '{"theme":"mist","autoTheme":true}');
      expect(autoTarget.appearanceMode).assertEqual('auto');
      expect(autoTarget.autoTheme).assertTrue();

      const lightTarget = new MockSettingsTarget();
      applyStoredSettings(lightTarget, '{"theme":"sand"}');
      expect(lightTarget.appearanceMode).assertEqual('light');
      expect(lightTarget.autoTheme).assertFalse();
    });

    it('round-trips proxy and glow values consistently', 0, () => {
      const target = new MockSettingsTarget();
      target.proxy = 'http://127.0.0.1:7890';
      target.glow = true;
      target.frosted = false;
      target.density = 'compact';
      target.lineHeightScale = 1.15;
      target.reduceMotion = true;
      target.haptic = false;
      const text = serializeSettings(target);
      const parsed = JSON.parse(text) as Record<string, string | number | boolean>;
      expect(parsed['proxy'] as string).assertEqual('http://127.0.0.1:7890');
      expect(parsed['glow'] as boolean).assertTrue();
      expect(parsed['schemaVersion'] as number).assertEqual(2);
      const restored = new MockSettingsTarget();
      applyStoredSettings(restored, text);
      expect(restored.proxy).assertEqual('http://127.0.0.1:7890');
      expect(restored.glow).assertTrue();
      expect(restored.frosted).assertFalse();
      expect(restored.density).assertEqual('compact');
      expect(restored.lineHeightScale).assertEqual(1.15);
      expect(restored.reduceMotion).assertTrue();
      expect(restored.haptic).assertFalse();

      const glowNum = new MockSettingsTarget();
      applyStoredSettings(glowNum, '{"glow":1}');
      expect(glowNum.glow).assertTrue();
      const glowStr = new MockSettingsTarget();
      applyStoredSettings(glowStr, '{"glow":"false"}');
      expect(glowStr.glow).assertFalse();
      expect(sanitizeBool('1', false)).assertTrue();
      expect(sanitizeBool('0', true)).assertFalse();
      expect(sanitizeBool('maybe', true)).assertTrue();
      expect(sanitizeNumber('999', 0, 100, 50, true)).assertEqual(100);
    });

    it('falls back safely on corrupt JSON and invalid values', 0, () => {
      const target = new MockSettingsTarget();
      target.theme = 'fog';
      target.density = 'comfortable';
      applyStoredSettings(target, '{broken');
      expect(target.theme).assertEqual('fog');
      expect(target.density).assertEqual('comfortable');
      applyStoredSettings(target, 'null');
      expect(target.theme).assertEqual('fog');
      applyStoredSettings(target, '{"theme":"bogus","density":"weird","fontScale":999,"cardOpacity":-5,' +
        '"glass":99,"refreshMinutes":0,"appearanceMode":"unknown","accentMode":"nope"}');
      expect(target.theme).assertEqual('paper');
      expect(target.density).assertEqual('standard');
      expect(target.fontScale).assertEqual(1.2);
      expect(target.cardOpacity).assertEqual(50);
      expect(target.glass).assertEqual(3);
      expect(target.refreshMinutes).assertEqual(5);
      expect(target.appearanceMode).assertEqual('light');
      expect(target.accentMode).assertEqual('theme');
    });

    it('scopes appearance, layout and full resets correctly', 0, () => {
      const target = new MockSettingsTarget();
      target.theme = 'sand';
      target.appearanceMode = 'dark';
      target.accentMode = 'preset';
      target.accentHex = '#7C4DFF';
      target.bgSource = 'custom';
      target.bgPreset = 'stripes';
      target.density = 'compact';
      target.lineHeightScale = 1.3;
      target.reduceMotion = true;
      target.haptic = false;
      target.dockStyle = 'glass';
      target.nickname = 'Keeper';
      target.favMatches = ['m1'];
      target.readNews = ['n1'];
      target.searchHistory = ['q'];
      target.homeCards = ['quick'];
      target.quickOrder = ['news'];
      target.layoutPreset = 'minimal';
      resetAppearanceFields(target);
      expect(target.theme).assertEqual('paper');
      expect(target.appearanceMode).assertEqual('light');
      expect(target.accentMode).assertEqual('theme');
      expect(target.accentHex).assertEqual(DEFAULT_ACCENT_HEX);
      expect(target.bgSource).assertEqual('theme');
      expect(target.bgPreset).assertEqual(DEFAULT_BG_PRESET);
      expect(target.density).assertEqual('standard');
      expect(target.lineHeightScale).assertEqual(1);
      expect(target.reduceMotion).assertFalse();
      expect(target.haptic).assertTrue();
      expect(target.homeCards.join('|')).assertEqual('quick');
      expect(target.quickOrder.join('|')).assertEqual('news');
      expect(target.layoutPreset).assertEqual('minimal');
      expect(target.nickname).assertEqual('Keeper');
      expect(target.favMatches.join('|')).assertEqual('m1');
      expect(target.readNews.join('|')).assertEqual('n1');
      expect(target.searchHistory.join('|')).assertEqual('q');

      resetAllSettingsFields(target, '83');
      expect(target.theme).assertEqual('paper');
      expect(target.homeCards.length).assertEqual(0);
      expect(target.layoutPreset).assertEqual('custom');
      expect(target.nickname).assertEqual('');
      expect(target.favMatches.length).assertEqual(0);
      expect(target.readNews.length).assertEqual(0);
      expect(target.searchHistory.length).assertEqual(0);
      expect(target.proxy).assertEqual('');
      expect(target.homeId).assertEqual('83');
      expect(APPEARANCE_MODES.length).assertEqual(3);
      expect(ACCENT_MODES.length).assertEqual(4);
    });
  });
}
