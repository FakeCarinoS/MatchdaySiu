import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore } from '../model/Store';
import { McMatch, McWeatherInfo } from '../model/Types';

const DOMAIN: number = 0xA0024;
const GEO_URL: string = 'https://geocoding-api.open-meteo.com/v1/search';
const FORECAST_URL: string = 'https://api.open-meteo.com/v1/forecast';
const FORECAST_DAYS: number = 16;

interface GeoResult {
  latitude?: number;
  longitude?: number;
  name?: string;
}

interface GeoPayload {
  results?: GeoResult[];
}

interface ForecastHourly {
  time?: string[];
  temperature_2m?: number[];
  precipitation_probability?: number[];
  weather_code?: number[];
  wind_speed_10m?: number[];
}

interface ForecastPayload {
  hourly?: ForecastHourly;
}

interface McGeoPoint {
  lat: number;
  lon: number;
}

interface McForecastHour {
  at: number;
  temp: number;
  rain: number;
  code: number;
  wind: number;
}

interface McForecastCache {
  day: string;
  hours: McForecastHour[];
}

const geoCache: Map<string, McGeoPoint | undefined> = new Map<string, McGeoPoint | undefined>();
const forecastCache: Map<string, McForecastCache> = new Map<string, McForecastCache>();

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

async function geocode(name: string): Promise<McGeoPoint | undefined> {
  const key = name.trim().toLowerCase();
  if (key.length === 0) {
    return undefined;
  }
  if (geoCache.has(key)) {
    return geoCache.get(key);
  }
  const url = `${GEO_URL}?name=${encodeURIComponent(name)}&count=1&language=zh&format=json`;
  const text = await getText(url);
  if (text.length === 0) {
    geoCache.set(key, undefined);
    return undefined;
  }
  try {
    const data = JSON.parse(text) as GeoPayload;
    const results = data.results ?? [];
    if (results.length === 0 || results[0].latitude === undefined || results[0].longitude === undefined) {
      geoCache.set(key, undefined);
      return undefined;
    }
    const point: McGeoPoint = { lat: results[0].latitude ?? 0, lon: results[0].longitude ?? 0 };
    geoCache.set(key, point);
    return point;
  } catch (error) {
    hilog.warn(DOMAIN, 'weather', 'geocode parse failed');
    geoCache.set(key, undefined);
    return undefined;
  }
}

async function loadForecast(point: McGeoPoint): Promise<McForecastCache | undefined> {
  const day = todayKey();
  const key = `${point.lat.toFixed(3)},${point.lon.toFixed(3)}`;
  const cached = forecastCache.get(key);
  if (cached !== undefined && cached.day === day) {
    return cached;
  }
  const url = `${FORECAST_URL}?latitude=${point.lat}&longitude=${point.lon}`
    + '&hourly=temperature_2m,precipitation_probability,weather_code,wind_speed_10m'
    + `&forecast_days=${FORECAST_DAYS}&timezone=GMT`;
  const text = await getText(url);
  if (text.length === 0) {
    return undefined;
  }
  try {
    const data = JSON.parse(text) as ForecastPayload;
    const hourly = data.hourly;
    const times = hourly?.time ?? [];
    const temps = hourly?.temperature_2m ?? [];
    const rains = hourly?.precipitation_probability ?? [];
    const codes = hourly?.weather_code ?? [];
    const winds = hourly?.wind_speed_10m ?? [];
    const hours: McForecastHour[] = [];
    for (let i = 0; i < times.length; i++) {
      const ms = Date.parse(`${times[i]}Z`);
      if (Number.isNaN(ms)) {
        continue;
      }
      hours.push({
        at: ms,
        temp: temps[i] ?? 0,
        rain: rains[i] ?? 0,
        code: codes[i] ?? 0,
        wind: winds[i] ?? 0,
      });
    }
    if (hours.length === 0) {
      return undefined;
    }
    const cache: McForecastCache = { day: day, hours: hours };
    forecastCache.set(key, cache);
    return cache;
  } catch (error) {
    hilog.warn(DOMAIN, 'weather', 'forecast parse failed');
    return undefined;
  }
}

function cleanCity(raw: string): string {
  let value = raw.trim();
  let i = 0;
  while (i < value.length) {
    const ch = value.charAt(i);
    if (ch >= '0' && ch <= '9' || ch === ' ' || ch === '-' || ch === ',') {
      i++;
    } else {
      break;
    }
  }
  if (i > 0 && i < value.length) {
    value = value.substring(i).trim();
  }
  return value;
}

export async function fetchMatchWeather(s: AppStore, match: McMatch | undefined): Promise<McWeatherInfo | undefined> {
  if (match === undefined) {
    return undefined;
  }
  const start = Date.parse(match.start_utc ?? '');
  if (Number.isNaN(start)) {
    return undefined;
  }
  const now = Date.now();
  if ((match.is_past ?? false) || now > start + 3 * 3600 * 1000 || start > now + (FORECAST_DAYS - 1) * 86400000) {
    return undefined;
  }
  const homeId = match.home?.id ?? '';
  const profile = s.club(homeId)?.profile;
  const candidates: string[] = [];
  const city = cleanCity(profile?.city ?? '');
  if (city.length > 0) {
    candidates.push(city);
  }
  const stadium = (profile?.stadium ?? '').trim();
  if (stadium.length > 0 && candidates.indexOf(stadium) < 0) {
    candidates.push(stadium);
  }
  const teamName = (match.home?.name_en ?? match.home?.name ?? '').trim();
  if (teamName.length > 0 && candidates.indexOf(teamName) < 0) {
    candidates.push(teamName);
  }
  let point: McGeoPoint | undefined = undefined;
  for (let c = 0; c < candidates.length && point === undefined; c++) {
    point = await geocode(candidates[c]);
  }
  if (point === undefined) {
    return undefined;
  }
  const forecast = await loadForecast(point);
  if (forecast === undefined) {
    return undefined;
  }
  let best: McForecastHour | undefined = undefined;
  let bestDiff = Number.MAX_SAFE_INTEGER;
  for (let i = 0; i < forecast.hours.length; i++) {
    const h = forecast.hours[i];
    const diff = Math.abs(h.at - start);
    if (diff < bestDiff) {
      bestDiff = diff;
      best = h;
    }
  }
  if (best === undefined || bestDiff > 90 * 60 * 1000) {
    return undefined;
  }
  const info: McWeatherInfo = {
    temp: best.temp,
    rain: best.rain,
    wind: best.wind,
    code: best.code,
    time: `${best.at}`,
  };
  return info;
}

export function weatherCodeLabel(code: number, en: boolean): string {
  if (code === 0) {
    return en ? 'Clear' : '晴';
  }
  if (code <= 3) {
    return en ? 'Cloudy' : '多云';
  }
  if (code === 45 || code === 48) {
    return en ? 'Fog' : '雾';
  }
  if (code >= 51 && code <= 57) {
    return en ? 'Drizzle' : '毛毛雨';
  }
  if (code >= 61 && code <= 67) {
    return en ? 'Rain' : '雨';
  }
  if (code >= 71 && code <= 77) {
    return en ? 'Snow' : '雪';
  }
  if (code >= 80 && code <= 82) {
    return en ? 'Showers' : '阵雨';
  }
  if (code === 85 || code === 86) {
    return en ? 'Snow showers' : '阵雪';
  }
  if (code >= 95) {
    return en ? 'Thunderstorm' : '雷雨';
  }
  return en ? 'Weather' : '天气';
}
