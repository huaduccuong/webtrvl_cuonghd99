import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { http } from '../../api/http';
import { useLocale } from '../../common/i18n/LocaleProvider';
import type { PagedResult } from '../../types/api';
import { useAuth } from '../auth/useAuth';
import type { ArticleListItem } from './types';

const bookmarkKey = (userId?: number, articleId?: number) => ['bookmark', userId, articleId] as const;

export function useSavedArticles(page: number, pageSize: number, q?: string) {
  const { user } = useAuth();
  const { locale } = useLocale();
  return useQuery({
    queryKey: ['bookmarks', user?.id, page, pageSize, locale, q],
    queryFn: () => http.get<PagedResult<ArticleListItem>>('/bookmarks', { params: { page, pageSize, lang: locale, q } }).then((r) => r.data),
    enabled: !!user,
  });
}

export function useIsBookmarked(articleId?: number) {
  const { user } = useAuth();
  return useQuery({
    queryKey: bookmarkKey(user?.id, articleId),
    queryFn: () => http.get<boolean>(`/bookmarks/${articleId}`).then((r) => r.data),
    enabled: !!user && !!articleId,
  });
}

export function useSetBookmark() {
  const { user } = useAuth();
  const userId = user?.id;
  const client = useQueryClient();
  return useMutation({
    mutationFn: ({ articleId, saved }: { articleId: number; saved: boolean }) =>
      saved ? http.put(`/bookmarks/${articleId}`) : http.delete(`/bookmarks/${articleId}`),
    onSuccess: (_, { articleId, saved }) => {
      client.setQueryData(bookmarkKey(userId, articleId), saved);
      return client.invalidateQueries({ queryKey: ['bookmarks', userId] });
    },
  });
}
