import { fileIo, picker } from '@kit.CoreFileKit';
import { UIContext } from '@kit.ArkUI';
import { AppStore } from '../model/Store';
import { compLabel, t } from '../common/I18n';

function icsEscape(text: string): string {
  return text.replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\r?\n/g, '\\n');
}

function icsStamp(ms: number): string {
  const d = new Date(ms);
  const p2 = (v: number): string => (v < 10 ? `0${v}` : `${v}`);
  return `${d.getUTCFullYear()}${p2(d.getUTCMonth() + 1)}${p2(d.getUTCDate())}T${p2(d.getUTCHours())}${p2(d.getUTCMinutes())}${p2(d.getUTCSeconds())}Z`;
}

function icsParse(stamp: string): number {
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

function icsPlus(stamp: string, hours: number): string {
  const base = icsParse(stamp);
  return base > 0 ? icsStamp(base + hours * 3600000) : stamp;
}

function icsDayAfter(day: string): string {
  if (day.length !== 8) {
    return day;
  }
  const y = Number.parseInt(day.substring(0, 4), 10);
  const mo = Number.parseInt(day.substring(4, 6), 10) - 1;
  const d = Number.parseInt(day.substring(6, 8), 10);
  return icsStamp(Date.UTC(y, mo, d + 1, 0, 0, 0)).substring(0, 8);
}

function icsAlarm(stamp: string): string {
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

function icsFold(line: string): string {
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

export function buildIcsBody(s: AppStore, includePast: boolean): string {
  const lines: string[] = [];
  lines.push('BEGIN:VCALENDAR');
  lines.push('VERSION:2.0');
  lines.push('PRODID:-//Matchday Calendar//HarmonyOS//CN');
  lines.push('CALSCALE:GREGORIAN');
  const name = s.displayName(s.homeId);
  const matches = s.homeMatches;
  for (let i = 0; i < matches.length; i++) {
    const m = matches[i];
    const home = m.home?.name ?? '';
    const away = m.away?.name ?? '';
    const rawStart = (m.start_utc ?? '').replace(/[-:]/g, '').replace('.000Z', 'Z');
    const day = (m.date_cst ?? '').replace(/-/g, '');
    const confirmed = (m.time_confirmed ?? true) && rawStart.length > 0 && day.length === 8;
    const past = m.is_past ?? false;
    if (past && !includePast) {
      continue;
    }
    const score = (m.score_text ?? '').length > 0 ? ` ${m.score_text ?? ''}` : '';
    const tag = past ? t('[已结束]', '[Finished]') : (confirmed ? '' : t('[时间待定]', '[TBD]'));
    const title = `${compLabel(m.competition ?? '')} ${home} vs ${away}${score}`;
    lines.push('BEGIN:VEVENT');
    lines.push(`UID:${m.id ?? m.event_id ?? i}@matchday`);
    lines.push(`DTSTAMP:${confirmed ? rawStart : `${day}T000000Z`}`);
    if (confirmed) {
      lines.push(`DTSTART:${rawStart}`);
      lines.push(`DTEND:${icsPlus(rawStart, 2)}`);
    } else {
      lines.push(`DTSTART;VALUE=DATE:${day}`);
      lines.push(`DTEND;VALUE=DATE:${icsDayAfter(day)}`);
    }
    lines.push(`SUMMARY:${icsEscape(`${tag.length > 0 ? `${tag} ` : ''}${title}`)}`);
    if ((m.venue ?? '').length > 0) {
      lines.push(`LOCATION:${icsEscape(m.venue ?? '')}`);
    }
    const kickoff = confirmed ? (m.time_cst ?? '') : t('时间待定', 'TBD');
    lines.push(`DESCRIPTION:${icsEscape(`${name} · ${m.date_cst ?? ''} ${kickoff} (UTC+8)`)}`);
    if (!past && confirmed) {
      const alarm = icsAlarm(rawStart);
      if (alarm.length > 0) {
        lines.push('BEGIN:VALARM');
        lines.push('ACTION:DISPLAY');
        lines.push(`DESCRIPTION:${icsEscape(`${home} vs ${away} · ${t('明天开球', 'kicks off tomorrow')}`)}`);
        lines.push(`TRIGGER;VALUE=DATE-TIME:${alarm}`);
        lines.push('END:VALARM');
      }
    }
    lines.push('END:VEVENT');
  }
  lines.push('END:VCALENDAR');
  return lines.map((line: string) => icsFold(line)).join('\r\n') + '\r\n';
}

export async function exportHomeIcs(s: AppStore, includePast: boolean): Promise<string> {
  const ctx = s.context();
  if (ctx === undefined) {
    return 'fail';
  }
  const body = buildIcsBody(s, includePast);
  try {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [`matchday-${s.homeId}.ics`];
    const documentPicker = new picker.DocumentViewPicker(ctx);
    const uris = await documentPicker.save(options);
    if (uris.length === 0) {
      return 'cancel';
    }
    const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    fileIo.writeSync(file.fd, body);
    fileIo.closeSync(file);
    return 'ok';
  } catch (error) {
    return 'fail';
  }
}

export function askExportScope(ui: UIContext, onPick: (includePast: boolean) => void): void {
  ui.showAlertDialog({
    title: t('导出日历', 'Export calendar'),
    message: t('选择导出范围：未来场次带提醒；全部包含已结束比分。',
      'Pick a range: upcoming games keep reminders; all includes finished results.'),
    buttons: [
      {
        value: t('仅未开赛', 'Upcoming only'),
        action: () => {
          onPick(false);
        },
      },
      {
        value: t('全部（含已结束）', 'All (with results)'),
        action: () => {
          onPick(true);
        },
      },
      {
        value: t('取消', 'Cancel'),
        action: () => {
        },
      },
    ],
  });
}
