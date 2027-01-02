import { McPalette, withAlpha } from './Theme';

export interface McSurfaceConfig {
  frosted: boolean;
  glass: number;
  glassStrength: number;
  cardOpacity: number;
  effectMode: string;
  bgUri: string;
  bgVeilStrength: number;
}

export function surfaceConfigOf(frosted: boolean, glass: number, glassStrength: number, cardOpacity: number,
  effectMode: string, bgUri: string, bgVeilStrength: number): McSurfaceConfig {
  return {
    frosted: frosted,
    glass: glass,
    glassStrength: glassStrength,
    cardOpacity: cardOpacity,
    effectMode: effectMode,
    bgUri: bgUri,
    bgVeilStrength: bgVeilStrength,
  };
}

export function surfaceStrengthRatio(cfg: McSurfaceConfig): number {
  const value = Number.isNaN(cfg.glassStrength) ? 62 : cfg.glassStrength;
  return Math.min(100, Math.max(0, value)) / 100;
}

export function cardOpacityFactor(cfg: McSurfaceConfig): number {
  const value = Number.isNaN(cfg.cardOpacity) ? 100 : cfg.cardOpacity;
  return Math.min(100, Math.max(50, value)) / 100;
}

export function frostActive(cfg: McSurfaceConfig): boolean {
  return cfg.frosted && cfg.glass > 0;
}

export function computeSurface(p: McPalette, cfg: McSurfaceConfig): string {
  const factor = cardOpacityFactor(cfg);
  if (!frostActive(cfg)) {
    return factor >= 0.999 ? p.card : withAlpha(p.card, factor);
  }
  const alpha = (0.82 - surfaceStrengthRatio(cfg) * 0.44) * factor;
  return withAlpha(p.card, Math.min(1, Math.max(0, alpha)));
}

export function computeSurfaceSoft(p: McPalette, cfg: McSurfaceConfig): string {
  const factor = cardOpacityFactor(cfg);
  if (!frostActive(cfg)) {
    return factor >= 0.999 ? p.cardSoft : withAlpha(p.cardSoft, factor);
  }
  const alpha = (0.78 - surfaceStrengthRatio(cfg) * 0.46) * factor;
  return withAlpha(p.cardSoft, Math.min(1, Math.max(0, alpha)));
}

export function computeSurfaceStrong(p: McPalette, cfg: McSurfaceConfig): string {
  const alpha = 0.62 + 0.34 * cardOpacityFactor(cfg);
  return withAlpha(p.card, Math.min(1, Math.max(0, alpha)));
}

export function computeEdgeColor(p: McPalette, cfg: McSurfaceConfig): string {
  const base = p.ink.length > 0 ? p.ink : '#182431';
  return withAlpha(base, frostActive(cfg) ? 0.16 : 0.08);
}

export function computeBgVeil(cfg: McSurfaceConfig): number {
  if (!frostActive(cfg)) {
    return 0;
  }
  if (cfg.bgUri.length > 0) {
    const strength = Number.isNaN(cfg.bgVeilStrength) ? 62 : cfg.bgVeilStrength;
    const clamped = Math.min(100, Math.max(0, strength));
    return clamped / 100 * 0.62;
  }
  return surfaceStrengthRatio(cfg) * 0.42;
}

export function computeBgBlur(cfg: McSurfaceConfig): BlurStyle {
  if (!frostActive(cfg)) {
    return BlurStyle.NONE;
  }
  const ratio = surfaceStrengthRatio(cfg);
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

export function computeEffectRadius(cfg: McSurfaceConfig): number {
  if (!frostActive(cfg)) {
    return 0;
  }
  return Math.round(2 + surfaceStrengthRatio(cfg) * 10);
}

export function computeCardEffect(cfg: McSurfaceConfig): BackgroundEffectOptions {
  const radius = computeEffectRadius(cfg);
  const ratio = surfaceStrengthRatio(cfg);
  const opts: BackgroundEffectOptions = {
    radius: radius,
    saturation: radius > 0 ? 1 + ratio * 0.5 : 1,
    brightness: radius > 0 ? 1 + ratio * 0.06 : 1,
  };
  return opts;
}

export function computeRowEffect(cfg: McSurfaceConfig): BackgroundEffectOptions {
  const radius = Math.min(4, computeEffectRadius(cfg));
  const opts: BackgroundEffectOptions = {
    radius: radius,
    saturation: radius > 0 ? 1 + surfaceStrengthRatio(cfg) * 0.25 : 1,
    brightness: 1,
  };
  return opts;
}

export function computeCardBlur(cfg: McSurfaceConfig): BlurStyle {
  if (!frostActive(cfg) || cfg.effectMode !== 'native') {
    return BlurStyle.NONE;
  }
  const strength = Number.isNaN(cfg.glassStrength) ? 62 : cfg.glassStrength;
  if (strength > 75) {
    return BlurStyle.COMPONENT_ULTRA_THICK;
  }
  if (strength > 35) {
    return BlurStyle.COMPONENT_THICK;
  }
  return BlurStyle.COMPONENT_THIN;
}
