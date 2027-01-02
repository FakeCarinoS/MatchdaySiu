import { fadeTransitionFor, motionCurveFor, motionDuration } from './MotionPrefs';

export interface McPalette {
  bg: string;
  card: string;
  cardSoft: string;
  ink: string;
  inkSoft: string;
  muted: string;
  line: string;
  accent: string;
  accentSoft: string;
  navBg: string;
  navActive: string;
  heroBg: string;
  heroInk: string;
  chip: string;
  success: string;
  warning: string;
  danger: string;
  info: string;
  onAccent: string;
  scrim: string;
  shadow: string;
}

export interface ThemeSpec {
  id: string;
  nameZh: string;
  nameEn: string;
  light: McPalette;
  dark: McPalette;
  previewBg: string;
  previewCard: string;
  previewAccent: string;
}

export interface McAccentPreset {
  hex: string;
  nameZh: string;
  nameEn: string;
}

export interface McAccentInput {
  mode: string;
  hex: string;
  clubHex: string;
  wallHex: string;
}

export interface McAccentResult {
  palette: McPalette;
  accent: string;
  accentSoft: string;
  onAccent: string;
  adjusted: boolean;
  fallback: boolean;
}

export const THEME_IDS: string[] = ['paper', 'mist', 'night', 'sand', 'fog', 'custom', 'wall'];
export const APPEARANCE_MODES: string[] = ['auto', 'light', 'dark'];
export const ACCENT_MODES: string[] = ['theme', 'preset', 'club', 'wall'];
export const DEFAULT_ACCENT_HEX: string = '#0A59F7';

const LIGHT_SUCCESS: string = '#2E9E6B';
const LIGHT_WARNING: string = '#B8891F';
const LIGHT_DANGER: string = '#C0392B';
const LIGHT_INFO: string = '#2D7DD2';
const DARK_SUCCESS: string = '#3DD68C';
const DARK_WARNING: string = '#F5C451';
const DARK_DANGER: string = '#FF6B6B';
const DARK_INFO: string = '#5AC8FA';

function buildPalette(bg: string, card: string, cardSoft: string, ink: string, inkSoft: string, muted: string,
  line: string, accent: string, accentSoft: string, navBg: string, navActive: string, heroBg: string,
  heroInk: string, chip: string, dark: boolean): McPalette {
  return {
    bg: bg,
    card: card,
    cardSoft: cardSoft,
    ink: ink,
    inkSoft: inkSoft,
    muted: muted,
    line: line,
    accent: accent,
    accentSoft: accentSoft,
    navBg: navBg,
    navActive: navActive,
    heroBg: heroBg,
    heroInk: heroInk,
    chip: chip,
    success: dark ? DARK_SUCCESS : LIGHT_SUCCESS,
    warning: dark ? DARK_WARNING : LIGHT_WARNING,
    danger: dark ? DARK_DANGER : LIGHT_DANGER,
    info: dark ? DARK_INFO : LIGHT_INFO,
    onAccent: '#FFFFFF',
    scrim: dark ? '#99000000' : '#66000000',
    shadow: dark ? '#80000000' : '#26000000',
  };
}

const PAPER: McPalette = buildPalette('#F1F3F5', '#FFFFFF', '#F7F8FA', '#182431', '#4E5969', '#8A9199',
  '#E6E8EB', '#0A59F7', '#E8F0FE', '#FFFFFF', '#0A59F7', '#0B2B5B', '#EAF1FF', '#0F182431', false);

const PAPER_DARK: McPalette = buildPalette('#000000', '#1C1C1E', '#242427', '#F5F5F7', '#C9CBD2', '#8E9099',
  '#2C2C2F', '#4C8DFF', '#16243C', '#0E0E10', '#4C8DFF', '#16233B', '#E8F0FF', '#1FFFFFFF', true);

const MIST: McPalette = buildPalette('#EDF3F2', '#FFFFFF', '#F4F9F8', '#0F2624', '#3C5553', '#7C918F',
  '#DCE7E5', '#0F766E', '#DCF0ED', '#FFFFFF', '#0F766E', '#0C3634', '#E9F6F4', '#0F0F2624', false);

const MIST_DARK: McPalette = buildPalette('#081311', '#10201D', '#162A26', '#F0F8F6', '#B9D3CE', '#7F9D97',
  '#1D332E', '#38B2A3', '#123B35', '#0B1916', '#38B2A3', '#0A2A27', '#E3F7F3', '#1FFFFFFF', true);

const NIGHT: McPalette = buildPalette('#000000', '#1C1C1E', '#242427', '#F5F5F7', '#C9CBD2', '#8E9099',
  '#2C2C2F', '#4C8DFF', '#16243C', '#0E0E10', '#4C8DFF', '#16233B', '#E8F0FF', '#1FFFFFFF', true);

const NIGHT_LIGHT: McPalette = buildPalette('#141A24', '#1E2632', '#263040', '#EDF1F8', '#BFC8D6', '#8C96A6',
  '#2E3A4B', '#6CA0FF', '#1B2E4D', '#101722', '#6CA0FF', '#1B2D4A', '#E8F0FF', '#1FFFFFFF', true);

const SAND: McPalette = buildPalette('#F6F1E4', '#FFFCF4', '#FBF7EC', '#2A2118', '#5C5044', '#8E8375',
  '#EBE2D0', '#A8761E', '#F7EBD2', '#FFFCF4', '#A8761E', '#3A2C15', '#FBF3E2', '#0F2A2118', false);

const SAND_DARK: McPalette = buildPalette('#17130D', '#241D14', '#2C2419', '#F7F0E4', '#CDBFA9', '#9C8D77',
  '#3A3023', '#D6A64B', '#3A2D15', '#1C160E', '#D6A64B', '#33260F', '#FBF3E2', '#1FFFFFFF', true);

const FOG: McPalette = buildPalette('#EEF0F2', '#FFFFFF', '#F6F7F9', '#1B1F24', '#4B535C', '#858D96',
  '#E2E5E8', '#4A6B8A', '#E6EDF4', '#FFFFFF', '#4A6B8A', '#22303D', '#EDF2F7', '#0F1B1F24', false);

const FOG_DARK: McPalette = buildPalette('#0B0E12', '#161B21', '#1D232B', '#F1F4F8', '#BCC5CF', '#858F9A',
  '#29313B', '#7FA3C4', '#1A2B3B', '#11161C', '#7FA3C4', '#172836', '#E6EEF6', '#1FFFFFFF', true);

const WALL_LIGHT_BASE: McPalette = buildPalette('#F1F3F5', '#FFFFFF', '#F7F8FA', '#182431', '#4E5969', '#8A9199',
  '#E6E8EB', '#0A59F7', '#E8F0FE', '#FFFFFF', '#0A59F7', '#0B2B5B', '#EAF1FF', '#0F182431', false);

const THEME_SPECS: ThemeSpec[] = [
  {
    id: 'paper',
    nameZh: '云白 · 蓝',
    nameEn: 'Cloud',
    light: PAPER,
    dark: PAPER_DARK,
    previewBg: PAPER.bg,
    previewCard: PAPER.card,
    previewAccent: PAPER.accent,
  },
  {
    id: 'mist',
    nameZh: '青碧 · 绿',
    nameEn: 'Teal',
    light: MIST,
    dark: MIST_DARK,
    previewBg: MIST.bg,
    previewCard: MIST.card,
    previewAccent: MIST.accent,
  },
  {
    id: 'night',
    nameZh: '夜幕 · 深',
    nameEn: 'Night',
    light: NIGHT_LIGHT,
    dark: NIGHT,
    previewBg: NIGHT.bg,
    previewCard: NIGHT.card,
    previewAccent: NIGHT.accent,
  },
  {
    id: 'sand',
    nameZh: '米黄 · 暖',
    nameEn: 'Sand',
    light: SAND,
    dark: SAND_DARK,
    previewBg: SAND.bg,
    previewCard: SAND.card,
    previewAccent: SAND.accent,
  },
  {
    id: 'fog',
    nameZh: '雾灰 · 冷',
    nameEn: 'Fog',
    light: FOG,
    dark: FOG_DARK,
    previewBg: FOG.bg,
    previewCard: FOG.card,
    previewAccent: FOG.accent,
  },
];

const ACCENT_PRESETS: McAccentPreset[] = [
  { hex: '#0A59F7', nameZh: '原生蓝', nameEn: 'System blue' },
  { hex: '#0F766E', nameZh: '青碧', nameEn: 'Teal' },
  { hex: '#2E9E6B', nameZh: '草绿', nameEn: 'Green' },
  { hex: '#A8761E', nameZh: '琥珀', nameEn: 'Amber' },
  { hex: '#C0392B', nameZh: '朱红', nameEn: 'Red' },
  { hex: '#7C4DFF', nameZh: '鸢尾', nameEn: 'Violet' },
  { hex: '#DB2777', nameZh: '玫红', nameEn: 'Rose' },
  { hex: '#E07019', nameZh: '暖橙', nameEn: 'Orange' },
];

let dynAccent: string = DEFAULT_ACCENT_HEX;
let dynSoft: string = '#E8F0FE';
let dynHero: string = '#0B2B5B';

export function setWallpaperAccent(hex: string): void {
  dynAccent = hex;
  dynSoft = mixToward(hex, '#FFFFFF', 0.88);
  dynHero = mixToward(hex, '#000000', 0.72);
}

export function wallpaperAccent(): string {
  return dynAccent;
}

export function wallpaperSoft(): string {
  return dynSoft;
}

export function wallpaperHero(): string {
  return dynHero;
}

export function accentPresets(): McAccentPreset[] {
  return ACCENT_PRESETS.slice();
}

export function themeSpecs(): ThemeSpec[] {
  return THEME_SPECS.slice();
}

export function themeSpecOf(id: string): ThemeSpec | undefined {
  for (let i = 0; i < THEME_SPECS.length; i++) {
    if (THEME_SPECS[i].id === id) {
      return THEME_SPECS[i];
    }
  }
  return undefined;
}

export function sanitizeHex(raw: string, fallback: string): string {
  const value = raw.trim();
  let clean = value.startsWith('#') ? value.substring(1) : value;
  if (clean.length === 3) {
    clean = `${clean.charAt(0)}${clean.charAt(0)}${clean.charAt(1)}${clean.charAt(1)}${clean.charAt(2)}${clean.charAt(2)}`;
  }
  if (clean.length === 8) {
    clean = clean.substring(2);
  }
  if (clean.length !== 6) {
    return fallback;
  }
  for (let i = 0; i < 6; i++) {
    const ch = clean.charAt(i).toLowerCase();
    const ok = (ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f');
    if (!ok) {
      return fallback;
    }
  }
  return `#${clean.toUpperCase()}`;
}

export function mixToward(hex: string, target: string, ratio: number): string {
  const a = hex.replace('#', '');
  const b = target.replace('#', '');
  if (a.length < 6 || b.length < 6) {
    return hex;
  }
  const ar = parseInt(a.substring(0, 2), 16);
  const ag = parseInt(a.substring(2, 4), 16);
  const ab = parseInt(a.substring(4, 6), 16);
  const br = parseInt(b.substring(0, 2), 16);
  const bg = parseInt(b.substring(2, 4), 16);
  const bb = parseInt(b.substring(4, 6), 16);
  const r = Math.round(ar + (br - ar) * ratio);
  const g = Math.round(ag + (bg - ag) * ratio);
  const bl = Math.round(ab + (bb - ab) * ratio);
  const two = (v: number): string => v.toString(16).padStart(2, '0');
  return `#${two(r)}${two(g)}${two(bl)}`;
}

function channel(value: number): number {
  const s = value / 255;
  return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
}

export function luminanceOf(hex: string): number {
  const safe = sanitizeHex(hex, '#000000');
  const r = parseInt(safe.substring(1, 3), 16);
  const g = parseInt(safe.substring(3, 5), 16);
  const b = parseInt(safe.substring(5, 7), 16);
  return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
}

export function contrastRatio(a: string, b: string): number {
  const la = luminanceOf(a);
  const lb = luminanceOf(b);
  const bright = Math.max(la, lb);
  const dark = Math.min(la, lb);
  return (bright + 0.05) / (dark + 0.05);
}

export function bestOnAccent(accent: string): string {
  const white = contrastRatio(accent, '#FFFFFF');
  const ink = contrastRatio(accent, '#182431');
  return white >= ink ? '#FFFFFF' : '#182431';
}

export function sanitizeAppearanceMode(raw: string): string {
  if (APPEARANCE_MODES.indexOf(raw) >= 0) {
    return raw;
  }
  return 'light';
}

export function sanitizeAccentMode(raw: string): string {
  if (ACCENT_MODES.indexOf(raw) >= 0) {
    return raw;
  }
  return 'theme';
}

export function sanitizeAccentHex(raw: string): string {
  return sanitizeHex(raw, DEFAULT_ACCENT_HEX);
}

export function resolveThemeMode(appearanceMode: string, systemDark: boolean): string {
  const mode = sanitizeAppearanceMode(appearanceMode);
  if (mode === 'dark') {
    return 'dark';
  }
  if (mode === 'light') {
    return 'light';
  }
  return systemDark ? 'dark' : 'light';
}

function tintedDarkPalette(baseHex: string): McPalette {
  const safe = sanitizeHex(baseHex, '#EEF3E8');
  const bg = mixToward(safe, '#000000', 0.86);
  return buildPalette(bg, mixToward(bg, '#FFFFFF', 0.1), mixToward(bg, '#FFFFFF', 0.16),
    '#F3F5F8', '#C3C8D0', '#8B919A', mixToward(bg, '#FFFFFF', 0.2), '#4C8DFF', '#16243C',
    mixToward(bg, '#FFFFFF', 0.06), '#4C8DFF', '#16233B', '#E8F0FF', '#1FFFFFFF', true);
}

function tintedLightPalette(baseHex: string): McPalette {
  let hex = sanitizeHex(baseHex, '#EEF3E8');
  let r = parseInt(hex.substring(1, 3), 16);
  let g = parseInt(hex.substring(3, 5), 16);
  let b = parseInt(hex.substring(5, 7), 16);
  let guard = 0;
  while ((r * 299 + g * 587 + b * 114) / 1000 < 213 && guard < 40) {
    r = Math.round(r + (255 - r) * 0.08);
    g = Math.round(g + (255 - g) * 0.08);
    b = Math.round(b + (255 - b) * 0.08);
    guard += 1;
  }
  const two = (v: number): string => v.toString(16).padStart(2, '0');
  hex = `#${two(r)}${two(g)}${two(b)}`;
  return {
    bg: hex,
    card: mixToward(hex, '#FFFFFF', 0.74),
    cardSoft: mixToward(hex, '#FFFFFF', 0.5),
    ink: PAPER.ink,
    inkSoft: PAPER.inkSoft,
    muted: PAPER.muted,
    line: mixToward(hex, '#000000', 0.075),
    accent: PAPER.accent,
    accentSoft: PAPER.accentSoft,
    navBg: mixToward(hex, '#FFFFFF', 0.8),
    navActive: PAPER.accent,
    heroBg: mixToward(hex, '#000000', 0.72),
    heroInk: PAPER.heroInk,
    chip: '#0F182431',
    success: LIGHT_SUCCESS,
    warning: LIGHT_WARNING,
    danger: LIGHT_DANGER,
    info: LIGHT_INFO,
    onAccent: '#FFFFFF',
    scrim: '#66000000',
    shadow: '#26000000',
  };
}

function wallPaletteMode(accent: string, soft: string, hero: string, dark: boolean): McPalette {
  const base = dark ? PAPER_DARK : WALL_LIGHT_BASE;
  return {
    bg: base.bg,
    card: base.card,
    cardSoft: base.cardSoft,
    ink: base.ink,
    inkSoft: base.inkSoft,
    muted: base.muted,
    line: base.line,
    accent: accent,
    accentSoft: soft,
    navBg: base.navBg,
    navActive: accent,
    heroBg: hero,
    heroInk: base.heroInk,
    chip: base.chip,
    success: base.success,
    warning: base.warning,
    danger: base.danger,
    info: base.info,
    onAccent: bestOnAccent(accent),
    scrim: base.scrim,
    shadow: base.shadow,
  };
}

export function palette(theme: string): McPalette {
  if (theme === 'night') {
    return NIGHT;
  }
  if (theme === 'mist') {
    return MIST;
  }
  if (theme === 'sand') {
    return SAND;
  }
  if (theme === 'fog') {
    return FOG;
  }
  if (theme === 'wall') {
    return wallPaletteMode(dynAccent, dynSoft, dynHero, false);
  }
  return PAPER;
}

export function tintedPalette(baseHex: string): McPalette {
  return tintedLightPalette(baseHex);
}

export function wallPalette(accent: string, soft: string, hero: string): McPalette {
  return wallPaletteMode(accent, soft, hero, false);
}

export function resolveThemePalette(theme: string, appearanceMode: string, systemDark: boolean, customBg: string,
  wallAccentHex: string, wallSoftHex: string, wallHeroHex: string): McPalette {
  const dark = resolveThemeMode(appearanceMode, systemDark) === 'dark';
  if (theme === 'custom') {
    return dark ? tintedDarkPalette(customBg) : tintedLightPalette(customBg);
  }
  if (theme === 'wall') {
    const accent = sanitizeAccentHex(wallAccentHex);
    return wallPaletteMode(accent, wallSoftHex, wallHeroHex, dark);
  }
  const spec = themeSpecOf(theme);
  if (spec === undefined) {
    return dark ? PAPER_DARK : PAPER;
  }
  return dark ? spec.dark : spec.light;
}

export function resolveAccentPalette(base: McPalette, input: McAccentInput, dark: boolean): McAccentResult {
  const mode = sanitizeAccentMode(input.mode);
  let candidate = base.accent;
  let fallback = false;
  let adjusted = false;
  if (mode === 'preset') {
    candidate = sanitizeAccentHex(input.hex);
  } else if (mode === 'club') {
    const club = sanitizeHex(input.clubHex, '');
    if (club.length > 0) {
      candidate = club;
    } else {
      candidate = base.accent;
      fallback = true;
    }
  } else if (mode === 'wall') {
    const wall = sanitizeHex(input.wallHex, '');
    if (wall.length > 0) {
      candidate = wall;
    } else {
      candidate = base.accent;
      fallback = true;
    }
  }
  if (mode !== 'theme') {
    let guard = 0;
    while (contrastRatio(candidate, base.bg) < 3.0 && guard < 12) {
      candidate = mixToward(candidate, dark ? '#FFFFFF' : '#000000', 0.22);
      adjusted = true;
      guard += 1;
    }
    if (contrastRatio(candidate, base.bg) < 3.0) {
      candidate = base.accent;
      fallback = true;
      adjusted = false;
    }
  }
  const soft = mode === 'theme' ? base.accentSoft
    : (dark ? mixToward(candidate, base.card, 0.72) : mixToward(candidate, '#FFFFFF', 0.88));
  const hero = mixToward(candidate, '#000000', dark ? 0.68 : 0.72);
  const onAccent = bestOnAccent(candidate);
  const next: McPalette = {
    bg: base.bg,
    card: base.card,
    cardSoft: base.cardSoft,
    ink: base.ink,
    inkSoft: base.inkSoft,
    muted: base.muted,
    line: base.line,
    accent: candidate,
    accentSoft: soft,
    navBg: base.navBg,
    navActive: candidate,
    heroBg: hero,
    heroInk: base.heroInk,
    chip: base.chip,
    success: base.success,
    warning: base.warning,
    danger: base.danger,
    info: base.info,
    onAccent: onAccent,
    scrim: base.scrim,
    shadow: base.shadow,
  };
  return {
    palette: next,
    accent: candidate,
    accentSoft: soft,
    onAccent: onAccent,
    adjusted: adjusted,
    fallback: fallback,
  };
}

export function glassCard(p: McPalette, level: number): string {
  if (level <= 0) {
    return p.card;
  }
  const alpha = level === 1 ? 0.94 : (level === 2 ? 0.84 : 0.7);
  return withAlpha(p.card, alpha);
}

export function glassSoft(p: McPalette, level: number): string {
  if (level <= 0) {
    return p.cardSoft;
  }
  const alpha = level === 1 ? 0.92 : (level === 2 ? 0.8 : 0.64);
  return withAlpha(p.cardSoft, alpha);
}

export function glassBlur(level: number): BlurStyle {
  if (level >= 3) {
    return BlurStyle.COMPONENT_ULTRA_THICK;
  }
  if (level === 2) {
    return BlurStyle.COMPONENT_THICK;
  }
  if (level === 1) {
    return BlurStyle.COMPONENT_THIN;
  }
  return BlurStyle.NONE;
}

export function isNight(theme: string): boolean {
  return theme === 'night';
}

export function isNightFor(theme: string, appearanceMode: string, systemDark: boolean): boolean {
  return resolveThemeMode(appearanceMode, systemDark) === 'dark';
}

export function blobSecond(theme: string, accent: string = ''): string {
  if (theme === 'wall') {
    return accent.length > 0 ? accent : dynAccent;
  }
  if (theme === 'night') {
    return '#1F6FEB';
  }
  if (theme === 'mist') {
    return '#2D9CD2';
  }
  return '#2D7DD2';
}

export function blobThird(theme: string): string {
  if (theme === 'night') {
    return '#1B6B4F';
  }
  if (theme === 'mist') {
    return '#C7A64A';
  }
  return '#7BC8A4';
}

export function clickScale(): ClickEffect {
  return { level: ClickEffectLevel.LIGHT, scale: 0.94 };
}

export function withAlpha(hex: string, alpha: number): string {
  const clean = hex.replace('#', '');
  if (clean.length < 6) {
    return hex;
  }
  const a = Math.round(Math.min(1, Math.max(0, alpha)) * 255);
  const hexA = a.toString(16).padStart(2, '0');
  return `#${hexA}${clean.substring(0, 6)}`;
}

export const MOTION_FAST: number = 150;
export const MOTION_BASE: number = 240;
export const MOTION_SLOW: number = 320;

export function motionCurve(): ICurve {
  return motionCurveFor(32);
}

export function enterTransition(): TransitionEffect {
  const duration = motionDuration(MOTION_BASE);
  return TransitionEffect.OPACITY
    .combine(TransitionEffect.translate({ y: 12 }))
    .animation({ duration: duration, curve: Curve.FastOutSlowIn });
}

export function pageSwap(): TransitionEffect {
  const enter = TransitionEffect.OPACITY
    .combine(TransitionEffect.translate({ y: 10 }))
    .animation({ duration: motionDuration(MOTION_BASE), curve: Curve.FastOutSlowIn });
  const exit = TransitionEffect.OPACITY.animation({ duration: motionDuration(MOTION_FAST), curve: Curve.FastOutSlowIn });
  return TransitionEffect.asymmetric(enter, exit);
}

export function fadeTransition(): TransitionEffect {
  return fadeTransitionFor(MOTION_FAST);
}
