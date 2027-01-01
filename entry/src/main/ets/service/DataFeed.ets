import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore, store } from '../model/Store';
import { McFeedManifest, McFeedSnapshot } from '../model/Types';

const DOMAIN: number = 0xA0021;
const UA: string = 'Mozilla/5.0 (Linux; HarmonyOS) AppleWebKit/537.36 MatchdaySiu';

const FEED_BASES: string[] = [
  'https://raw.githubusercontent.com/FakeCarinoS/MatchdaySiu/main/feed',
  'https://cdn.jsdelivr.net/gh/FakeCarinoS/MatchdaySiu@main/feed',
];

let feedChecking: boolean = false;

function todayKey(): string {
  const now = new Date();
  return `${now.getFullYear()}-${`${now.getMonth() + 1}`.padStart(2, '0')}-${`${now.getDate()}`.padStart(2, '0')}`;
}

async function getText(url: string): Promise<string> {
  const request = http.createHttp();
  try {
    const response = await request.request(url, {
      method: http.RequestMethod.GET,
      header: { 'User-Agent': UA, 'Accept': 'application/json' },
      connectTimeout: 8000,
      readTimeout: 25000,
    });
    if (response.responseCode !== 200) {
      return '';
    }
    return typeof response.result === 'string' ? response.result : '';
  } catch (error) {
    return '';
  } finally {
    request.destroy();
  }
}

async function fetchManifest(): Promise<McFeedManifest | undefined> {
  for (let i = 0; i < FEED_BASES.length; i++) {
    const base = FEED_BASES[i];
    const text = await getText(`${base}/manifest.json?ts=${Date.now()}`);
    if (text.length === 0) {
      continue;
    }
    try {
      const manifest = JSON.parse(text) as McFeedManifest;
      if (manifest !== undefined && (manifest.generated_at_utc ?? '').length > 0) {
        return manifest;
      }
    } catch (error) {
      hilog.warn(DOMAIN, 'feed', 'manifest parse failed');
    }
  }
  return undefined;
}

async function fetchSnapshot(manifest: McFeedManifest): Promise<McFeedSnapshot | undefined> {
  const name = (manifest.snapshot ?? '').length > 0 ? (manifest.snapshot ?? '') : 'snapshot.json';
  for (let i = 0; i < FEED_BASES.length; i++) {
    const base = FEED_BASES[i];
    const url = name.startsWith('http') ? name : `${base}/${name}`;
    const text = await getText(url);
    if (text.length === 0) {
      continue;
    }
    try {
      const snap = JSON.parse(text) as McFeedSnapshot;
      const remoteUtc = snap.generated_at_utc ?? '';
      if (remoteUtc.length > 0 && (manifest.generated_at_utc ?? '') !== remoteUtc) {
        hilog.warn(DOMAIN, 'feed', 'snapshot stamp mismatch');
        continue;
      }
      if (snap.matches === undefined && snap.standings === undefined) {
        continue;
      }
      return snap;
    } catch (error) {
      hilog.warn(DOMAIN, 'feed', 'snapshot parse failed');
    }
  }
  return undefined;
}

function localStampMs(s: AppStore): number {
  if (s.feedAtMs > 0) {
    return s.feedAtMs;
  }
  const embedded = Date.parse(s.snapshot.generated_at_utc ?? '');
  return Number.isNaN(embedded) ? 0 : embedded;
}

export async function checkDailyFeed(auto: boolean, force: boolean = false): Promise<string> {
  const s: AppStore = store();
  const today = todayKey();
  if (feedChecking) {
    return s.feedState;
  }
  if (auto && !force && s.feedDay === today) {
    return s.feedState;
  }
  feedChecking = true;
  s.feedDay = today;
  s.feedFlash = false;
  s.feedState = 'checking';
  s.feedMessage = s.text('feed_checking_body', '正在检查今日数据更新…', 'Checking for today\'s data…');
  let result = 'failed';
  let message = '';
  try {
    const manifest = await fetchManifest();
    if (manifest === undefined) {
      result = 'failed';
      message = s.text('feed_failed_offline', '无法连接更新源，继续使用当前快照', 'Update source unreachable, keeping the current snapshot');
    } else {
      const remoteMsRaw = Date.parse(manifest.generated_at_utc ?? '');
      const remoteMs = Number.isNaN(remoteMsRaw) ? 0 : remoteMsRaw;
      const localMs = localStampMs(s);
      if (remoteMs > 0 && remoteMs <= localMs) {
        result = 'latest';
        const stamp = (manifest.generated_at_cst ?? '').length > 0 ? (manifest.generated_at_cst ?? '') : (manifest.generated_at_utc ?? '');
        message = `${s.text('feed_latest_body', '今日数据已是最新', 'Today\'s data is up to date')} · ${stamp}`;
      } else {
        const snap = await fetchSnapshot(manifest);
        if (snap === undefined) {
          result = 'failed';
          message = s.text('feed_failed_download', '更新数据下载失败，继续使用当前快照', 'Failed to download the update, keeping the current snapshot');
        } else {
          s.applyFeedSnapshot(snap, true);
          s.feedVersion = (manifest.version ?? '').length > 0 ? (manifest.version ?? '') : (manifest.generated_at_utc ?? '');
          const stamp = (manifest.generated_at_cst ?? '').length > 0 ? (manifest.generated_at_cst ?? '') : (manifest.generated_at_utc ?? '');
          s.feedAt = stamp;
          s.feedAtMs = remoteMs > 0 ? remoteMs : Date.now();
          s.saveSettingsNow();
          result = 'updated';
          message = `${s.text('feed_updated_body', '今日数据已更新', 'Today\'s data updated')} · ${stamp}`;
        }
      }
    }
  } catch (error) {
    result = 'failed';
    message = s.text('feed_failed_generic', '数据更新检查失败，继续使用当前快照', 'Data update check failed, keeping the current snapshot');
  }
  s.feedState = result;
  s.feedMessage = message;
  if (auto && result === 'updated') {
    s.feedFlash = true;
  } else {
    s.feedFlash = false;
  }
  s.saveSettings();
  feedChecking = false;
  hilog.info(DOMAIN, 'feed', 'daily feed check: %{public}s', result);
  return result;
}

export function dismissFeedFlash(): void {
  const s: AppStore = store();
  s.feedFlash = false;
}
