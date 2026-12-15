import type { Locale } from './locales';

export function localDate(value: string | Date, locale: Locale, long = false) {
  return new Intl.DateTimeFormat(locale, long
    ? { dateStyle: 'full', timeZone: 'Asia/Ho_Chi_Minh' }
    : { year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date(value));
}

export function relativeTime(value: string, locale: Locale) {
  const seconds = (Date.parse(value) - Date.now()) / 1000;
  const format = new Intl.RelativeTimeFormat(locale, { numeric: 'auto' });
  if (Math.abs(seconds) < 60) return format.format(0, 'second');
  if (Math.abs(seconds) < 3600) return format.format(Math.round(seconds / 60), 'minute');
  if (Math.abs(seconds) < 86400) return format.format(Math.round(seconds / 3600), 'hour');
  if (Math.abs(seconds) < 604800) return format.format(Math.round(seconds / 86400), 'day');
  return localDate(value, locale);
}
