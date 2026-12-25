// Pure iCalendar formatting helpers with no HarmonyOS Kit dependencies.

export function icsEscape(text: string): string {
  return text.replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\r?\n/g, '\\n');
}

export function icsStamp(ms: number): string {
  const d = new Date(ms);
  const p2 = (v: number): string => (v < 10 ? `0${v}` : `${v}`);
  return `${d.getUTCFullYear()}${p2(d.getUTCMonth() + 1)}${p2(d.getUTCDate())}T${p2(d.getUTCHours())}${p2(d.getUTCMinutes())}${p2(d.getUTCSeconds())}Z`;
}

export function icsParse(stamp: string): number {
  if (stamp.length < 16) {
    return 0;
  }
  const y = Number.parseInt(stamp.substring(0, 4), 10);
  const mo = Number.parseInt(stamp.substring(4, 6), 10) - 1;
  const d = Number.parseInt(stamp.substring(6, 8), 10);
  const h = Number.parseInt(stamp.substring(9, 11), 10);
  const mi = Number.parseInt(stamp.substring(11, 13), 10);
  const s = Number.parseInt(stamp.substring(13, 15), 10);
  return Date.UTC(y, mo, d, h, mi, s);
}

export function icsPlus(stamp: string, hours: number): string {
  const base = icsParse(stamp);
  return base > 0 ? icsStamp(base + hours * 3600000) : stamp;
}

export function icsDayAfter(day: string): string {
  if (day.length !== 8) {
    return day;
  }
  const y = Number.parseInt(day.substring(0, 4), 10);
  const mo = Number.parseInt(day.substring(4, 6), 10) - 1;
  const d = Number.parseInt(day.substring(6, 8), 10);
  return icsStamp(Date.UTC(y, mo, d + 1, 0, 0, 0)).substring(0, 8);
}

export function icsAlarm(stamp: string): string {
  const base = icsParse(stamp);
  if (base <= 0) {
    return '';
  }
  const bj = new Date(base + 8 * 3600000);
  const alarmMs = Date.UTC(bj.getUTCFullYear(), bj.getUTCMonth(), bj.getUTCDate() - 1, 1, 0, 0);
  if (alarmMs <= Date.now()) {
    return '';
  }
  return icsStamp(alarmMs);
}

export function icsFold(line: string): string {
  if (line.length <= 73) {
    return line;
  }
  let out = line.substring(0, 73);
  let rest = line.substring(73);
  while (rest.length > 72) {
    out += `\r\n ${rest.substring(0, 72)}`;
    rest = rest.substring(72);
  }
  return `${out}\r\n ${rest}`;
}
