import { fileIo, picker } from '@kit.CoreFileKit';
import { UIContext } from '@kit.ArkUI';
import { AppStore } from '../model/Store';
import { compLabel, t } from '../common/I18n';
import { icsAlarm, icsDayAfter, icsEscape, icsFold, icsPlus } from './IcsFormat';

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
