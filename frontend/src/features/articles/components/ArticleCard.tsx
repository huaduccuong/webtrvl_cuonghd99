import { ExportOutlined } from '@ant-design/icons';
import type { ReactNode } from 'react';
import { Link } from 'react-router';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { categoryLabel } from '../../../common/i18n/messages';
import type { ArticleListItem } from '../types';
import { StoryImage } from './StoryImage';
import { StoryMeta } from './StoryMeta';

export function ArticleCard({ article, actions, voucher = false }: { article: ArticleListItem; actions?: ReactNode; voucher?: boolean }) {
  const { locale, t } = useLocale();
  const url = `/bai-viet/${article.slug}${voucher ? '#uu-dai' : ''}`;
  return (
    <article className="story-card">
      <Link className="story-card-media" to={url} tabIndex={-1} aria-hidden="true">
        <StoryImage src={article.coverImageUrl} />
      </Link>
      <div className="story-card-content">
        <div className="story-kicker">{categoryLabel(locale, article.categorySlug, article.categoryName ?? article.locationName ?? 'Review')}</div>
        <h3 lang={article.contentLanguage}><Link to={url}>{article.title}</Link></h3>
        {article.summary && <p lang={article.contentLanguage}>{article.summary}</p>}
        <div className="story-card-footer">
          {voucher ? <Link className="review-voucher-label" to={url}>Xem ưu đãi</Link> : <StoryMeta date={article.publishedAt ?? article.lastUpdatedAt} />}
          {actions ?? <Link className="circle-action" to={url} aria-label={`${t('readStory')} · ${article.title}`}><ExportOutlined /></Link>}
        </div>
      </div>
    </article>
  );
}
