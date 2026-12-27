export const MOBILE_CHROME_UA: string =
  'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Mobile Safari/537.36';

export function extractHttpUrl(text: string): string {
  const match: RegExpExecArray | null = /https?:\/\/[^\s]+/.exec(text);
  if (match === null) {
    return '';
  }
  let url = match[0];
  const trailing = '.,)]，。；;';
  while (url.length > 0 && trailing.indexOf(url.charAt(url.length - 1)) >= 0) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

export function hostOf(url: string): string {
  const match: RegExpExecArray | null = /^https?:\/\/([^\/:?#]+)/i.exec(url);
  if (match === null) {
    return '';
  }
  return match[1].toLowerCase();
}

export function normalizeStreamUrl(url: string): string {
  const host = hostOf(url);
  if (host === 'haixing4abc.com' || host === 'www.haixing4abc.com' || host === 'm.haixing4abc.com') {
    const match: RegExpExecArray | null = /\/live\/([A-Za-z0-9_]+)/.exec(url);
    if (match !== null) {
      return `https://m.haixing4abc.com/live/${match[1]}`;
    }
  }
  return url;
}

export function streamTitleOf(url: string): string {
  const host = hostOf(url);
  return host.length > 0 ? host : url;
}
