import { reminderAgentManager } from '@kit.BackgroundTasksKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { store } from '../model/Store';
import { McMatch } from '../model/Types';

const DOMAIN: number = 0xA0030;
const MAX_REMINDERS: number = 8;
const LEAD_MS: number = 30 * 60000;

function buildRequest(match: McMatch, index: number, when: Date): reminderAgentManager.ReminderRequestCalendar | undefined {
  const s = store();
  const en = s.resolvedLang() === 'en';
  const home = en ? (match.home?.name_en ?? match.home?.name ?? '') : (match.home?.name ?? '');
  const away = en ? (match.away?.name_en ?? match.away?.name ?? '') : (match.away?.name ?? '');
  if (home.length === 0 || away.length === 0) {
    return undefined;
  }
  const dateTime: reminderAgentManager.LocalDateTime = {
    year: when.getFullYear(),
    month: when.getMonth() + 1,
    day: when.getDate(),
    hour: when.getHours(),
    minute: when.getMinutes(),
    second: 0,
  };
  const wantAgent: reminderAgentManager.WantAgent = {
    pkgName: 'com.fctools.matchday',
    abilityName: 'EntryAbility',
  };
  const request: reminderAgentManager.ReminderRequestCalendar = {
    reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR,
    dateTime: dateTime,
    title: s.text('reminder_title', '赛前提醒', 'Pre-match reminder'),
    content: `${home} vs ${away} ${s.text('reminder_30min_before', '30 分钟后开始', 'starts in 30 minutes')}`,
    expiredContent: `${home} vs ${away} ${s.text('reminder_started', '已开赛', 'has kicked off')}`,
    notificationId: 2000 + index,
    snoozeTimes: 0,
    wantAgent: wantAgent,
  };
  return request;
}

export async function clearMatchReminders(): Promise<void> {
  try {
    await reminderAgentManager.cancelAllReminders();
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'reminder', 'cancel failed %{public}s', err.message);
  }
}

export async function syncMatchReminders(): Promise<void> {
  const s = store();
  if (!s.notifyMatch) {
    await clearMatchReminders();
    return;
  }
  const list = s.homeMatches;
  const now = Date.now();
  const picked: McMatch[] = [];
  for (let i = 0; i < list.length && picked.length < MAX_REMINDERS; i++) {
    const m = list[i];
    if (s.matchIsFinal(m)) {
      continue;
    }
    const start = Date.parse(m.start_utc ?? '');
    if (Number.isNaN(start) || start - LEAD_MS <= now) {
      continue;
    }
    picked.push(m);
  }
  try {
    await reminderAgentManager.cancelAllReminders();
    for (let i = 0; i < picked.length; i++) {
      const start = Date.parse(picked[i].start_utc ?? '');
      const request = buildRequest(picked[i], i, new Date(start - LEAD_MS));
      if (request === undefined) {
        continue;
      }
      await reminderAgentManager.publishReminder(request);
    }
    hilog.info(DOMAIN, 'reminder', 'scheduled %{public}d reminders', picked.length);
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'reminder', 'publish failed %{public}s', err.message);
  }
}
