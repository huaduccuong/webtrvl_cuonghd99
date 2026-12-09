import { useInfiniteQuery } from '@tanstack/react-query';
import { http } from '../../api/http';

export interface CommentItem {
  id: number;
  parentId: number | null;
  content: string;
  status: number; // 1 hiện, 3 đã xoá
  likeCount: number;
  replyCount: number;
  createdAt: string;
  editedAt: string | null;
  userId: number;
  displayName: string;
  avatarUrl: string | null;
  likedByMe: boolean;
  replies: CommentItem[];
}

export interface CommentPage {
  items: CommentItem[];
  nextCursor: number | null;
}

export const commentKeys = {
  list: (articleId: number) => ['comments', articleId] as const,
};

export const commentsApi = {
  list: (articleId: number, beforeId?: number) =>
    http
      .get<CommentPage>(`/articles/${articleId}/comments`, { params: { beforeId, pageSize: 10 } })
      .then((r) => r.data),
  create: (articleId: number, content: string, parentId?: number) =>
    http.post<CommentItem>(`/articles/${articleId}/comments`, { content, parentId }).then((r) => r.data),
  remove: (commentId: number) => http.delete(`/comments/${commentId}`),
  toggleLike: (commentId: number) =>
    http.post<{ likeCount: number; likedByMe: boolean }>(`/comments/${commentId}/like`).then((r) => r.data),
};

/** Bình luận tải dần: bấm "Xem thêm" thì tải trang cũ hơn theo con trỏ nextCursor. */
export const useComments = (articleId: number) =>
  useInfiniteQuery({
    queryKey: commentKeys.list(articleId),
    queryFn: ({ pageParam }) => commentsApi.list(articleId, pageParam),
    initialPageParam: undefined as number | undefined,
    getNextPageParam: (last) => last.nextCursor ?? undefined,
  });
