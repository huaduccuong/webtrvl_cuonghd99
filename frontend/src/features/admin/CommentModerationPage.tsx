import { DeleteOutlined } from '@ant-design/icons';
import { App, Avatar, Button, Popconfirm, Tag } from 'antd';
import { useInfiniteQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { Link } from 'react-router';
import { PageIntro } from '../../components/ui/PageIntro';
import { QueryState } from '../../components/ui/QueryState';
import { getErrorMessage } from '../../utils/errors';
import { formatDateTime } from '../../utils/format';
import { commentsApi } from '../comments/api';
import { adminCommentsApi } from './api';

const key = ['admin', 'comments'];

export function CommentModerationPage() {
  const client = useQueryClient();
  const { message } = App.useApp();
  const comments = useInfiniteQuery({
    queryKey: key,
    initialPageParam: undefined as number | undefined,
    queryFn: ({ pageParam }) => adminCommentsApi.list(pageParam),
    getNextPageParam: (page) => page.nextCursor ?? undefined,
  });
  const remove = useMutation({
    mutationFn: commentsApi.remove,
    onSuccess: async () => {
      message.success('Đã gỡ bình luận');
      await Promise.all([
        client.invalidateQueries({ queryKey: key }),
        client.invalidateQueries({ queryKey: ['comments'] }),
        client.invalidateQueries({ queryKey: ['articles'] }),
      ]);
    },
    onError: (error) => message.error(getErrorMessage(error)),
  });
  const items = comments.data?.pages.flatMap((page) => page.items) ?? [];

  return (
    <>
      <PageIntro title="Kiểm duyệt bình luận" description="Xem và gỡ các bình luận đang hiển thị." />
      <section className="admin-panel moderation-panel" aria-label="Bình luận đang hiển thị">
        {items.length === 0 ? (
          <QueryState loading={comments.isPending} error={comments.isError} retry={() => void comments.refetch()} empty="Hiện chưa có bình luận." />
        ) : (
          <ul className="moderation-list">
            {items.map((comment) => (
              <li key={comment.id}>
                <Avatar style={{ background: 'var(--accent-soft)', color: 'var(--accent)' }}>{comment.displayName.charAt(0).toUpperCase()}</Avatar>
                <div className="moderation-content">
                  <div><strong>{comment.displayName}</strong> <time dateTime={comment.createdAt}>{formatDateTime(comment.createdAt)}</time></div>
                  <p>{comment.content}</p>
                  <small>{comment.articleStatus === 1 ? <Link to={`/bai-viet/${comment.articleSlug}`}>{comment.articleTitle}</Link> : comment.articleTitle}</small>
                  {comment.parentId != null && <Tag>Phản hồi</Tag>}
                </div>
                <Popconfirm title="Gỡ bình luận này?" okText="Gỡ" cancelText="Hủy" onConfirm={() => remove.mutateAsync(comment.id).catch(() => undefined)}>
                  <Button type="text" danger icon={<DeleteOutlined />} disabled={remove.isPending}>Gỡ</Button>
                </Popconfirm>
              </li>
            ))}
          </ul>
        )}
        {comments.hasNextPage && <Button className="moderation-more" loading={comments.isFetchingNextPage}
          onClick={() => void comments.fetchNextPage()}>{comments.isFetchNextPageError ? 'Thử tải lại' : 'Xem bình luận cũ hơn'}</Button>}
      </section>
    </>
  );
}
