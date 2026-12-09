import { useState } from 'react';
import { DeleteOutlined, LikeFilled, LikeOutlined, MessageOutlined } from '@ant-design/icons';
import { App, Avatar, Button, Empty, Input, Popconfirm } from 'antd';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { Link } from 'react-router';
import { getErrorMessage } from '../../utils/errors';
import { fromNow } from '../../utils/format';
import { P } from '../auth/permissions';
import { useAuth } from '../auth/useAuth';
import { commentKeys, commentsApi, useComments, type CommentItem } from './api';

export function CommentSection({ articleId, commentCount }: { articleId: number; commentCount: number }) {
  const { user } = useAuth();
  const { data, fetchNextPage, hasNextPage, isFetchingNextPage, isLoading } = useComments(articleId);
  const comments = data?.pages.flatMap((p) => p.items) ?? [];

  return (
    <section className="space-y-5">
      <h2 className="text-xl font-bold">Bình luận ({commentCount})</h2>

      {user ? (
        <CommentForm articleId={articleId} />
      ) : (
        <p className="rounded-lg bg-slate-100 p-4 text-sm text-slate-600">
          <Link to="/dang-nhap">Đăng nhập</Link> để tham gia bình luận.
        </p>
      )}

      {!isLoading && comments.length === 0 && <Empty description="Chưa có bình luận nào. Hãy là người đầu tiên!" />}

      <div className="space-y-5">
        {comments.map((c) => (
          <CommentThread key={c.id} articleId={articleId} comment={c} />
        ))}
      </div>

      {hasNextPage && (
        <Button onClick={() => fetchNextPage()} loading={isFetchingNextPage} block>
          Xem thêm bình luận
        </Button>
      )}
    </section>
  );
}

function CommentForm({ articleId, parentId, onDone }: { articleId: number; parentId?: number; onDone?: () => void }) {
  const [content, setContent] = useState('');
  const { message } = App.useApp();
  const queryClient = useQueryClient();

  const create = useMutation({
    mutationFn: () => commentsApi.create(articleId, content.trim(), parentId),
    onSuccess: () => {
      setContent('');
      queryClient.invalidateQueries({ queryKey: commentKeys.list(articleId) });
      queryClient.invalidateQueries({ queryKey: ['articles', 'detail'] });
      onDone?.();
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  return (
    <div className="space-y-2">
      <Input.TextArea
        value={content}
        onChange={(e) => setContent(e.target.value)}
        placeholder={parentId ? 'Viết câu trả lời...' : 'Chia sẻ trải nghiệm của bạn...'}
        autoSize={{ minRows: parentId ? 2 : 3, maxRows: 8 }}
        maxLength={4000}
      />
      <div className="flex justify-end gap-2">
        {onDone && <Button onClick={onDone}>Huỷ</Button>}
        <Button type="primary" disabled={!content.trim()} loading={create.isPending} onClick={() => create.mutate()}>
          {parentId ? 'Trả lời' : 'Gửi bình luận'}
        </Button>
      </div>
    </div>
  );
}

function CommentThread({ articleId, comment }: { articleId: number; comment: CommentItem }) {
  const [replying, setReplying] = useState(false);

  return (
    <div className="space-y-3">
      <CommentView articleId={articleId} comment={comment} onReply={() => setReplying(true)} />

      {(comment.replies.length > 0 || replying) && (
        <div className="ml-12 space-y-3 border-l-2 border-slate-100 pl-4">
          {comment.replies.map((r) => (
            <CommentView key={r.id} articleId={articleId} comment={r} onReply={() => setReplying(true)} />
          ))}
          {replying && <CommentForm articleId={articleId} parentId={comment.id} onDone={() => setReplying(false)} />}
        </div>
      )}
    </div>
  );
}

function CommentView({ articleId, comment, onReply }: { articleId: number; comment: CommentItem; onReply: () => void }) {
  const { user, hasPermission } = useAuth();
  const { message } = App.useApp();
  const queryClient = useQueryClient();
  const [like, setLike] = useState({ count: comment.likeCount, liked: comment.likedByMe });

  const deleted = comment.status === 3;
  const canDelete = !!user && !deleted && (user.id === comment.userId || hasPermission(P.CommentModerate));

  const toggleLike = useMutation({
    mutationFn: () => commentsApi.toggleLike(comment.id),
    onSuccess: (r) => setLike({ count: r.likeCount, liked: r.likedByMe }),
    onError: (err) => message.error(getErrorMessage(err)),
  });

  const remove = useMutation({
    mutationFn: () => commentsApi.remove(comment.id),
    onSuccess: () => {
      message.success('Đã xoá bình luận');
      queryClient.invalidateQueries({ queryKey: commentKeys.list(articleId) });
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  return (
    <div className="flex gap-3">
      <Avatar className="shrink-0 bg-teal-600">{comment.displayName.charAt(0).toUpperCase()}</Avatar>
      <div className="min-w-0 flex-1">
        <div className="rounded-lg bg-white px-4 py-3 shadow-sm">
          <div className="flex items-baseline gap-2">
            <span className="font-semibold">{comment.displayName}</span>
            <span className="text-xs text-slate-400">{fromNow(comment.createdAt)}</span>
          </div>
          <p className={`mt-1 whitespace-pre-line text-sm ${deleted ? 'italic text-slate-400' : 'text-slate-700'}`}>
            {deleted ? 'Bình luận đã bị xoá' : comment.content}
          </p>
        </div>

        {!deleted && (
          <div className="mt-1 flex items-center gap-1 text-xs">
            <Button
              size="small"
              type="text"
              icon={like.liked ? <LikeFilled className="text-teal-600" /> : <LikeOutlined />}
              disabled={!user}
              loading={toggleLike.isPending}
              onClick={() => toggleLike.mutate()}
            >
              {like.count > 0 ? like.count : 'Thích'}
            </Button>
            {user && (
              <Button size="small" type="text" icon={<MessageOutlined />} onClick={onReply}>
                Trả lời
              </Button>
            )}
            {canDelete && (
              <Popconfirm title="Xoá bình luận này?" okText="Xoá" cancelText="Huỷ" onConfirm={() => remove.mutate()}>
                <Button size="small" type="text" danger icon={<DeleteOutlined />}>
                  Xoá
                </Button>
              </Popconfirm>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
