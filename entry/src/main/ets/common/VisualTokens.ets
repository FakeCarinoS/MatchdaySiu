export const DENSITY_OPTIONS: string[] = ['compact', 'standard', 'comfortable'];
export const LINE_HEIGHT_OPTIONS: number[] = [1.0, 1.15, 1.3];

export interface McDensitySpec {
  id: string;
  cardPadding: number;
  sectionGap: number;
  rowPaddingY: number;
  rowMinHeight: number;
  cardRadius: number;
  chipRadius: number;
  inputHeight: number;
  itemGap: number;
  iconBox: number;
}

export interface McVisualTokens {
  density: string;
  cardPadding: number;
  sectionGap: number;
  rowPaddingY: number;
  rowMinHeight: number;
  cardRadius: number;
  chipRadius: number;
  inputHeight: number;
  itemGap: number;
  iconBox: number;
  fontScale: number;
  lineHeightScale: number;
  largeTitle: number;
  title: number;
  sectionTitle: number;
  body: number;
  small: number;
  caption: number;
  tiny: number;
}

const DENSITY_COMPACT_SPEC: McDensitySpec = {
  id: 'compact',
  cardPadding: 10,
  sectionGap: 8,
  rowPaddingY: 4,
  rowMinHeight: 38,
  cardRadius: 14,
  chipRadius: 8,
  inputHeight: 32,
  itemGap: 6,
  iconBox: 26,
};

const DENSITY_STANDARD_SPEC: McDensitySpec = {
  id: 'standard',
  cardPadding: 14,
  sectionGap: 10,
  rowPaddingY: 6,
  rowMinHeight: 46,
  cardRadius: 18,
  chipRadius: 10,
  inputHeight: 36,
  itemGap: 8,
  iconBox: 30,
};

const DENSITY_COMFORTABLE_SPEC: McDensitySpec = {
  id: 'comfortable',
  cardPadding: 18,
  sectionGap: 14,
  rowPaddingY: 8,
  rowMinHeight: 54,
  cardRadius: 22,
  chipRadius: 12,
  inputHeight: 40,
  itemGap: 10,
  iconBox: 34,
};

export function sanitizeDensity(raw: string): string {
  if (DENSITY_OPTIONS.indexOf(raw) >= 0) {
    return raw;
  }
  return 'standard';
}

export function densitySpec(density: string): McDensitySpec {
  const id = sanitizeDensity(density);
  if (id === 'compact') {
    return DENSITY_COMPACT_SPEC;
  }
  if (id === 'comfortable') {
    return DENSITY_COMFORTABLE_SPEC;
  }
  return DENSITY_STANDARD_SPEC;
}

export function normalizeLineHeight(value: number): number {
  if (Number.isNaN(value)) {
    return 1.0;
  }
  if (value <= 1.08) {
    return 1.0;
  }
  if (value <= 1.22) {
    return 1.15;
  }
  return 1.3;
}

export function sanitizeFontScale(value: number): number {
  if (Number.isNaN(value)) {
    return 1;
  }
  return Math.min(1.2, Math.max(0.9, Math.round(value * 10) / 10));
}

function scaled(base: number, factor: number): number {
  return Math.round(base * factor * 10) / 10;
}

let cachedTokens: McVisualTokens | undefined = undefined;
let cachedDensity: string = '';
let cachedLineHeight: number = -1;
let cachedFontScale: number = -1;

export function visualTokens(density: string, lineHeightScale: number, fontScale: number): McVisualTokens {
  const spec = densitySpec(density);
  const scale = sanitizeFontScale(fontScale);
  const lh = normalizeLineHeight(lineHeightScale);
  if (cachedTokens !== undefined && cachedDensity === spec.id && cachedLineHeight === lh && cachedFontScale === scale) {
    return cachedTokens;
  }
  cachedDensity = spec.id;
  cachedLineHeight = lh;
  cachedFontScale = scale;
  cachedTokens = {
    density: spec.id,
    cardPadding: spec.cardPadding,
    sectionGap: spec.sectionGap,
    rowPaddingY: spec.rowPaddingY,
    rowMinHeight: spec.rowMinHeight,
    cardRadius: spec.cardRadius,
    chipRadius: spec.chipRadius,
    inputHeight: spec.inputHeight,
    itemGap: spec.itemGap,
    iconBox: spec.iconBox,
    fontScale: scale,
    lineHeightScale: lh,
    largeTitle: scaled(20, scale),
    title: scaled(17, scale),
    sectionTitle: scaled(15, scale),
    body: scaled(13, scale),
    small: scaled(11, scale),
    caption: scaled(10, scale),
    tiny: scaled(9, scale),
  };
  return cachedTokens;
}

export function fontSizeOf(base: number, fontScale: number): number {
  return scaled(base, sanitizeFontScale(fontScale));
}

export function lineHeightMultiple(lineHeightScale: number): number {
  return 1.35 * normalizeLineHeight(lineHeightScale);
}

export function lineHeightOf(fontSize: number, lineHeightScale: number): number {
  return Math.round(fontSize * lineHeightMultiple(lineHeightScale) * 10) / 10;
}
