import { ArrowRightOutlined, BookFilled, BookOutlined, EyeOutlined, GlobalOutlined, LinkOutlined } from '@ant-design/icons';
import { Alert, App, Breadcrumb, Timeline } from 'antd';
import { isAxiosError } from 'axios';
import dayjs from 'dayjs';
import { useEffect } from 'react';
import { Link, useLocation, useParams } from 'react-router';
import { QueryState } from '../../../components/ui/QueryState';
import { NotFoundPage } from '../../../pages/ErrorPages';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { articleLanguageSearch, locales, matchLocale, originalLocale } from '../../../common/i18n/locales';
import { categoryLabel } from '../../../common/i18n/messages';
import { localDate } from '../../../common/i18n/format';
import { getErrorMessage } from '../../../utils/errors';
import { useAuth } from '../../auth/useAuth';
import { CommentSection } from '../../comments/CommentSection';
import { NearbyPlaces } from '../../places/components/NearbyPlaces';
import { RatingWidget } from '../../ratings/RatingWidget';
import { useArticle, useArticles, useArticleUpdates } from '../api';
import { useIsBookmarked, useSetBookmark } from '../bookmarks';
import { ArticleBody } from '../components/ArticleBody';
import { ArticleCard } from '../components/ArticleCard';
import { ReviewOffers, ReviewSources } from '../components/ReviewDetails';
import { StoryImage } from '../components/StoryImage';
import { StoryMeta } from '../components/StoryMeta';
import { isReviewSection, reviewSectionLabels } from '../types';

export function ArticleDetailPage() {
  const { slug = '' } = useParams();
  const { locale, t } = useLocale();
  const location = useLocation();
  const requestedLocale = matchLocale(new URLSearchParams(location.search).get('lang')) ?? locale;
  const articleQuery = useArticle(slug, requestedLocale);
  const article = articleQuery.data;
  const { data: updates } = useArticleUpdates(article?.id);
  const { user, loading: authLoading } = useAuth();
  const bookmark = useIsBookmarked(article?.id);
  const setBookmark = useSetBookmark();
  const { message } = App.useApp();
  const related = useArticles({
    category: article?.categorySlug ?? undefined,
    location: article?.categorySlug ? undefined : article?.locationSlug ?? undefined,
    reviewOnly: !!article?.review,
    pageSize: 4,
  }, !!article);

  useEffect(() => {
    if (article?.review && location.hash === '#uu-dai')
      document.getElementById('uu-dai')?.scrollIntoView();
  }, [article, location.hash]);

  if (!article) {
    if (isAxiosError(articleQuery.error) && articleQuery.error.response?.status === 404) return <NotFoundPage />;
    return <QueryState loading={articleQuery.isPending} error={articleQuery.isError} retry={() => void articleQuery.refetch()} />;
  }

  const relatedItems = (related.data?.items ?? []).filter((item) => item.id !== article.id).slice(0, 3);
  const outline = article.content.flatMap((block, index) => {
    const label = block.type === 'heading' ? block.text
      : isReviewSection(block.type) ? reviewSectionLabels[block.type] : null;
    return label ? [{ label, id: `muc-${index + 1}` }] : [];
  });
  const categoryLink = article.categorySlug ? `/chuyen-muc/${article.categorySlug}`
    : article.review ? '/review' : `/tin-tuc?location=${article.locationSlug ?? ''}`;
  const contentLanguage = article.contentLanguage ?? originalLocale;
  const available = article.availableLanguages ?? [originalLocale];
  const date = article.publishedAt ?? article.lastUpdatedAt;
  const isStale = dayjs().diff(dayjs(article.lastReviewedAt ?? article.lastUpdatedAt), 'month') >= 6;

  const share = async () => {
    try {
      const url = new URL(location.pathname, window.location.origin);
      url.search = articleLanguageSearch(location.search, requestedLocale);
      url.hash = location.hash;
      await navigator.clipboard.writeText(url.toString());
      message.success(t('linkCopied'));
    } catch {
      message.error(t('copyError'));
    }
  };

  return (
    <article className="reading-page">
      <title>{`${article.title} | Dấu Chân`}</title>
      <header className="reading-header">
        <Breadcrumb items={[
          { title: <Link to="/">{t('home')}</Link> },
          { title: <Link to={categoryLink}>{categoryLabel(locale, article.categorySlug, article.categoryName ?? article.locationName ?? 'Review')}</Link> },
        ]} />
        {article.review && <p className="review-product-name">{article.review.productName}</p>}
        <h1 lang={contentLanguage}>{article.title}</h1>
        {article.summary && <p className="reading-summary" lang={contentLanguage}>{article.summary}</p>}
        {available.length > 1 && <nav className="article-locales" aria-label={t('articleLanguage')}>
          <GlobalOutlined aria-hidden="true" />
          {available.map((language) => <Link key={language}
            to={{ pathname: location.pathname, search: articleLanguageSearch(location.search, language), hash: location.hash }}
            preventScrollReset aria-current={language === contentLanguage ? 'true' : undefined}>
            <span lang={language}>{locales[language].name}</span>{language === originalLocale && <small>{t('original')}</small>}
          </Link>)}
        </nav>}
        {requestedLocale !== contentLanguage && <p className="translation-note" role="status">
          {t('noTranslation', { language: locales[requestedLocale].name })}
        </p>}
        {article.isTranslationOutdated && <p className="translation-note" role="status">{t('olderTranslation')}</p>}
        <div className="reading-toolbar">
          <div className="reading-byline">
            <span className="byline-avatar" aria-hidden="true">{article.authorName.charAt(0).toUpperCase()}</span>
            <div><strong>{article.authorName}</strong><StoryMeta date={date} /></div>
          </div>
          <div className="reading-actions">
            <span className="reading-views" title={t('views')}><EyeOutlined /> {article.viewCount.toLocaleString(locale)}</span>
            {!authLoading && (user ? (
              <button type="button" className="outline-action" aria-pressed={!!bookmark.data} disabled={bookmark.isPending || setBookmark.isPending}
                onClick={() => {
                  if (bookmark.isError) { void bookmark.refetch(); return; }
                  const saved = !bookmark.data;
                  setBookmark.mutate({ articleId: article.id, saved }, {
                    onSuccess: () => message.success(t(saved ? 'bookmarkSaved' : 'removedBookmark')),
                    onError: (error) => message.error(getErrorMessage(error)),
                  });
                }}>{bookmark.data ? <BookFilled /> : <BookOutlined />} {t(bookmark.isError ? 'bookmarkRetry' : bookmark.data ? 'savedStory' : 'saveStory')}</button>
            ) : (
              <Link className="outline-action" to="/dang-nhap" state={{ from: location }}><BookOutlined /> {t('saveStory')}</Link>
            ))}
            <button className="outline-action" type="button" onClick={share}><LinkOutlined /> {t('copyLink')}</button>
          </div>
        </div>
      </header>

      {article.coverImageUrl && <StoryImage src={article.coverImageUrl} alt={article.title} className="reading-cover" eager />}

      <div className={outline.length ? 'reading-layout with-outline' : 'reading-layout'}>
        {outline.length > 0 && (
          <aside className="reading-outline">
            <nav aria-label={t('contents')}>
              <h2>{t('inArticle')}</h2>
              {outline.map((section) => <a key={section.id} href={`#${section.id}`} lang={contentLanguage}>{section.label}</a>)}
            </nav>
          </aside>
        )}
        <div className="reading-content">
          {isStale && <Alert type="warning" showIcon title={t('stale')} />}
          <div lang={contentLanguage}><ArticleBody blocks={article.content} outline /></div>
          {article.review && <>
            <ReviewOffers offers={article.review.offers} />
            <ReviewSources sources={article.review.sources} />
          </>}
          {article.tags.length > 0 && <ul className="reading-tags">{article.tags.map((tag) => <li key={tag.slug}>{tag.name}</li>)}</ul>}
          {!article.review && article.places.length > 0 && <section className="reading-panel"><h2>{t('nearby')}</h2><NearbyPlaces places={article.places} /></section>}
          {!!updates?.length && (
            <section className="reading-panel">
              <h2>{t('updates')}</h2>
              <Timeline items={updates.map((item) => ({ content: <><time dateTime={item.createdAt}>{localDate(item.createdAt, locale)}</time> · <span lang={originalLocale}>{item.changeNote}</span></> }))} />
            </section>
          )}
          <section className="reading-panel"><h2>{t('ratings')}</h2><RatingWidget articleId={article.id} /></section>
          <div className="reading-panel"><CommentSection articleId={article.id} commentCount={article.commentCount} /></div>
        </div>
      </div>

      {relatedItems.length > 0 && (
        <section className="stories-section">
          <div className="editorial-section-title"><h2>{t('related')}</h2><Link to={categoryLink}>{t('more')} <ArrowRightOutlined /></Link></div>
          <div className="story-grid">{relatedItems.map((item) => <ArticleCard key={item.id} article={item} />)}</div>
        </section>
      )}
    </article>
  );
}
