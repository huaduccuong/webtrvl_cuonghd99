import { EyeOutlined } from '@ant-design/icons';
import { Alert, Breadcrumb, Result, Skeleton, Timeline } from 'antd';
import dayjs from 'dayjs';
import { Link, useParams } from 'react-router';
import { formatDate } from '../../../utils/format';
import { CommentSection } from '../../comments/CommentSection';
import { NearbyPlaces } from '../../places/components/NearbyPlaces';
import { RatingWidget } from '../../ratings/RatingWidget';
import { useArticle, useArticleUpdates } from '../api';
import { ArticleBody } from '../components/ArticleBody';

/** Bài chưa được kiểm tra lại quá 6 tháng thì nhắc người đọc thông tin có thể đã cũ. */
const STALE_MONTHS = 6;

export function ArticleDetailPage() {
  const { slug = '' } = useParams();
  const { data: article, isLoading, isError } = useArticle(slug);
  const { data: updates } = useArticleUpdates(article?.id);

  if (isLoading) return <Skeleton active paragraph={{ rows: 12 }} />;
  if (isError || !article) {
    return <Result status="404" title="Không tìm thấy bài viết" extra={<Link to="/">Về trang chủ</Link>} />;
  }

  const reviewedAt = article.lastReviewedAt ?? article.lastUpdatedAt;
  const isStale = dayjs().diff(dayjs(reviewedAt), 'month') >= STALE_MONTHS;

  return (
    <article className="mx-auto max-w-3xl space-y-8">
      <Breadcrumb
        items={[
          { title: <Link to="/">Trang chủ</Link> },
          { title: <Link to={`/?location=${article.locationSlug}`}>{article.locationName}</Link> },
          { title: article.title },
        ]}
      />

      <header className="space-y-3">
        <h1 className="text-3xl font-bold leading-tight text-slate-900 sm:text-4xl">{article.title}</h1>
        <div className="flex flex-wrap gap-x-4 gap-y-1 text-sm text-slate-500">
          <span>Bởi {article.authorName}</span>
          <span>Cập nhật lần cuối: {formatDate(article.lastUpdatedAt)}</span>
          <span>
            <EyeOutlined /> {article.viewCount.toLocaleString('vi-VN')}
          </span>
        </div>
        {isStale && (
          <Alert type="warning" showIcon title="Bài viết đã lâu chưa được kiểm tra lại, một số thông tin có thể đã thay đổi." />
        )}
      </header>

      {article.coverImageUrl && <img src={article.coverImageUrl} alt={article.title} className="w-full rounded-xl" />}

      {article.summary && <p className="text-lg font-medium text-slate-700">{article.summary}</p>}

      <ArticleBody blocks={article.content} />

      <section className="space-y-3">
        <h2 className="text-xl font-bold">Khách sạn và dịch vụ quanh đây</h2>
        <NearbyPlaces places={article.places} />
      </section>

      {updates && updates.length > 0 && (
        <section className="space-y-3">
          <h2 className="text-xl font-bold">Nhật ký cập nhật</h2>
          <Timeline
            items={updates.map((u) => ({
              content: (
                <>
                  <span className="text-slate-500">{formatDate(u.createdAt)}</span> · {u.changeNote}
                </>
              ),
            }))}
          />
        </section>
      )}

      <section className="space-y-3">
        <h2 className="text-xl font-bold">Đánh giá</h2>
        <RatingWidget articleId={article.id} />
      </section>

      <CommentSection articleId={article.id} commentCount={article.commentCount} />
    </article>
  );
}
