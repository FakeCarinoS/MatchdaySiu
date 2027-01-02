import { HOME_CARDS, MODULES, DOCK_MAX, QUICK_KEYS, LAYOUT_PRESET_IDS } from './StoreConfig';
import { APPEARANCE_MODES, ACCENT_MODES, THEME_IDS, DEFAULT_ACCENT_HEX } from '../common/Theme';
import { DENSITY_OPTIONS, normalizeLineHeight } from '../common/VisualTokens';
import { BG_SOURCES, BG_PRESET_IDS, DEFAULT_BG_PRESET, sanitizeBgPreset, sanitizeBgSource } from '../common/Backgrounds';

export const SCHEMA_VERSION: number = 2;
export const LAYOUT_PRESET_VALID: string[] = LAYOUT_PRESET_IDS;

export interface McSettingDef {
  key: string;
  group: string;
  page: string;
  kind: string;
  portable: boolean;
  resetScope: string;
  labelZh: string;
  labelEn: string;
  descZh: string;
  descEn: string;
  keywords: string;
}

export interface McSearchResult {
  key: string;
  title: string;
  desc: string;
  summary: string;
  group: string;
  groupLabel: string;
  page: string;
}

export const SETTING_GROUPS: string[] = ['appearance', 'layout', 'notify', 'data', 'backup', 'about'];

export const SETTING_DEFAULTS_STR: Record<string, string> = {
  'lang': 'system',
  'theme': 'paper',
  'customBg': '#EEF3E8',
  'effectMode': 'synthetic',
  'dockStyle': 'float',
  'dockMode': 'smart',
  'provider': 'auto',
  'mirror': '',
  'proxy': '',
  'nickname': '',
  'avatar': '',
  'avatarPreset': '',
  'homeId': '83',
  'bgUri': '',
  'feedDay': '',
  'feedVersion': '',
  'feedAt': '',
  'eurCnyDate': '',
  'appearanceMode': 'light',
  'accentMode': 'theme',
  'accentHex': DEFAULT_ACCENT_HEX,
  'bgSource': 'theme',
  'bgPreset': DEFAULT_BG_PRESET,
  'density': 'standard',
  'layoutPreset': 'custom',
};

export const SETTING_DEFAULTS_NUM: Record<string, number> = {
  'glass': 2,
  'glassStrength': 62,
  'cardOpacity': 100,
  'imStyle': 1,
  'bgVeil': 62,
  'quietStart': 23,
  'quietEnd': 7,
  'refreshMinutes': 10,
  'fontScale': 1,
  'eurCnyRate': 7.8,
  'feedAtMs': 0,
  'lineHeightScale': 1,
  'schemaVersion': 2,
};

export const SETTING_DEFAULTS_BOOL: Record<string, boolean> = {
  'frosted': true,
  'dockGrip': true,
  'glow': false,
  'notifyMatch': true,
  'notifyScore': true,
  'notifyNews': false,
  'notifyLiveView': true,
  'autoTheme': false,
  'netRefresh': true,
  'reduceMotion': false,
  'haptic': true,
};

export const SETTING_DEFAULTS_LIST: Record<string, string[]> = {
  'homeCards': [],
  'dockModules': [],
  'quickHide': [],
  'quickOrder': [],
  'follow': [],
  'favMatches': [],
  'favNews': [],
  'favPlayers': [],
  'favCoaches': [],
  'recentViews': [],
  'searchHistory': [],
  'seenHints': [],
  'readNews': [],
};

const SETTING_DEFS: McSettingDef[] = [
  // Appearance: theme & mode
  { key: 'theme', group: 'appearance', page: 'theme', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '主题', labelEn: 'Theme', descZh: '内置主题与自定义/壁纸主题', descEn: 'Built-in, custom and wallpaper themes',
    keywords: '主题 配色 皮肤 自定义 theme palette color skin theme' },
  { key: 'appearanceMode', group: 'appearance', page: 'theme', kind: 'segmented', portable: true, resetScope: 'appearance',
    labelZh: '外观模式', labelEn: 'Appearance mode', descZh: '跟随系统、浅色或深色', descEn: 'Follow system, light or dark',
    keywords: '外观 模式 浅色 深色 跟随系统 dark light auto 深色 浅色' },
  { key: 'autoTheme', group: 'appearance', page: 'theme', kind: 'switch', portable: true, resetScope: 'appearance',
    labelZh: '主题跟随系统', labelEn: 'Follow system theme', descZh: '兼容旧版开关，等同外观模式=跟随系统', descEn: 'Legacy mirror of appearance mode = follow system',
    keywords: '跟随系统 自动暗色 auto theme dark' },
  { key: 'accentMode', group: 'appearance', page: 'theme', kind: 'segmented', portable: true, resetScope: 'appearance',
    labelZh: '强调色来源', labelEn: 'Accent source', descZh: '主题、预设色板、主队色或壁纸取色', descEn: 'Theme, preset palette, club colour or wallpaper colour',
    keywords: '强调色 主色 高亮 主队 壁纸 accent color highlight club wallpaper' },
  { key: 'accentHex', group: 'appearance', page: 'theme', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '强调色', labelEn: 'Accent colour', descZh: '预设强调色色值', descEn: 'Preset accent colour value',
    keywords: '强调色 色板 预设 accent palette preset' },
  { key: 'customBg', group: 'appearance', page: 'theme', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '自定义底色', labelEn: 'Custom background', descZh: '自定义主题的底色', descEn: 'Base colour for the custom theme',
    keywords: '自定义 主题 底色 背景 custom theme' },
  // Appearance: background
  { key: 'bgSource', group: 'appearance', page: 'wallpaper', kind: 'segmented', portable: true, resetScope: 'appearance',
    labelZh: '背景来源', labelEn: 'Background source', descZh: '主题背景、预设或自定义照片', descEn: 'Theme, preset or custom photo',
    keywords: '背景 壁纸 照片 预设 background wallpaper photo' },
  { key: 'bgPreset', group: 'appearance', page: 'wallpaper', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '背景预设', labelEn: 'Background preset', descZh: '纯色、渐变或纹理背景', descEn: 'Solid, gradient or patterned background',
    keywords: '背景 预设 渐变 纹理 纯色 background preset gradient pattern' },
  { key: 'bgVeil', group: 'appearance', page: 'wallpaper', kind: 'slider', portable: true, resetScope: 'appearance',
    labelZh: '遮罩强度', labelEn: 'Background veil', descZh: '背景遮罩强度', descEn: 'Strength of the background veil',
    keywords: '遮罩 背景 模糊 veil dim' },
  { key: 'glow', group: 'appearance', page: 'wallpaper', kind: 'switch', portable: true, resetScope: 'appearance',
    labelZh: '氛围光', labelEn: 'Ambient glow', descZh: '背景上的柔和光斑', descEn: 'Soft colour blobs over the background',
    keywords: '光晕 氛围光 光斑 glow ambient' },
  { key: 'bgUri', group: 'appearance', page: 'wallpaper', kind: 'entry', portable: false, resetScope: 'appearance',
    labelZh: '自定义壁纸', labelEn: 'Custom wallpaper', descZh: '本机壁纸文件路径', descEn: 'Local wallpaper file path',
    keywords: '壁纸 照片 wallpaper photo' },
  // Appearance: material
  { key: 'frosted', group: 'appearance', page: 'material', kind: 'switch', portable: true, resetScope: 'appearance',
    labelZh: '磨玻璃界面', labelEn: 'Frosted glass', descZh: '启用磨砂玻璃表面', descEn: 'Enable frosted surfaces',
    keywords: '磨砂 玻璃 材质 frosted glass' },
  { key: 'glass', group: 'appearance', page: 'material', kind: 'slider', portable: true, resetScope: 'appearance',
    labelZh: '毛玻璃级别', labelEn: 'Glass level', descZh: '0-3 级毛玻璃强度', descEn: 'Glass intensity level 0-3',
    keywords: '玻璃 级别 强度 glass level' },
  { key: 'glassStrength', group: 'appearance', page: 'material', kind: 'slider', portable: true, resetScope: 'appearance',
    labelZh: '玻璃强度', labelEn: 'Glass strength', descZh: '毛玻璃强度百分比', descEn: 'Glass strength percentage',
    keywords: '玻璃 强度 glass strength' },
  { key: 'cardOpacity', group: 'appearance', page: 'material', kind: 'slider', portable: true, resetScope: 'appearance',
    labelZh: '卡片透明', labelEn: 'Card alpha', descZh: '卡片不透明度', descEn: 'Card opacity percentage',
    keywords: '卡片 透明 不透明 alpha opacity' },
  { key: 'effectMode', group: 'appearance', page: 'material', kind: 'segmented', portable: true, resetScope: 'appearance',
    labelZh: '渲染路线', labelEn: 'Render path', descZh: '合成层或原生材质', descEn: 'Layered synthetic or native material',
    keywords: '渲染 材质 原生 native synthetic' },
  { key: 'imStyle', group: 'appearance', page: 'material', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '沉浸光感', labelEn: 'Immersive light', descZh: '沉浸材质等级', descEn: 'Immersive material style level',
    keywords: '沉浸 光感 材质 immersive light' },
  // Appearance: readability & motion
  { key: 'fontScale', group: 'appearance', page: 'theme', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '字号', labelEn: 'Text size', descZh: '整体文字缩放', descEn: 'Global text scaling',
    keywords: '字号 字体 文字 大小 font size text' },
  { key: 'density', group: 'appearance', page: 'material', kind: 'segmented', portable: true, resetScope: 'appearance',
    labelZh: '界面密度', labelEn: 'Density', descZh: '紧凑、标准或舒适', descEn: 'Compact, standard or comfortable',
    keywords: '密度 紧凑 标准 舒适 间距 density compact comfortable' },
  { key: 'lineHeightScale', group: 'appearance', page: 'material', kind: 'choice', portable: true, resetScope: 'appearance',
    labelZh: '行高', labelEn: 'Line height', descZh: '文字行高系数', descEn: 'Line height multiplier',
    keywords: '行高 行距 可读性 readability line height' },
  { key: 'reduceMotion', group: 'appearance', page: 'material', kind: 'switch', portable: true, resetScope: 'appearance',
    labelZh: '减弱动效', labelEn: 'Reduce motion', descZh: '减少或跳过页面与浮层动画', descEn: 'Reduce or skip page and overlay animations',
    keywords: '减弱 动效 动画 motion animation reduce' },
  { key: 'haptic', group: 'appearance', page: 'material', kind: 'switch', portable: true, resetScope: 'appearance',
    labelZh: '触感反馈', labelEn: 'Haptic feedback', descZh: '操作触感震动开关', descEn: 'Vibration feedback on actions',
    keywords: '触感 震动 反馈 haptic vibrate' },
  // Layout
  { key: 'layoutPreset', group: 'layout', page: 'dock', kind: 'choice', portable: true, resetScope: 'layout',
    labelZh: '布局预设', labelEn: 'Layout preset', descZh: '默认、观赛、极简或自定义', descEn: 'Default, matchday, minimal or custom',
    keywords: '布局 预设 默认 观赛 极简 layout preset' },
  { key: 'homeCards', group: 'layout', page: 'dock', kind: 'entry', portable: true, resetScope: 'layout',
    labelZh: '首页卡片', labelEn: 'Home cards', descZh: '首页卡片顺序与显隐', descEn: 'Home card order and visibility',
    keywords: '首页 卡片 顺序 显隐 home card order' },
  { key: 'dockModules', group: 'layout', page: 'dock', kind: 'entry', portable: true, resetScope: 'layout',
    labelZh: '导航模块', labelEn: 'Navigation modules', descZh: '底栏/侧边导航模块顺序与显隐', descEn: 'Dock/side navigation modules and order',
    keywords: '导航 模块 底栏 侧边 dock navigation module' },
  { key: 'dockMode', group: 'layout', page: 'dock', kind: 'segmented', portable: true, resetScope: 'layout',
    labelZh: '导航形态', labelEn: 'Navigation style', descZh: '智能收纳、仅悬浮球或仅底栏', descEn: 'Smart, orb only or dock only',
    keywords: '导航 形态 底栏 悬浮球 智能 dock mode orb' },
  { key: 'dockStyle', group: 'layout', page: 'dock', kind: 'choice', portable: true, resetScope: 'layout',
    labelZh: '导航样式', labelEn: 'Dock style', descZh: '导航栏外观样式', descEn: 'Navigation bar visual style',
    keywords: '导航 样式 dock style' },
  { key: 'dockGrip', group: 'layout', page: 'dock', kind: 'switch', portable: true, resetScope: 'layout',
    labelZh: '智感握姿跟随左右手', labelEn: 'Follow operating hand', descZh: '悬浮球跟随操作手', descEn: 'Floating ball follows operating hand',
    keywords: '握姿 悬浮球 左右手 grip hand' },
  { key: 'quickHide', group: 'layout', page: 'dock', kind: 'entry', portable: true, resetScope: 'layout',
    labelZh: '快捷入口显隐', labelEn: 'Shortcut visibility', descZh: '首页快捷入口显隐', descEn: 'Home shortcut visibility',
    keywords: '快捷入口 隐藏 显隐 shortcut quick' },
  { key: 'quickOrder', group: 'layout', page: 'dock', kind: 'entry', portable: true, resetScope: 'layout',
    labelZh: '快捷入口顺序', labelEn: 'Shortcut order', descZh: '首页快捷入口顺序', descEn: 'Home shortcut order',
    keywords: '快捷入口 顺序 排序 shortcut quick order' },
  // Notifications & data
  { key: 'notifyMatch', group: 'notify', page: 'notify', kind: 'switch', portable: true, resetScope: 'none',
    labelZh: '主队赛程写入系统日历提醒', labelEn: 'Home fixtures in system calendar', descZh: '同步赛程与开球提醒', descEn: 'Sync fixtures with kick-off reminders',
    keywords: '通知 日历 赛程 提醒 calendar notify reminder' },
  { key: 'notifyScore', group: 'notify', page: 'notify', kind: 'switch', portable: true, resetScope: 'none',
    labelZh: '比分变化通知', labelEn: 'Score change alerts', descZh: '比分或状态变化通知', descEn: 'Alerts on score or status changes',
    keywords: '通知 比分 score notify' },
  { key: 'notifyNews', group: 'notify', page: 'notify', kind: 'switch', portable: true, resetScope: 'none',
    labelZh: '新闻推送', labelEn: 'News alerts', descZh: '新动态通知', descEn: 'Alerts on new stories',
    keywords: '通知 新闻 推送 news notify' },
  { key: 'notifyLiveView', group: 'notify', page: 'notify', kind: 'switch', portable: true, resetScope: 'none',
    labelZh: '比赛实况窗', labelEn: 'Live match Live View', descZh: '状态栏/锁屏实况比分', descEn: 'Live score on status bar/lock screen',
    keywords: '实况窗 状态栏 live view' },
  { key: 'quietStart', group: 'notify', page: 'notify', kind: 'slider', portable: true, resetScope: 'none',
    labelZh: '免打扰开始', labelEn: 'Quiet start', descZh: '免打扰开始小时', descEn: 'Quiet hours start hour',
    keywords: '免打扰 静音 quiet hours' },
  { key: 'quietEnd', group: 'notify', page: 'notify', kind: 'slider', portable: true, resetScope: 'none',
    labelZh: '免打扰结束', labelEn: 'Quiet end', descZh: '免打扰结束小时', descEn: 'Quiet hours end hour',
    keywords: '免打扰 静音 quiet hours' },
  { key: 'netRefresh', group: 'data', page: 'live', kind: 'switch', portable: true, resetScope: 'none',
    labelZh: '启动时自动更新', labelEn: 'Update on launch', descZh: '前台启动与手动刷新联网', descEn: 'Network refresh on launch and manual refresh',
    keywords: '联网 更新 刷新 network update' },
  { key: 'refreshMinutes', group: 'data', page: 'live', kind: 'slider', portable: true, resetScope: 'none',
    labelZh: '刷新间隔', labelEn: 'Refresh interval', descZh: '缓存有效期分钟数', descEn: 'Cache validity in minutes',
    keywords: '刷新 间隔 分钟 refresh interval' },
  { key: 'provider', group: 'data', page: 'live', kind: 'choice', portable: true, resetScope: 'none',
    labelZh: '数据源', labelEn: 'Data source', descZh: '自动降级、仅 ESPN 或镜像优先', descEn: 'Auto fallback, ESPN only or mirror first',
    keywords: '数据源 接口 镜像 provider source' },
  { key: 'mirror', group: 'data', page: 'live', kind: 'input', portable: true, resetScope: 'none',
    labelZh: '镜像根地址', labelEn: 'Mirror root', descZh: '备用镜像根地址', descEn: 'Fallback mirror root URL',
    keywords: '镜像 地址 代理 mirror url' },
  { key: 'proxy', group: 'data', page: 'live', kind: 'input', portable: true, resetScope: 'none',
    labelZh: '代理地址', labelEn: 'Proxy address', descZh: '网络请求代理地址', descEn: 'Network request proxy address',
    keywords: '代理 地址 proxy' },
  { key: 'homeId', group: 'data', page: 'wallpaper', kind: 'entry', portable: true, resetScope: 'none',
    labelZh: '主队', labelEn: 'Home club', descZh: '当前主队标识', descEn: 'Selected home club id',
    keywords: '主队 球队 home club team' },
  { key: 'nickname', group: 'data', page: 'about', kind: 'input', portable: false, resetScope: 'none',
    labelZh: '昵称', labelEn: 'Nickname', descZh: '个人昵称', descEn: 'Personal nickname', keywords: '昵称 名字 nickname name' },
  { key: 'avatar', group: 'data', page: 'about', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '头像', labelEn: 'Avatar', descZh: '个人头像文件', descEn: 'Personal avatar file', keywords: '头像 图片 avatar' },
  { key: 'avatarPreset', group: 'data', page: 'about', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '头像预设', labelEn: 'Avatar preset', descZh: '头像预设方案', descEn: 'Avatar preset option', keywords: '头像 预设 avatar' },
  { key: 'follow', group: 'data', page: 'about', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '关注球队', labelEn: 'Followed clubs', descZh: '关注的球队列表', descEn: 'Followed club ids', keywords: '关注 球队 follow club' },
  { key: 'favMatches', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '收藏比赛', labelEn: 'Saved matches', descZh: '收藏的比赛列表', descEn: 'Saved match ids', keywords: '收藏 比赛 favorite match' },
  { key: 'favNews', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '收藏新闻', labelEn: 'Saved news', descZh: '收藏的新闻列表', descEn: 'Saved news ids', keywords: '收藏 新闻 favorite news' },
  { key: 'favPlayers', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '收藏球员', labelEn: 'Saved players', descZh: '收藏的球员列表', descEn: 'Saved player ids', keywords: '收藏 球员 favorite player' },
  { key: 'favCoaches', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '收藏教练', labelEn: 'Saved coaches', descZh: '收藏的教练列表', descEn: 'Saved coach ids', keywords: '收藏 教练 favorite coach' },
  { key: 'recentViews', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '最近浏览', labelEn: 'Recent views', descZh: '最近浏览记录', descEn: 'Recent view history', keywords: '最近 浏览 历史 recent history' },
  { key: 'searchHistory', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '搜索历史', labelEn: 'Search history', descZh: '搜索历史记录', descEn: 'Search history', keywords: '搜索 历史 search history' },
  { key: 'readNews', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '已读新闻', labelEn: 'Read news', descZh: '已读新闻记录', descEn: 'Read news ids', keywords: '已读 新闻 read news' },
  { key: 'seenHints', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '已展示提示', labelEn: 'Seen hints', descZh: '已展示提示记录', descEn: 'Seen hint ids', keywords: '提示 引导 hint' },
  { key: 'feedDay', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '快照日期', labelEn: 'Snapshot day', descZh: '每日快照检查日期', descEn: 'Daily snapshot check day', keywords: '快照 缓存 snapshot feed' },
  { key: 'feedVersion', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '快照版本', labelEn: 'Snapshot version', descZh: '每日快照版本', descEn: 'Daily snapshot version', keywords: '快照 版本 snapshot feed' },
  { key: 'feedAt', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '快照时间', labelEn: 'Snapshot time', descZh: '每日快照时间', descEn: 'Daily snapshot time', keywords: '快照 时间 snapshot feed' },
  { key: 'feedAtMs', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '快照毫秒时间', labelEn: 'Snapshot epoch', descZh: '每日快照时间戳', descEn: 'Daily snapshot epoch', keywords: '快照 时间 snapshot feed' },
  { key: 'eurCnyRate', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '参考汇率', labelEn: 'Reference rate', descZh: '欧元兑人民币汇率', descEn: 'EUR to CNY reference rate', keywords: '汇率 汇率缓存 fx' },
  { key: 'eurCnyDate', group: 'data', page: 'data', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '汇率日期', labelEn: 'Rate date', descZh: '参考汇率日期', descEn: 'Reference rate date', keywords: '汇率 日期 fx' },
  // Backup & about
  { key: 'schemaVersion', group: 'about', page: 'about', kind: 'summary', portable: false, resetScope: 'none',
    labelZh: '设置版本', labelEn: 'Settings schema', descZh: '设置数据格式版本', descEn: 'Settings schema version', keywords: '版本 schema version' },
  { key: 'backup', group: 'backup', page: 'backup', kind: 'entry', portable: false, resetScope: 'none',
    labelZh: '配置备份与恢复', labelEn: 'Backup & restore', descZh: '导出或导入可移植配置文本', descEn: 'Export or import portable settings text',
    keywords: '备份 恢复 导入 导出 配置 剪贴板 backup restore import export config clipboard' },
];

export function settingDefs(): McSettingDef[] {
  return SETTING_DEFS.slice();
}

export function settingDefByKey(key: string): McSettingDef | undefined {
  for (let i = 0; i < SETTING_DEFS.length; i++) {
    if (SETTING_DEFS[i].key === key) {
      return SETTING_DEFS[i];
    }
  }
  return undefined;
}

export function allSettingKeys(): string[] {
  const out: string[] = [];
  for (let i = 0; i < SETTING_DEFS.length; i++) {
    if (SETTING_DEFS[i].key !== 'backup') {
      out.push(SETTING_DEFS[i].key);
    }
  }
  return out;
}

export function portableKeys(): string[] {
  const out: string[] = [];
  for (let i = 0; i < SETTING_DEFS.length; i++) {
    const def = SETTING_DEFS[i];
    if (def.portable && def.key !== 'backup') {
      out.push(def.key);
    }
  }
  return out;
}

export function isPortableKey(key: string): boolean {
  const def = settingDefByKey(key);
  return def !== undefined && def.portable;
}

export function resetScopeOf(key: string): string {
  const def = settingDefByKey(key);
  return def === undefined ? 'none' : def.resetScope;
}

export function keysForReset(scope: string): string[] {
  if (scope === 'all') {
    return allSettingKeys();
  }
  const out: string[] = [];
  for (let i = 0; i < SETTING_DEFS.length; i++) {
    const def = SETTING_DEFS[i];
    if (def.key !== 'backup' && def.resetScope === scope) {
      out.push(def.key);
    }
  }
  return out;
}

export function groupLabelOf(group: string, lang: string): string {
  const en = lang === 'en';
  if (group === 'appearance') {
    return en ? 'Appearance' : '外观';
  }
  if (group === 'layout') {
    return en ? 'Layout & navigation' : '布局与导航';
  }
  if (group === 'notify') {
    return en ? 'Notifications' : '通知与提醒';
  }
  if (group === 'data') {
    return en ? 'Data & storage' : '数据与存储';
  }
  if (group === 'backup') {
    return en ? 'Backup' : '备份';
  }
  if (group === 'about') {
    return en ? 'About' : '关于';
  }
  return en ? 'Settings' : '设置';
}

export function getDefaultStr(key: string, fallback: string): string {
  const value = SETTING_DEFAULTS_STR[key];
  return value === undefined ? fallback : value;
}

export function getDefaultNum(key: string, fallback: number): number {
  const value = SETTING_DEFAULTS_NUM[key];
  return value === undefined ? fallback : value;
}

export function getDefaultBool(key: string, fallback: boolean): boolean {
  const value = SETTING_DEFAULTS_BOOL[key];
  return value === undefined ? fallback : value;
}

export function getDefaultList(key: string): string[] {
  const value = SETTING_DEFAULTS_LIST[key];
  return value === undefined ? [] : value.slice();
}

export function sanitizeBool(raw: string | number | boolean | undefined, fallback: boolean): boolean {
  if (raw === undefined) {
    return fallback;
  }
  if (typeof raw === 'boolean') {
    return raw;
  }
  if (typeof raw === 'number') {
    if (raw === 1) {
      return true;
    }
    if (raw === 0) {
      return false;
    }
    return fallback;
  }
  const text = `${raw}`.trim().toLowerCase();
  if (text === 'true' || text === '1' || text === 'yes' || text === 'on') {
    return true;
  }
  if (text === 'false' || text === '0' || text === 'no' || text === 'off') {
    return false;
  }
  return fallback;
}

export function sanitizeNumber(raw: string | number | boolean | undefined, min: number, max: number,
  fallback: number, round: boolean = false): number {
  if (raw === undefined) {
    return fallback;
  }
  let value = fallback;
  if (typeof raw === 'number') {
    value = raw;
  } else if (typeof raw === 'string') {
    value = Number.parseFloat(raw);
  } else {
    return fallback;
  }
  if (Number.isNaN(value)) {
    return fallback;
  }
  const clamped = Math.min(max, Math.max(min, value));
  return round ? Math.round(clamped) : clamped;
}

export function sanitizeText(raw: string | number | boolean | undefined, fallback: string): string {
  if (raw === undefined) {
    return fallback;
  }
  if (typeof raw === 'string') {
    return raw;
  }
  if (typeof raw === 'number' || typeof raw === 'boolean') {
    return `${raw}`;
  }
  return fallback;
}

export function sanitizeEnum(raw: string | number | boolean | undefined, allowed: string[], fallback: string): string {
  if (raw === undefined) {
    return fallback;
  }
  const text = `${raw}`;
  return allowed.indexOf(text) >= 0 ? text : fallback;
}

export function parsePipeList(raw: string): string[] {
  if (raw.length === 0) {
    return [];
  }
  const out: string[] = [];
  const parts = raw.split('|');
  for (let i = 0; i < parts.length; i++) {
    const item = parts[i].trim();
    if (item.length > 0 && out.indexOf(item) < 0) {
      out.push(item);
    }
  }
  return out;
}

export function joinPipeList(list: string[]): string {
  return list.join('|');
}

export function sanitizeStringList(raw: string[] | undefined, allowed: string[], max: number): string[] {
  if (raw === undefined) {
    return [];
  }
  const out: string[] = [];
  for (let i = 0; i < raw.length; i++) {
    const key = raw[i];
    if (key.length === 0 || out.indexOf(key) >= 0) {
      continue;
    }
    if (allowed.length > 0 && allowed.indexOf(key) < 0) {
      continue;
    }
    out.push(key);
    if (max > 0 && out.length >= max) {
      break;
    }
  }
  return out;
}

export function sanitizeHomeCardList(raw: string[]): string[] {
  return sanitizeStringList(raw, HOME_CARDS, HOME_CARDS.length);
}

export function sanitizeDockModuleList(raw: string[]): string[] {
  const extras: string[] = [];
  for (let i = 0; i < MODULES.length; i++) {
    if (MODULES[i] !== 'home' && MODULES[i] !== 'settings') {
      extras.push(MODULES[i]);
    }
  }
  return sanitizeStringList(raw, extras, DOCK_MAX - 2);
}

export function sanitizeQuickOrderList(raw: string[]): string[] {
  return sanitizeStringList(raw, QUICK_KEYS, QUICK_KEYS.length);
}

export function sanitizeQuickHiddenList(raw: string[]): string[] {
  return sanitizeStringList(raw, QUICK_KEYS, QUICK_KEYS.length);
}

export function sanitizeThemeId(raw: string): string {
  return THEME_IDS.indexOf(raw) >= 0 ? raw : 'paper';
}

export function sanitizeAppearance(raw: string): string {
  return APPEARANCE_MODES.indexOf(raw) >= 0 ? raw : 'light';
}

export function sanitizeAccentModeValue(raw: string): string {
  return ACCENT_MODES.indexOf(raw) >= 0 ? raw : 'theme';
}

export function sanitizeDensityValue(raw: string): string {
  return DENSITY_OPTIONS.indexOf(raw) >= 0 ? raw : 'standard';
}

export function sanitizeBgSourceValue(raw: string): string {
  return sanitizeBgSource(raw);
}

export function sanitizeBgPresetValue(raw: string): string {
  return sanitizeBgPreset(raw);
}

export function sanitizeLayoutPresetValue(raw: string): string {
  return LAYOUT_PRESET_IDS.indexOf(raw) >= 0 ? raw : 'custom';
}

export function sanitizeRefreshMinutesValue(value: number): number {
  return sanitizeNumber(value, 5, 60, 10, true);
}

export function sanitizeFontScaleValue(value: number): number {
  return Math.min(1.2, Math.max(0.9, Math.round(sanitizeNumber(value, 0.9, 1.2, 1, false) * 10) / 10));
}

export function sanitizeLineHeightValue(value: number): number {
  return normalizeLineHeight(sanitizeNumber(value, 1.0, 1.3, 1.0, false));
}

export function searchSettingDefs(query: string, lang: string, summaries: Record<string, string>): McSearchResult[] {
  const rawQuery = query.trim().toLowerCase();
  if (rawQuery.length === 0) {
    return [];
  }
  const tokens: string[] = [];
  const parts = rawQuery.split(' ');
  for (let i = 0; i < parts.length; i++) {
    if (parts[i].length > 0) {
      tokens.push(parts[i]);
    }
  }
  if (tokens.length === 0) {
    return [];
  }
  const en = lang === 'en';
  const out: McSearchResult[] = [];
  for (let i = 0; i < SETTING_DEFS.length; i++) {
    const def = SETTING_DEFS[i];
    if (def.key === 'backup') {
      continue;
    }
    const groupLabel = groupLabelOf(def.group, lang);
    const hay = `${def.labelZh} ${def.labelEn} ${def.descZh} ${def.descEn} ${def.keywords} ${def.key} ${groupLabel}`.toLowerCase();
    let hit = true;
    for (let j = 0; j < tokens.length; j++) {
      if (hay.indexOf(tokens[j]) < 0) {
        hit = false;
        break;
      }
    }
    if (!hit) {
      continue;
    }
    const summary = summaries[def.key];
    out.push({
      key: def.key,
      title: en ? def.labelEn : def.labelZh,
      desc: en ? def.descEn : def.descZh,
      summary: summary === undefined ? '' : summary,
      group: def.group,
      groupLabel: groupLabel,
      page: def.page,
    });
  }
  return out;
}

export function portableSettingKeys(): string[] {
  return portableKeys();
}

export function bgSourceIds(): string[] {
  return BG_SOURCES.slice();
}

export function bgPresetIds(): string[] {
  return BG_PRESET_IDS.slice();
}

export function densityIds(): string[] {
  return DENSITY_OPTIONS.slice();
}
