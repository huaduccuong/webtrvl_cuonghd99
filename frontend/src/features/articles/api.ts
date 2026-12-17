import { useQuery } from '@tanstack/react-query';
import { http } from '../../api/http';
import { useLocale } from '../../common/i18n/LocaleProvider';
import type { Locale } from '../../common/i18n/locales';
import type { PagedResult } from '../../types/api';
import type { ArticleDetail, ArticleListItem, ArticleUpdateItem, Category, LocationItem } from './types';

export interface ArticleListParams {
  reviewOnly?: boolean;
  vouchersOnly?: boolean;
  location?: string;
  category?: string;
  featured?: boolean;
  homeFeatured?: boolean;
  sort?: 'popular';
  q?: string;
  page?: number;
  pageSize?: number;
  lang?: Locale;
}

export const articlesApi = {
  list: (params: ArticleListParams) =>
    http.get<PagedResult<ArticleListItem>>('/articles', { params }).then((r) => r.data),
  get: (slug: string, lang: Locale) =>
    http.get<ArticleDetail>(`/articles/${encodeURIComponent(slug)}`, { params: { lang } }).then((r) => r.data),
  updates: (id: number) => http.get<ArticleUpdateItem[]>(`/articles/${id}/updates`).then((r) => r.data),
  locations: () => http.get<LocationItem[]>('/locations').then((r) => r.data),
  categories: () => http.get<Category[]>('/categories').then((r) => r.data),
  category: (slug: string) => http.get<Category>(`/categories/${encodeURIComponent(slug)}`).then((r) => r.data),
};

// ---------- Hooks dùng TanStack Query: tự cache, tự tải lại ----------

export const articleKeys = {
  all: ['articles'] as const,
  list: (p: ArticleListParams) => ['articles', 'list', p] as const,
  detail: (slug: string, lang: Locale) => ['articles', 'detail', slug, lang] as const,
  updates: (id: number) => ['articles', 'updates', id] as const,
};

export function useArticles(params: ArticleListParams, enabled = true) {
  const { locale } = useLocale();
  const localized = { ...params, lang: params.lang ?? locale };
  return useQuery({ queryKey: articleKeys.list(localized), queryFn: () => articlesApi.list(localized), enabled,
    refetchInterval: params.vouchersOnly ? 30_000 : false });
}

export const useArticle = (slug: string, lang: Locale) =>
  useQuery({ queryKey: articleKeys.detail(slug, lang), queryFn: () => articlesApi.get(slug, lang), enabled: !!slug });

export const useArticleUpdates = (id: number | undefined) =>
  useQuery({ queryKey: articleKeys.updates(id ?? 0), queryFn: () => articlesApi.updates(id!), enabled: !!id });

export const useLocations = (enabled = true) =>
  useQuery({ queryKey: ['locations'], queryFn: articlesApi.locations, staleTime: 10 * 60_000, enabled });

export const useCategories = () =>
  useQuery({ queryKey: ['categories'], queryFn: articlesApi.categories });

export const useCategory = (slug: string) =>
  useQuery({ queryKey: ['categories', slug], queryFn: () => articlesApi.category(slug), enabled: !!slug });
