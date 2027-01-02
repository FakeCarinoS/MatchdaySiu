export const BG_SOURCES: string[] = ['theme', 'preset', 'custom'];
export const BG_PRESET_IDS: string[] = ['aurora', 'stadium', 'paper', 'stripes', 'dusk'];
export const DEFAULT_BG_PRESET: string = 'aurora';

export interface McBgPreset {
  id: string;
  nameZh: string;
  nameEn: string;
  kind: string;
  colors: string[];
  angle: number;
  pattern: string;
  preview: string;
}

export interface McBgResolution {
  source: string;
  presetId: string;
  preset: McBgPreset;
  customUri: string;
  fallback: boolean;
}

const PRESET_LIST: McBgPreset[] = [
  {
    id: 'aurora',
    nameZh: '极光',
    nameEn: 'Aurora',
    kind: 'gradient',
    colors: ['#2D7DD2', '#7BC8A4', '#F1F3F5'],
    angle: 165,
    pattern: '',
    preview: '#2D7DD2',
  },
  {
    id: 'stadium',
    nameZh: '球场夜色',
    nameEn: 'Stadium night',
    kind: 'gradient',
    colors: ['#0B2B5B', '#0F766E', '#0A1626'],
    angle: 150,
    pattern: '',
    preview: '#0F766E',
  },
  {
    id: 'paper',
    nameZh: '素纸',
    nameEn: 'Paper',
    kind: 'solid',
    colors: ['#F1F3F5'],
    angle: 180,
    pattern: '',
    preview: '#F1F3F5',
  },
  {
    id: 'stripes',
    nameZh: '斜纹',
    nameEn: 'Stripes',
    kind: 'pattern',
    colors: ['#EEF3F8', '#DCE6F2', '#C8D7EA'],
    angle: 135,
    pattern: 'stripes',
    preview: '#C8D7EA',
  },
  {
    id: 'dusk',
    nameZh: '暮色',
    nameEn: 'Dusk',
    kind: 'gradient',
    colors: ['#3B2A5C', '#A8761E', '#F6F1E4'],
    angle: 200,
    pattern: '',
    preview: '#3B2A5C',
  },
];

export function bgPresets(): McBgPreset[] {
  return PRESET_LIST.slice();
}

export function sanitizeBgPreset(raw: string): string {
  if (BG_PRESET_IDS.indexOf(raw) >= 0) {
    return raw;
  }
  return DEFAULT_BG_PRESET;
}

export function bgPresetById(id: string): McBgPreset {
  const safe = sanitizeBgPreset(id);
  for (let i = 0; i < PRESET_LIST.length; i++) {
    if (PRESET_LIST[i].id === safe) {
      return PRESET_LIST[i];
    }
  }
  return PRESET_LIST[0];
}

export function sanitizeBgSource(raw: string): string {
  if (BG_SOURCES.indexOf(raw) >= 0) {
    return raw;
  }
  return 'theme';
}

export function resolveBackground(source: string, presetId: string, customUri: string,
  customAvailable: boolean): McBgResolution {
  const safeSource = sanitizeBgSource(source);
  const safePreset = sanitizeBgPreset(presetId);
  const preset = bgPresetById(safePreset);
  if (safeSource === 'custom') {
    if (customAvailable && customUri.length > 0) {
      return {
        source: 'custom',
        presetId: safePreset,
        preset: preset,
        customUri: customUri,
        fallback: false,
      };
    }
    return {
      source: 'preset',
      presetId: safePreset,
      preset: preset,
      customUri: '',
      fallback: true,
    };
  }
  if (safeSource === 'preset') {
    return {
      source: 'preset',
      presetId: safePreset,
      preset: preset,
      customUri: '',
      fallback: false,
    };
  }
  return {
    source: 'theme',
    presetId: safePreset,
    preset: preset,
    customUri: '',
    fallback: false,
  };
}
