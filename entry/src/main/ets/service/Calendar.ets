import { calendarManager } from '@kit.CalendarKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0xA0000;
const ACCOUNT: calendarManager.CalendarAccount = {
  name: 'MatchdayCalendar',
  type: calendarManager.CalendarType.LOCAL,
  displayName: '足球比赛日历',
};

export interface McCalendarEvent {
  title: string;
  description: string;
  startMs: number;
  endMs: number;
  remindMinutes: number;
}

async function ensurePermission(context: common.UIAbilityContext): Promise<boolean> {
  const permissions: Permissions[] = ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'];
  const at = abilityAccessCtrl.createAtManager();
  try {
    const result = await at.requestPermissionsFromUser(context, permissions);
    for (let i = 0; i < result.authResults.length; i++) {
      if (result.authResults[i] !== 0) {
        return false;
      }
    }
    return true;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'MCAPPCAL', 'permission failed %{public}d %{public}s', err.code, err.message);
    return false;
  }
}

async function ensureCalendar(context: common.UIAbilityContext): Promise<calendarManager.Calendar> {
  const mgr = calendarManager.getCalendarManager(context);
  try {
    return await mgr.getCalendar(ACCOUNT);
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'MCAPPCAL', 'get calendar failed %{public}d, creating', err.code);
    return await mgr.createCalendar(ACCOUNT);
  }
}

export async function addMatchToCalendar(context: common.UIAbilityContext, event: McCalendarEvent): Promise<boolean> {
  const granted = await ensurePermission(context);
  if (!granted) {
    return false;
  }
  const calendar = await ensureCalendar(context);
  const reminder: number[] = event.remindMinutes > 0 ? [event.remindMinutes] : [];
  const payload: calendarManager.Event = {
    title: event.title,
    description: event.description,
    type: calendarManager.EventType.NORMAL,
    startTime: event.startMs,
    endTime: event.endMs,
    reminderTime: reminder,
  };
  const id = await calendar.addEvent(payload);
  hilog.info(DOMAIN, 'MCAPPCAL', 'added event id=%{public}d start=%{public}s', id, new Date(event.startMs).toISOString());
  return true;
}
