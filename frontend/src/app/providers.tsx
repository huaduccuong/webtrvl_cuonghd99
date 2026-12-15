import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { App as AntApp, ConfigProvider } from 'antd';
import viVN from 'antd/locale/vi_VN';
import enUS from 'antd/locale/en_US';
import jaJP from 'antd/locale/ja_JP';
import koKR from 'antd/locale/ko_KR';
import zhCN from 'antd/locale/zh_CN';
import thTH from 'antd/locale/th_TH';
import dayjs from 'dayjs';
import 'dayjs/locale/vi';
import relativeTime from 'dayjs/plugin/relativeTime';
import { AuthProvider } from '../features/auth/AuthProvider';
import { LocaleProvider, useLocale } from '../common/i18n/LocaleProvider';

dayjs.extend(relativeTime);
dayjs.locale('vi');

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 30_000,
      retry: 1,
      refetchOnWindowFocus: true,
    },
  },
});

export function Providers({ children }: { children: ReactNode }) {
  return (
    <QueryClientProvider client={queryClient}>
      <LocaleProvider><LocalizedProviders>{children}</LocalizedProviders></LocaleProvider>
    </QueryClientProvider>
  );
}

const antLocales = { vi: viVN, en: enUS, ja: jaJP, ko: koKR, 'zh-Hans': zhCN, th: thTH };

function LocalizedProviders({ children }: { children: ReactNode }) {
  const { locale } = useLocale();
  return (
      <ConfigProvider locale={antLocales[locale]} theme={{ token: {
        colorPrimary: '#a83d22', colorInfo: '#a83d22', colorLink: '#a83d22', colorText: '#26231e',
        colorBorder: '#e8dfd6', borderRadius: 8, fontFamily: '"Segoe UI", system-ui, sans-serif',
      } }}>
        <AntApp>
          <AuthProvider>{children}</AuthProvider>
        </AntApp>
      </ConfigProvider>
  );
}
