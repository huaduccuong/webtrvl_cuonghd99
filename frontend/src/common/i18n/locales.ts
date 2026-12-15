export const locales = {
  vi: { name: 'Tiếng Việt', short: 'VI' },
  en: { name: 'English', short: 'EN' },
  ja: { name: '日本語', short: 'JA' },
  ko: { name: '한국어', short: 'KO' },
  'zh-Hans': { name: '简体中文', short: '中文' },
  th: { name: 'ไทย', short: 'TH' },
};

export type Locale = keyof typeof locales;
export const originalLocale = 'vi';
export const allLocales = Object.keys(locales) as Locale[];

export function matchLocale(value?: string | null): Locale | undefined {
  const base = value?.trim().toLowerCase().split('-')[0];
  if (base === 'zh') return 'zh-Hans';
  return base && Object.hasOwn(locales, base) ? base as Locale : undefined;
}

const countries: Partial<Record<string, Locale>> = {
  VN: 'vi', JP: 'ja', KR: 'ko', CN: 'zh-Hans', TH: 'th',
  US: 'en', GB: 'en', AU: 'en', NZ: 'en', IE: 'en', SG: 'en',
};

const timeZones: Partial<Record<string, Locale>> = {
  'Asia/Ho_Chi_Minh': 'vi', 'Asia/Saigon': 'vi', 'Asia/Tokyo': 'ja', 'Asia/Seoul': 'ko',
  'Asia/Shanghai': 'zh-Hans', 'Asia/Chongqing': 'zh-Hans', 'Asia/Bangkok': 'th',
};

export function browserLocale(country?: string | null, browserLocales = navigator.languages, timeZone = Intl.DateTimeFormat().resolvedOptions().timeZone) {
  const regionalLocale = browserLocales.map((tag) => {
    try {
      const region = new Intl.Locale(tag).region;
      return region ? countries[region] : undefined;
    } catch {
      return undefined;
    }
  }).find(Boolean);

  return (country && countries[country]) || timeZones[timeZone] || regionalLocale
    || browserLocales.map(matchLocale).find(Boolean);
}

export function articleLanguageSearch(search: string, locale: Locale) {
  const params = new URLSearchParams(search);
  // Ghi cả vi để liên kết bản gốc luôn mở đúng, kể cả với người đã lưu ngôn ngữ khác.
  params.set('lang', locale);
  return `?${params.toString()}`;
}
