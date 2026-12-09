import { useQuery } from '@tanstack/react-query';
import { http } from '../../api/http';
import type { PagedResult } from '../../types/api';
import type { ArticleDetail, ArticleListItem, ArticleUpdateItem, LocationItem } from './types';

export interface ArticleListParams {
  location?: string;
  q?: string;
  page?: number;
  pageSize?: number;
}

export const articlesApi = {
  list: (params: ArticleListParams) =>
    http.get<PagedResult<ArticleListItem>>('/articles', { params }).then((r) => r.data),
  get: (slug: string) => http.get<ArticleDetail>(`/articles/${encodeURIComponent(slug)}`).then((r) => r.data),
  updates: (id: number) => http.get<ArticleUpdateItem[]>(`/articles/${id}/updates`).then((r) => r.data),
  locations: () => http.get<LocationItem[]>('/locations').then((r) => r.data),
};

// ---------- Hooks dùng TanStack Query: tự cache, tự tải lại ----------

export const articleKeys = {
  all: ['articles'] as const,
  list: (p: ArticleListParams) => ['articles', 'list', p] as const,
  detail: (slug: string) => ['articles', 'detail', slug] as const,
  updates: (id: number) => ['articles', 'updates', id] as const,
};

export const useArticles = (params: ArticleListParams) =>
  useQuery({ queryKey: articleKeys.list(params), queryFn: () => articlesApi.list(params) });

export const useArticle = (slug: string) =>
  useQuery({ queryKey: articleKeys.detail(slug), queryFn: () => articlesApi.get(slug), enabled: !!slug });

export const useArticleUpdates = (id: number | undefined) =>
  useQuery({ queryKey: articleKeys.updates(id ?? 0), queryFn: () => articlesApi.updates(id!), enabled: !!id });

export const useLocations = () =>
  useQuery({ queryKey: ['locations'], queryFn: articlesApi.locations, staleTime: 10 * 60_000 });
