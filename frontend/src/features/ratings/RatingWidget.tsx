import { App, Progress, Rate } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useLocation } from 'react-router';
import { useLocale } from '../../common/i18n/LocaleProvider';
import { http } from '../../api/http';
import { getErrorMessage } from '../../utils/errors';
import { useAuth } from '../auth/useAuth';

interface RatingSummary {
  average: number;
  count: number;
  myScore: number | null;
  star1: number;
  star2: number;
  star3: number;
  star4: number;
  star5: number;
}

const ratingKey = (articleId: number) => ['ratings', articleId] as const;

export function RatingWidget({ articleId }: { articleId: number }) {
  const { locale, t } = useLocale();
  const location = useLocation();
  const { user } = useAuth();
  const { message } = App.useApp();
  const queryClient = useQueryClient();

  const { data } = useQuery({
    queryKey: [...ratingKey(articleId), user?.id ?? 0],
    queryFn: () => http.get<RatingSummary>(`/articles/${articleId}/ratings/summary`).then((r) => r.data),
  });

  const rate = useMutation({
    mutationFn: (score: number) =>
      http.put<RatingSummary>(`/articles/${articleId}/ratings/me`, { score }).then((r) => r.data),
    onSuccess: (summary) => {
      queryClient.setQueryData([...ratingKey(articleId), user?.id ?? 0], summary);
      message.success(t('ratingThanks'));
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  if (!data) return null;

  const rows = [
    { star: 5, count: data.star5 },
    { star: 4, count: data.star4 },
    { star: 3, count: data.star3 },
    { star: 2, count: data.star2 },
    { star: 1, count: data.star1 },
  ];

  return (
    <div className="grid gap-6 rounded-xl border border-slate-200 bg-white p-6 sm:grid-cols-[auto_1fr]">
      <div className="text-center">
        <div className="text-5xl font-bold text-slate-900">{data.count > 0 ? data.average.toLocaleString(locale, { minimumFractionDigits: 1, maximumFractionDigits: 1 }) : '–'}</div>
        <Rate disabled allowHalf value={data.average} className="!text-base" />
        <div className="text-sm text-slate-500">{t('ratingCount', { count: data.count.toLocaleString(locale) })}</div>
      </div>

      <div className="space-y-1">
        {rows.map((r) => (
          <div key={r.star} className="flex items-center gap-2 text-sm">
            <span className="w-10">{r.star.toLocaleString(locale)} ★</span>
            <Progress percent={data.count ? Math.round((r.count / data.count) * 100) : 0} showInfo={false} size="small" className="!m-0 flex-1" />
            <span className="w-8 text-right text-slate-500">{r.count.toLocaleString(locale)}</span>
          </div>
        ))}

        <div className="pt-3">
          {user ? (
            <div className="flex items-center gap-3">
              <span className="text-sm">{t(data.myScore ? 'yourRating' : 'rateStory')}</span>
              <Rate value={data.myScore ?? 0} onChange={(v) => v && rate.mutate(v)} disabled={rate.isPending} />
            </div>
          ) : (
            <span className="text-sm text-slate-600">
              <Link to="/dang-nhap" state={{ from: location }}>{t('signInToRate')}</Link>
            </span>
          )}
        </div>
      </div>
    </div>
  );
}
