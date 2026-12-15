import { ArrowRightOutlined, ClockCircleOutlined, FireOutlined } from '@ant-design/icons';
import { Link } from 'react-router';
import { QueryState } from '../../../components/ui/QueryState';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { localDate, relativeTime } from '../../../common/i18n/format';
import { categoryLabel } from '../../../common/i18n/messages';
import type { ArticleListItem } from '../types';
import { StoryImage } from './StoryImage';

export function StoryRail({ items, popular, onToggle, loading, error, retry }: {
  items: ArticleListItem[];
  popular: boolean;
  onToggle: (popular: boolean) => void;
  loading: boolean;
  error: boolean;
  retry: () => void;
}) {
  const { locale, t } = useLocale();
  return (
    <aside className="story-rail" aria-label={t('news')}>
      <div className="rail-tabs" aria-label={t('sortNews')}>
        <button type="button" aria-pressed={!popular} onClick={() => onToggle(false)}><ClockCircleOutlined /> {t('latest')}</button>
        <button type="button" aria-pressed={popular} onClick={() => onToggle(true)}><FireOutlined /> {t('popular')}</button>
      </div>
      {loading || error || !items.length ? (
        <QueryState loading={loading} error={error} retry={retry} empty={t('noRail')} />
      ) : (
        <ol className="rail-list">
          {items.map((article) => (
            <li key={article.id}>
              <Link to={`/bai-viet/${article.slug}`}>
                <StoryImage src={article.coverImageUrl} />
                <div>
                  <span className="story-kicker">{categoryLabel(locale, article.categorySlug, article.categoryName ?? article.locationName ?? 'Review')}</span>
                  <h3 lang={article.contentLanguage}>{article.title}</h3>
                  {article.publishedAt && <time dateTime={article.publishedAt} title={localDate(article.publishedAt, locale)}>{relativeTime(article.publishedAt, locale)}</time>}
                </div>
              </Link>
            </li>
          ))}
        </ol>
      )}
      <Link className="rail-all" to={popular ? '/tin-tuc?sap-xep=doc-nhieu' : '/tin-tuc'}>{t('viewAll')} <ArrowRightOutlined /></Link>
    </aside>
  );
}
