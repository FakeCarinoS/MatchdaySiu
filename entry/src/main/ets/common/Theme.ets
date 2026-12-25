import { curves } from '@kit.ArkUI';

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
}

const PAPER: McPalette = {
  bg: '#F1F3F5',
  card: '#FFFFFF',
  cardSoft: '#F7F8FA',
  ink: '#182431',
  inkSoft: '#4E5969',
  muted: '#8A9199',
  line: '#E6E8EB',
  accent: '#0A59F7',
  accentSoft: '#E8F0FE',
  navBg: '#FFFFFF',
  navActive: '#0A59F7',
  heroBg: '#0B2B5B',
  heroInk: '#EAF1FF',
  chip: '#0F182431',
};

const MIST: McPalette = {
  bg: '#EDF3F2',
  card: '#FFFFFF',
  cardSoft: '#F4F9F8',
  ink: '#0F2624',
  inkSoft: '#3C5553',
  muted: '#7C918F',
  line: '#DCE7E5',
  accent: '#0F766E',
  accentSoft: '#DCF0ED',
  navBg: '#FFFFFF',
  navActive: '#0F766E',
  heroBg: '#0C3634',
  heroInk: '#E9F6F4',
  chip: '#0F0F2624',
};

const NIGHT: McPalette = {
  bg: '#000000',
  card: '#1C1C1E',
  cardSoft: '#242427',
  ink: '#F5F5F7',
  inkSoft: '#C9CBD2',
  muted: '#8E9099',
  line: '#2C2C2F',
  accent: '#4C8DFF',
  accentSoft: '#16243C',
  navBg: '#0E0E10',
  navActive: '#4C8DFF',
  heroBg: '#16233B',
  heroInk: '#E8F0FF',
  chip: '#1FFFFFFF',
};

const SAND: McPalette = {
  bg: '#F6F1E4',
  card: '#FFFCF4',
  cardSoft: '#FBF7EC',
  ink: '#2A2118',
  inkSoft: '#5C5044',
  muted: '#8E8375',
  line: '#EBE2D0',
  accent: '#A8761E',
  accentSoft: '#F7EBD2',
  navBg: '#FFFCF4',
  navActive: '#A8761E',
  heroBg: '#3A2C15',
  heroInk: '#FBF3E2',
  chip: '#0F2A2118',
};

const FOG: McPalette = {
  bg: '#EEF0F2',
  card: '#FFFFFF',
  cardSoft: '#F6F7F9',
  ink: '#1B1F24',
  inkSoft: '#4B535C',
  muted: '#858D96',
  line: '#E2E5E8',
  accent: '#4A6B8A',
  accentSoft: '#E6EDF4',
  navBg: '#FFFFFF',
  navActive: '#4A6B8A',
  heroBg: '#22303D',
  heroInk: '#EDF2F7',
  chip: '#0F1B1F24',
};

let dynAccent: string = '#0A59F7';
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
    return {
      bg: PAPER.bg,
      card: PAPER.card,
      cardSoft: PAPER.cardSoft,
      ink: PAPER.ink,
      inkSoft: PAPER.inkSoft,
      muted: PAPER.muted,
      line: PAPER.line,
      accent: dynAccent,
      accentSoft: dynSoft,
      navBg: PAPER.navBg,
      navActive: dynAccent,
      heroBg: dynHero,
      heroInk: PAPER.heroInk,
      chip: PAPER.chip,
    };
  }
  return PAPER;
}

export function tintedPalette(baseHex: string): McPalette {
  let hex = baseHex.trim();
  if (hex.length === 7 && hex.substring(0, 1) === '#') {
    let r = parseInt(hex.substring(1, 3), 16);
    let g = parseInt(hex.substring(3, 5), 16);
    let b = parseInt(hex.substring(5, 7), 16);
    if (Number.isNaN(r) || Number.isNaN(g) || Number.isNaN(b)) {
      return PAPER;
    }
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
    };
  }
  return PAPER;
}

export function wallPalette(accent: string, soft: string, hero: string): McPalette {
  return {
    bg: PAPER.bg,
    card: PAPER.card,
    cardSoft: PAPER.cardSoft,
    ink: PAPER.ink,
    inkSoft: PAPER.inkSoft,
    muted: PAPER.muted,
    line: PAPER.line,
    accent: accent,
    accentSoft: soft,
    navBg: PAPER.navBg,
    navActive: accent,
    heroBg: hero,
    heroInk: PAPER.heroInk,
    chip: PAPER.chip,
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
  return curves.springCurve(0, 1, 300, 32);
}

export function enterTransition(): TransitionEffect {
  return TransitionEffect.OPACITY
    .combine(TransitionEffect.translate({ y: 12 }))
    .animation({ duration: MOTION_BASE, curve: Curve.FastOutSlowIn });
}

export function pageSwap(): TransitionEffect {
  const enter = TransitionEffect.OPACITY
    .combine(TransitionEffect.translate({ y: 10 }))
    .animation({ duration: MOTION_BASE, curve: Curve.FastOutSlowIn });
  const exit = TransitionEffect.OPACITY.animation({ duration: MOTION_FAST, curve: Curve.FastOutSlowIn });
  return TransitionEffect.asymmetric(enter, exit);
}

export function fadeTransition(): TransitionEffect {
  return TransitionEffect.OPACITY.animation({ duration: MOTION_FAST, curve: Curve.FastOutSlowIn });
}
