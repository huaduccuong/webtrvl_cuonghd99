import { useQuery } from '@tanstack/react-query';
import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import { http } from '../../api/http';
import { browserLocale, matchLocale, originalLocale, type Locale } from './locales';
import { translate, type MessageKey } from './messages';

const preferenceKey = 'dau-chan.locale';
const dismissedKey = 'dau-chan.locale-suggestion-dismissed';

interface LocaleContextValue {
  locale: Locale;
  suggested?: Locale;
  setLocale: (locale: Locale) => void;
  dismissSuggestion: () => void;
  t: (key: MessageKey, replacements?: Record<string, string | number>) => string;
}

const LocaleContext = createContext<LocaleContextValue | null>(null);

function storedLocale() {
  try { return matchLocale(window.localStorage.getItem(preferenceKey)); } catch { return undefined; }
}

function wasDismissed() {
  try { return window.sessionStorage.getItem(dismissedKey) === 'yes'; } catch { return false; }
}

export function LocaleProvider({ children }: { children: ReactNode }) {
  const [selected, setSelected] = useState(storedLocale);
  const [dismissed, setDismissed] = useState(wasDismissed);
  const locale = selected ?? originalLocale;
  const detection = useQuery({
    queryKey: ['locale-suggestion'],
    queryFn: () => http.get<{ country: string | null; language: string | null }>('/localization/suggestion', { timeout: 2500 }).then((r) => r.data),
    enabled: !selected && !dismissed,
    staleTime: 30 * 60_000,
    retry: false,
    refetchOnWindowFocus: false,
  });

  useEffect(() => { document.documentElement.lang = locale; }, [locale]);
  useEffect(() => {
    const sync = (event: StorageEvent) => {
      if (event.key === preferenceKey) setSelected(matchLocale(event.newValue));
    };
    window.addEventListener('storage', sync);
    return () => window.removeEventListener('storage', sync);
  }, []);

  const detected = !selected && !dismissed && !detection.isPending
    ? browserLocale(detection.data?.country) ?? matchLocale(detection.data?.language)
    : undefined;

  return <LocaleContext.Provider value={{
    locale,
    suggested: detected === locale ? undefined : detected,
    t: (key, replacements) => translate(locale, key, replacements),
    setLocale: (value) => {
      setSelected(value);
      try { window.localStorage.setItem(preferenceKey, value); } catch { /* vẫn dùng trong phiên hiện tại */ }
    },
    dismissSuggestion: () => {
      setDismissed(true);
      try { window.sessionStorage.setItem(dismissedKey, 'yes'); } catch { /* vẫn ẩn trong phiên hiện tại */ }
    },
  }}>{children}</LocaleContext.Provider>;
}

export function useLocale() {
  const context = useContext(LocaleContext);
  if (!context) throw new Error('LocaleProvider is required.');
  return context;
}
