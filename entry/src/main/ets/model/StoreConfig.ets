export const HOME_CARDS: string[] = ['next', 'last', 'standing', 'scorers', 'squad', 'quick'];

export const MODULES: string[] = [
  'home',
  'fixtures',
  'standings',
  'squad',
  'teamdata',
  'club',
  'news',
  'explore',
  'settings',
];

export const QUICK_KEYS: string[] = [
  'explore',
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

export const LAYOUT_PRESET_IDS: string[] = ['default', 'matchday', 'minimal', 'custom'];

export interface McLayoutPreset {
  id: string;
  nameZh: string;
  nameEn: string;
  descZh: string;
  descEn: string;
  homeCards: string[];
  dockModules: string[];
  dockMode: string;
  dockStyle: string;
  quickHidden: string[];
  quickOrder: string[];
}

export const LAYOUT_PRESETS: McLayoutPreset[] = [
  {
    id: 'default',
    nameZh: '默认',
    nameEn: 'Default',
    descZh: '全部首页卡片、常用底栏与快捷入口',
    descEn: 'All home cards, common dock modules and shortcuts',
    homeCards: HOME_CARDS.slice(),
    dockModules: ['fixtures', 'standings', 'squad'],
    dockMode: 'smart',
    dockStyle: 'float',
    quickHidden: [],
    quickOrder: QUICK_KEYS.slice(),
  },
  {
    id: 'matchday',
    nameZh: '观赛',
    nameEn: 'Matchday',
    descZh: '聚焦下场比赛、积分榜与赛程',
    descEn: 'Focus on the next match, standings and fixtures',
    homeCards: ['next', 'standing', 'scorers', 'last', 'quick', 'squad'],
    dockModules: ['fixtures', 'standings', 'news'],
    dockMode: 'smart',
    dockStyle: 'float',
    quickHidden: ['teamdata', 'club'],
    quickOrder: ['fixtures', 'standings', 'explore', 'squad', 'news', 'settings', 'teamdata', 'club'],
  },
  {
    id: 'minimal',
    nameZh: '极简',
    nameEn: 'Minimal',
    descZh: '仅保留比赛与快捷入口，固定底栏',
    descEn: 'Only matches and quick shortcuts, fixed dock',
    homeCards: ['next', 'quick'],
    dockModules: ['fixtures'],
    dockMode: 'dock',
    dockStyle: 'float',
    quickHidden: ['explore', 'teamdata', 'club', 'news', 'squad', 'settings'],
    quickOrder: ['fixtures', 'standings', 'explore', 'squad', 'teamdata', 'club', 'news', 'settings'],
  },
];

export function layoutPresets(): McLayoutPreset[] {
  return LAYOUT_PRESETS.slice();
}

export function layoutPresetById(id: string): McLayoutPreset | undefined {
  for (let i = 0; i < LAYOUT_PRESETS.length; i++) {
    if (LAYOUT_PRESETS[i].id === id) {
      return LAYOUT_PRESETS[i];
    }
  }
  return undefined;
}
