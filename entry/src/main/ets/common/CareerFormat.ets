export function euroText(value: number, en: boolean): string {
  if (value <= 0 || Number.isNaN(value)) {
    return '—';
  }
  if (en) {
    if (value >= 1000000000) {
      return `€${(value / 1000000000).toFixed(2)}B`;
    }
    if (value >= 1000000) {
      return `€${(value / 1000000).toFixed(1)}M`;
    }
    return `€${Math.round(value / 1000)}K`;
  }
  if (value >= 100000000) {
    return `${(value / 100000000).toFixed(2)} 亿欧`;
  }
  return `${Math.round(value / 10000)} 万欧`;
}

export function seasonShort(season: string): string {
  const clean = season.trim();
  const parts = clean.split('/');
  if (parts.length === 2 && parts[0].length === 4 && parts[1].length === 2) {
    return `${parts[0].substring(2)}/${parts[1]}`;
  }
  if (parts.length === 2 && parts[0].length === 4 && parts[1].length === 4) {
    return `${parts[0].substring(2)}/${parts[1].substring(2)}`;
  }
  return clean;
}
