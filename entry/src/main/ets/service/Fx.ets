import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore, store } from '../model/Store';

const DOMAIN: number = 0xA0023;
const FX_URLS: string[] = [
  'https://api.frankfurter.dev/v1/latest?base=EUR&symbols=CNY',
  'https://api.frankfurter.app/latest?from=EUR&to=CNY',
];

interface FxPayload {
  date?: string;
  rates?: Record<string, number>;
}

let fetchedDay: string = '';
let fetching: boolean = false;

function todayKey(): string {
  const now = new Date();
  return `${now.getFullYear()}-${`${now.getMonth() + 1}`.padStart(2, '0')}-${`${now.getDate()}`.padStart(2, '0')}`;
}

async function getText(url: string): Promise<string> {
  const request = http.createHttp();
  try {
    const response = await request.request(url, {
      method: http.RequestMethod.GET,
      header: { 'User-Agent': 'MatchdaySiu/0.1 HarmonyOS', 'Accept': 'application/json' },
      connectTimeout: 8000,
      readTimeout: 15000,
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

export async function refreshFxRate(force: boolean = false): Promise<boolean> {
  const s: AppStore = store();
  const today = todayKey();
  if (!force && fetchedDay === today) {
    return true;
  }
  if (fetching) {
    return false;
  }
  fetching = true;
  try {
    for (let i = 0; i < FX_URLS.length; i++) {
      const text = await getText(FX_URLS[i]);
      if (text.length === 0) {
        continue;
      }
      try {
        const data = JSON.parse(text) as FxPayload;
        const rate = data.rates?.CNY;
        if (rate !== undefined && rate > 1 && rate < 20) {
          s.setFxRate(rate, data.date ?? '');
          fetchedDay = today;
          hilog.info(DOMAIN, 'fx', 'rate updated: %{public}s', `${rate}`);
          return true;
        }
      } catch (error) {
        hilog.warn(DOMAIN, 'fx', 'fx parse failed');
      }
    }
  } finally {
    fetching = false;
  }
  return false;
}
