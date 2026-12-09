import { CommentOutlined, StarFilled } from '@ant-design/icons';
import { Link } from 'react-router';
import { formatDate } from '../../../utils/format';
import type { ArticleListItem } from '../types';

export function ArticleCard({ article }: { article: ArticleListItem }) {
  return (
    <Link
      to={`/bai-viet/${article.slug}`}
      className="group flex flex-col overflow-hidden rounded-xl border border-slate-200 bg-white transition hover:shadow-md"
    >
      <div className="aspect-[16/9] bg-gradient-to-br from-teal-100 to-sky-100">
        {article.coverImageUrl && (
          <img src={article.coverImageUrl} alt={article.title} className="h-full w-full object-cover" loading="lazy" />
        )}
      </div>
      <div className="flex flex-1 flex-col gap-2 p-4">
        <span className="text-xs font-medium uppercase tracking-wide text-teal-700">{article.locationName}</span>
        <h3 className="text-base font-semibold text-slate-900 group-hover:text-teal-700">{article.title}</h3>
        {article.summary && <p className="line-clamp-2 text-sm text-slate-600">{article.summary}</p>}
        <div className="mt-auto flex items-center gap-4 pt-2 text-xs text-slate-500">
          <span>
            <StarFilled className="!text-amber-400" /> {article.ratingCount > 0 ? article.ratingAvg.toFixed(1) : '–'}
          </span>
          <span>
            <CommentOutlined /> {article.commentCount}
          </span>
          <span className="ml-auto">Cập nhật {formatDate(article.lastUpdatedAt)}</span>
        </div>
      </div>
    </Link>
  );
}
