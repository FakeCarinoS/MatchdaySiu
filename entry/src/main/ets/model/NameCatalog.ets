import {
  CustomNameOverride,
  CustomNameOverrides,
  McCustomNameView,
  McNamesFile,
  McZhNamesFile,
} from './Types';

export function nameKey(text: string): string {
  const lowered = text.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  return lowered.split('-').join(' ').split('\'').join(' ').split('.').join(' ').split('’').join(' ')
    .split(/\s+/).filter((part: string) => part.length > 0).join(' ');
}

export function cleanCustomDisplay(value: string): string {
  return value.replace(/[\r\n\t]/g, ' ').trim().slice(0, 24);
}

export function customNameFor(overrides: CustomNameOverrides, id: string, fallback: string): string {
  if (id.length > 0) {
    const byId = overrides.byId[id];
    if (byId !== undefined && byId.display.length > 0) {
      return byId.display;
    }
  }
  if (fallback.length > 0) {
    const byAlias = overrides.byAlias[nameKey(fallback)];
    if (byAlias !== undefined && byAlias.display.length > 0) {
      return byAlias.display;
    }
  }
  return '';
}

export function putCustomName(current: CustomNameOverrides, id: string, fallback: string, clean: string,
  updatedAt: number): CustomNameOverrides {
  const aliasKey = fallback.length > 0 ? nameKey(fallback) : '';
  const entry: CustomNameOverride = {
    display: clean,
    updatedAt: updatedAt,
    source: fallback,
    aliasKey: aliasKey,
  };
  const nextById: Record<string, CustomNameOverride> = {};
  const oldByIdKeys = Object.keys(current.byId);
  for (let i = 0; i < oldByIdKeys.length; i++) {
    nextById[oldByIdKeys[i]] = current.byId[oldByIdKeys[i]];
  }
  const nextByAlias: Record<string, CustomNameOverride> = {};
  const oldAliasKeys = Object.keys(current.byAlias);
  for (let i = 0; i < oldAliasKeys.length; i++) {
    nextByAlias[oldAliasKeys[i]] = current.byAlias[oldAliasKeys[i]];
  }
  if (id.length > 0) {
    nextById[id] = entry;
  }
  if (aliasKey.length > 0) {
    nextByAlias[aliasKey] = entry;
  }
  return { version: 1, byId: nextById, byAlias: nextByAlias };
}

export function removeCustomName(current: CustomNameOverrides, id: string, fallback: string): CustomNameOverrides {
  const nextById: Record<string, CustomNameOverride> = {};
  const oldByIdKeys = Object.keys(current.byId);
  for (let i = 0; i < oldByIdKeys.length; i++) {
    if (oldByIdKeys[i] !== id) {
      nextById[oldByIdKeys[i]] = current.byId[oldByIdKeys[i]];
    }
  }
  const aliasKey = fallback.length > 0 ? nameKey(fallback) : '';
  const nextByAlias: Record<string, CustomNameOverride> = {};
  const oldAliasKeys = Object.keys(current.byAlias);
  for (let i = 0; i < oldAliasKeys.length; i++) {
    if (oldAliasKeys[i] !== aliasKey) {
      nextByAlias[oldAliasKeys[i]] = current.byAlias[oldAliasKeys[i]];
    }
  }
  return { version: 1, byId: nextById, byAlias: nextByAlias };
}

export function listCustomNames(current: CustomNameOverrides): McCustomNameView[] {
  const out: McCustomNameView[] = [];
  const coveredAlias: string[] = [];
  const idKeys = Object.keys(current.byId);
  for (let i = 0; i < idKeys.length; i++) {
    const entry = current.byId[idKeys[i]];
    const aliasKey = entry.aliasKey ?? '';
    if (aliasKey.length > 0) {
      coveredAlias.push(aliasKey);
    }
    out.push({
      id: idKeys[i],
      aliasKey: aliasKey,
      display: entry.display,
      source: entry.source ?? '',
      updatedAt: entry.updatedAt,
    });
  }
  const aliasKeys = Object.keys(current.byAlias);
  for (let i = 0; i < aliasKeys.length; i++) {
    if (coveredAlias.indexOf(aliasKeys[i]) >= 0) {
      continue;
    }
    const entry = current.byAlias[aliasKeys[i]];
    out.push({
      id: '',
      aliasKey: aliasKeys[i],
      display: entry.display,
      source: entry.source ?? aliasKeys[i],
      updatedAt: entry.updatedAt,
    });
  }
  out.sort((a: McCustomNameView, b: McCustomNameView): number => b.updatedAt - a.updatedAt);
  return out;
}

export function parseCustomNames(text: string): CustomNameOverrides {
  try {
    const parsed = JSON.parse(text) as CustomNameOverrides;
    const byId: Record<string, CustomNameOverride> = {};
    const byAlias: Record<string, CustomNameOverride> = {};
    const srcById = parsed.byId ?? {};
    const idKeys = Object.keys(srcById);
    for (let i = 0; i < idKeys.length; i++) {
      const entry = srcById[idKeys[i]];
      const clean = cleanCustomDisplay(entry.display ?? '');
      if (clean.length > 0) {
        byId[idKeys[i]] = {
          display: clean,
          updatedAt: entry.updatedAt ?? 0,
          source: entry.source ?? '',
          aliasKey: entry.aliasKey ?? '',
        };
      }
    }
    const srcByAlias = parsed.byAlias ?? {};
    const aliasKeys = Object.keys(srcByAlias);
    for (let i = 0; i < aliasKeys.length; i++) {
      const entry = srcByAlias[aliasKeys[i]];
      const clean = cleanCustomDisplay(entry.display ?? '');
      if (clean.length > 0) {
        byAlias[aliasKeys[i]] = {
          display: clean,
          updatedAt: entry.updatedAt ?? 0,
          source: entry.source ?? '',
          aliasKey: aliasKeys[i],
        };
      }
    }
    return { version: 1, byId: byId, byAlias: byAlias };
  } catch (error) {
    return { version: 1, byId: {}, byAlias: {} };
  }
}

function zhPlayerName(id: string, canonical: string, zhNames: McZhNamesFile, isZh: boolean): string {
  if (!isZh) {
    return '';
  }
  const byId = (zhNames.players ?? {})[id];
  if (byId !== undefined && byId.length > 0) {
    return byId;
  }
  const byName = (zhNames.aliases ?? {})[nameKey(canonical)];
  return byName === undefined ? '' : byName;
}

export function canonicalNameFrom(text: string, overrides: CustomNameOverrides, names: McNamesFile,
  zhNames: McZhNamesFile, isZh: boolean): string {
  if (text.length === 0) {
    return text;
  }
  const key = nameKey(text);
  const customAlias = overrides.byAlias[key];
  if (customAlias !== undefined && customAlias.display.length > 0) {
    return customAlias.display;
  }
  const zhHit = (zhNames.aliases ?? {})[key];
  if (zhHit !== undefined && isZh) {
    return zhHit;
  }
  const aliases = names.aliases ?? {};
  const hit = aliases[key];
  return hit === undefined ? text : hit;
}

export function playerNameFrom(id: string, fallback: string, overrides: CustomNameOverrides,
  names: McNamesFile, zhNames: McZhNamesFile, isZh: boolean): string {
  const custom = customNameFor(overrides, id, fallback);
  if (custom.length > 0) {
    return custom;
  }
  const canonical = canonicalNameFrom(fallback, overrides, names, zhNames, isZh);
  const zh = zhPlayerName(id, canonical, zhNames, isZh);
  if (zh.length > 0) {
    return zh;
  }
  const entry = (names.players ?? {})[id];
  if (entry !== undefined && (entry.name ?? '').length > 0) {
    return entry.name ?? canonical;
  }
  return canonical;
}

export function playerShortFrom(id: string, fallback: string, overrides: CustomNameOverrides,
  names: McNamesFile, zhNames: McZhNamesFile, isZh: boolean): string {
  const custom = customNameFor(overrides, id, fallback);
  if (custom.length > 0) {
    const parts = custom.split('·');
    return parts.length > 1 ? parts[parts.length - 1] : custom;
  }
  const full = playerNameFrom(id, fallback, overrides, names, zhNames, isZh);
  const zh = zhPlayerName(id, full, zhNames, isZh);
  if (zh.length > 0) {
    const parts = zh.split('·');
    return parts.length > 1 ? parts[parts.length - 1] : zh;
  }
  if (full.length <= 12) {
    return full;
  }
  const words = full.split(' ');
  if (words.length > 1 && words[words.length - 1].length > 1) {
    return words[words.length - 1];
  }
  return full;
}

export function coachNameFrom(id: string, fallback: string, zhNames: McZhNamesFile, isZh: boolean): string {
  if (!isZh || fallback.length === 0) {
    return fallback;
  }
  const byId = (zhNames.coaches ?? {})[id];
  if (byId !== undefined && byId.length > 0) {
    return byId;
  }
  const byName = (zhNames.coaches ?? {})[nameKey(fallback)];
  return byName === undefined ? fallback : byName;
}

export function clubNameFrom(raw: string, zhNames: McZhNamesFile, isZh: boolean): string {
  if (!isZh || raw.length === 0) {
    return raw;
  }
  const key = nameKey(raw);
  const hit = (zhNames.clubs ?? {})[key];
  if (hit !== undefined && hit.length > 0) {
    return hit;
  }
  const alias = (zhNames.aliases ?? {})[key];
  return alias === undefined ? raw : alias;
}

export function countryNameFrom(raw: string, zhNames: McZhNamesFile, isZh: boolean): string {
  if (!isZh || raw.length === 0) {
    return raw;
  }
  const key = nameKey(raw);
  const hit = (zhNames.countries ?? {})[key];
  if (hit !== undefined && hit.length > 0) {
    return hit;
  }
  const alias = (zhNames.aliases ?? {})[key];
  return alias === undefined ? raw : alias;
}

export function stadiumNameFrom(raw: string, zhNames: McZhNamesFile, isZh: boolean): string {
  if (!isZh || raw.length === 0) {
    return raw;
  }
  const key = nameKey(raw);
  const hit = (zhNames.stadiums ?? {})[key];
  if (hit !== undefined && hit.length > 0) {
    return hit;
  }
  return raw;
}

export function cleanCityText(raw: string): string {
  let value = raw.trim();
  let i = 0;
  while (i < value.length) {
    const ch = value.charAt(i);
    if (ch >= '0' && ch <= '9' || ch === ' ' || ch === '-' || ch === ',') {
      i++;
    } else {
      break;
    }
  }
  if (i > 0 && i < value.length) {
    value = value.substring(i).trim();
  }
  return value;
}
