export interface McModuleIcon {
  name: string;
  fill: string;
}

const ICONS: Record<string, McModuleIcon> = {
  'home': { name: 'house', fill: 'house_fill' },
  'fixtures': { name: 'calendar', fill: 'calendar_fill' },
  'standings': { name: 'list_bullet_square', fill: 'list_bullet_square_fill' },
  'squad': { name: 'person_3', fill: 'person_3_fill' },
  'teamdata': { name: 'doc_text', fill: 'doc_text_fill' },
  'club': { name: 'star_trophy', fill: 'star_trophy_fill' },
  'news': { name: 'dot_radiowaves', fill: 'dot_radiowaves_message_fill' },
  'explore': { name: 'magnifyingglass', fill: 'magnifyingglass' },
  'settings': { name: 'person', fill: 'person_fill' },
  'look': { name: 'paintpalette', fill: 'paintpalette_fill' },
  'wallpaper': { name: 'photo_self_portrait', fill: 'photo_self_portrait' },
  'material': { name: 'square_on_square_fill', fill: 'square_on_square_fill' },
  'notify': { name: 'bell', fill: 'bell' },
  'dock': { name: 'circle_grid_2x2', fill: 'circle_grid_2x2' },
  'live': { name: 'dot_radiowaves', fill: 'dot_radiowaves_message_fill' },
  'data': { name: 'doc_text', fill: 'doc_text_fill' },
  'backup': { name: 'doc_text', fill: 'doc_text_fill' },
  'names': { name: 'person_3', fill: 'person_3_fill' },
  'about': { name: 'info_circle', fill: 'info_circle_fill' },
};

const FALLBACK: McModuleIcon = { name: 'house', fill: 'house_fill' };

function iconOf(key: string): McModuleIcon {
  const found = ICONS[key];
  return found === undefined ? FALLBACK : found;
}

export function moduleIcon(key: string, filled: boolean): Resource {
  const icon = iconOf(key);
  return $r(`sys.symbol.${filled ? icon.fill : icon.name}`);
}
