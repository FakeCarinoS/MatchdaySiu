import { AppStore, store } from '../model/Store';
import { refreshLive } from './Live';
import { checkDailyFeed } from './DataFeed';
import { refreshFxRate } from './Fx';
import { syncLiveView } from './LiveView';

export async function refreshEverything(): Promise<string> {
  const s: AppStore = store();
  try {
    await Promise.all([
      refreshLive(true),
      checkDailyFeed(false, true),
      refreshFxRate(true),
    ]);
    s.dataVersion += 1;
    syncLiveView(s).catch(() => {
    });
  } catch (error) {
    s.liveNote = s.text('live_unreachable', '数据源不可用，继续使用内嵌数据', 'Source unreachable, using bundled data');
  }
  if (s.liveNote.length > 0) {
    return s.liveNote;
  }
  return s.feedMessage.length > 0 ? s.feedMessage : s.feedStampText();
}
