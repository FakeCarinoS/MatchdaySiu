import { store } from '../model/Store';
import { McNamed } from '../model/Types';

export function isEn(): boolean {
  return store().resolvedLang() === 'en';
}

export function t(zh: string, en: string): string {
  return isEn() ? en : zh;
}

export function tr(resName: string, zh: string, en: string): string {
  return store().text(resName, zh, en);
}

export function teamName(team: McNamed | undefined): string {
  if (team === undefined) {
    return '';
  }
  return isEn() && (team.name_en ?? '').length > 0 ? (team.name_en ?? '') : (team.name ?? '');
}

export function moduleLabel(key: string): string {
  if (key === 'home') {
    return t('主页', 'Home');
  }
  if (key === 'fixtures') {
    return t('赛程日历', 'Fixtures');
  }
  if (key === 'standings') {
    return t('赛事排名', 'Standings');
  }
  if (key === 'squad') {
    return t('主队阵容', 'Squad');
  }
  if (key === 'teamdata') {
    return t('主队数据', 'Team data');
  }
  if (key === 'club') {
    return t('主队信息', 'Club');
  }
  if (key === 'news') {
    return t('主队动态', 'News');
  }
  if (key === 'explore') {
    return t('探索', 'Explore');
  }
  return t('我的', 'Me');
}

export function moduleShort(key: string): string {
  if (key === 'home') {
    return t('主页', 'Home');
  }
  if (key === 'fixtures') {
    return t('赛程', 'Games');
  }
  if (key === 'standings') {
    return t('排名', 'Table');
  }
  if (key === 'squad') {
    return t('阵容', 'Squad');
  }
  if (key === 'teamdata') {
    return t('数据', 'Stats');
  }
  if (key === 'club') {
    return t('主队', 'Club');
  }
  if (key === 'news') {
    return t('动态', 'News');
  }
  if (key === 'explore') {
    return t('探索', 'Explore');
  }
  return t('我的', 'Me');
}

export function compLabel(key: string): string {
  if (key === 'laliga') {
    return t('西甲', 'LaLiga');
  }
  if (key === 'epl') {
    return t('英超', 'Premier League');
  }
  if (key === 'bundesliga') {
    return t('德甲', 'Bundesliga');
  }
  if (key === 'seriea') {
    return t('意甲', 'Serie A');
  }
  if (key === 'ligue1') {
    return t('法甲', 'Ligue 1');
  }
  if (key === 'eng2') {
    return t('英冠', 'Championship');
  }
  if (key === 'ucl') {
    return t('欧冠', 'Champions League');
  }
  return key;
}

export function weekLabel(weekday: number): string {
  const zh: string[] = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  const en: string[] = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const idx = weekday >= 1 && weekday <= 7 ? weekday - 1 : 0;
  return isEn() ? en[idx] : zh[idx];
}

export function money(value: number): string {
  if (value >= 1000000000) {
    return `€${(value / 1000000000).toFixed(2)}B`;
  }
  if (value >= 1000000) {
    return `€${(value / 1000000).toFixed(1)}M`;
  }
  if (value >= 1000) {
    return `€${(value / 1000).toFixed(0)}K`;
  }
  return `€${value}`;
}

const POS_ZH: Record<string, string> = {
  'Goalkeeper': '门将',
  'Defender': '后卫',
  'Midfielder': '中场',
  'Forward': '前锋',
  'Attacker': '前锋',
  'Centre-Back': '中后卫',
  'Center-Back': '中后卫',
  'Right-Back': '右后卫',
  'Left-Back': '左后卫',
  'Defensive Midfield': '后腰',
  'Central Midfield': '中场',
  'Attacking Midfield': '前腰',
  'Right Midfield': '右中场',
  'Left Midfield': '左中场',
  'Right Winger': '右边锋',
  'Left Winger': '左边锋',
  'Centre-Forward': '中锋',
  'Center-Forward': '中锋',
  'Second Striker': '影锋',
  'Sweeper': '清道夫'
};

export function posLabel(raw: string): string {
  if (raw.length === 0) {
    return '';
  }
  if (isEn()) {
    return raw;
  }
  const hit = POS_ZH[raw];
  return hit === undefined ? raw : hit;
}

const TRANSFER_TYPE_ZH: Record<string, string> = {
  'transfer': '转会',
  'loan': '租借',
  'free': '自由转会',
  'internal': '内部流转',
  'loan_end': '租借回归',
  'undisclosed': '未公布'
};

export function transferTypeLabel(raw: string): string {
  if (raw.length === 0) {
    return '';
  }
  if (isEn()) {
    return raw;
  }
  const hit = TRANSFER_TYPE_ZH[raw];
  return hit === undefined ? raw : hit;
}
