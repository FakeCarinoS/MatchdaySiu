import { notificationManager } from '@kit.NotificationKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore, store } from '../model/Store';

const DOMAIN: number = 0xA0010;
const NOTICE_ID: number = 1001;

export async function ensureNotify(ctx: common.UIAbilityContext): Promise<boolean> {
  try {
    let enabled = await notificationManager.isNotificationEnabled();
    if (!enabled) {
      await notificationManager.requestEnableNotification(ctx);
      enabled = await notificationManager.isNotificationEnabled();
    }
    return enabled;
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'notice', 'enable failed %{public}s', err.message);
    return false;
  }
}

export function inQuietHours(s: AppStore, hour: number): boolean {
  const start = s.quietStart;
  const end = s.quietEnd;
  if (start === end) {
    return false;
  }
  if (start < end) {
    return hour >= start && hour < end;
  }
  return hour >= start || hour < end;
}

export async function pushNotice(ctx: common.UIAbilityContext, title: string, text: string): Promise<boolean> {
  const s = store();
  if (inQuietHours(s, new Date().getHours())) {
    return false;
  }
  const ok = await ensureNotify(ctx);
  if (!ok) {
    return false;
  }
  const request: notificationManager.NotificationRequest = {
    id: NOTICE_ID,
    content: {
      notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
      normal: {
        title: title,
        text: text,
      },
    },
  };
  try {
    await notificationManager.publish(request);
    return true;
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'notice', 'publish failed %{public}s', err.message);
    return false;
  }
}

export async function cancelAllNotices(): Promise<void> {
  try {
    await notificationManager.cancelAll();
  } catch (error) {
    hilog.warn(DOMAIN, 'notice', 'cancel failed');
  }
}
