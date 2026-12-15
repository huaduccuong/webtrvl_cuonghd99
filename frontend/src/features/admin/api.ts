import { http } from '../../api/http';
import type { PagedResult } from '../../types/api';
import type { ArticleListItem, Category, ContentBlock, ProductReview } from '../articles/types';

// ---------- Bài viết ----------
export interface ArticleEditItem {
  id: number;
  slug: string;
  title: string;
  summary: string | null;
  content: ContentBlock[];
  coverImageUrl: string | null;
  categoryId: number | null;
  isFeatured: boolean;
  locationId: number | null;
  review: ProductReview | null;
  latitude: number | null;
  longitude: number | null;
  status: number;
  version: number;
  publishedAt: string | null;
  lastUpdatedAt: string;
  rowVer: string; // base64, gửi lại khi lưu để chống sửa đè
}

export interface ArticleSavePayload {
  title: string;
  slug?: string;
  summary?: string;
  content: ContentBlock[];
  coverImageUrl?: string;
  categoryId?: number;
  isFeatured?: boolean;
  locationId?: number | null;
  review?: ProductReview;
  latitude?: number | null;
  longitude?: number | null;
  changeNote?: string;
  isPublicNote: boolean;
  rowVer?: string;
}

export interface ArticleSaveResult {
  id: number;
  slug: string;
  version: number;
  rowVer: string;
}

export const adminArticlesApi = {
  list: (params: { q?: string; status?: number; category?: string; page?: number; pageSize?: number; reviewOnly?: boolean }) =>
    http.get<PagedResult<ArticleListItem>>('/admin/articles', { params }).then((r) => r.data),
  get: (id: number) => http.get<ArticleEditItem>(`/admin/articles/${id}`).then((r) => r.data),
  create: (payload: ArticleSavePayload) => http.post<ArticleSaveResult>('/admin/articles', payload).then((r) => r.data),
  update: (id: number, payload: ArticleSavePayload) =>
    http.put<ArticleSaveResult>(`/admin/articles/${id}`, payload).then((r) => r.data),
  setStatus: (id: number, status: number, rowVer: string) =>
    http.post<{ id: number; status: number; rowVer: string }>(`/admin/articles/${id}/status`, { status, rowVer }).then((r) => r.data),
};

export type CategoryForm = Omit<Category, 'id' | 'slug'> & { slug?: string };

export const adminCategoriesApi = {
  list: () => http.get<Category[]>('/admin/categories').then((r) => r.data),
  save: (values: CategoryForm, id?: number) =>
    (id ? http.put<Category>(`/admin/categories/${id}`, values) : http.post<Category>('/admin/categories', values)).then((r) => r.data),
};

export interface ModerationComment {
  id: number;
  parentId: number | null;
  content: string;
  displayName: string;
  articleTitle: string;
  articleSlug: string;
  articleStatus: number;
  createdAt: string;
  likeCount: number;
}

export interface ModerationPage {
  items: ModerationComment[];
  nextCursor: number | null;
}

export const adminCommentsApi = {
  list: (beforeId?: number) => http.get<ModerationPage>('/admin/comments', { params: { beforeId, pageSize: 15 } }).then((r) => r.data),
};

// ---------- Người dùng ----------
export interface UserListItem {
  id: number;
  email: string;
  displayName: string;
  isActive: boolean;
  createdAt: string;
  lastLoginAt: string | null;
  roleList: string[];
}

export interface RoleItem {
  id: number;
  code: string;
  name: string;
  permissions: string | null;
}

export const adminUsersApi = {
  list: (params: { q?: string; page?: number; pageSize?: number }) =>
    http.get<PagedResult<UserListItem>>('/admin/users', { params }).then((r) => r.data),
  roles: () => http.get<RoleItem[]>('/admin/roles').then((r) => r.data),
  setRoles: (id: number, roles: string[]) => http.put(`/admin/users/${id}/roles`, { roles }),
  setActive: (id: number, isActive: boolean) => http.put(`/admin/users/${id}/active`, { isActive }),
};
