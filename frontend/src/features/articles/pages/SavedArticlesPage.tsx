import { BookFilled, SearchOutlined } from '@ant-design/icons';
import { App, Button, Input, Pagination } from 'antd';
import { Link, useSearchParams } from 'react-router';
import { PageIntro } from '../../../components/ui/PageIntro';
import { QueryState } from '../../../components/ui/QueryState';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { getErrorMessage } from '../../../utils/errors';
import { useSavedArticles, useSetBookmark } from '../bookmarks';
import { ArticleCard } from '../components/ArticleCard';

const PAGE_SIZE = 9;

export function SavedArticlesPage() {
  const { t, locale } = useLocale();
  const [params, setParams] = useSearchParams();
  const page = Math.min(1000000, Math.max(1, Math.trunc(Number(params.get('page'))) || 1));
  const q = params.get('q')?.trim() || undefined;
  const saved = useSavedArticles(page, PAGE_SIZE, q);
  const setBookmark = useSetBookmark();
  const { message } = App.useApp();

  const goToPage = (next: number) => setParams({
    ...(q ? { q } : {}), ...(next > 1 ? { page: String(next) } : {}),
  });
  return (
    <div className="inner-page">
      <PageIntro title={t('saved')} description={t('savedDescription')} />
      <div className="saved-search">
        <Input.Search key={q ?? ''} aria-label={t('search')} defaultValue={q}
          placeholder={locale === 'vi' ? 'Tìm trong bài đã lưu…' : 'Search saved articles…'}
          onSearch={(value) => setParams(value.trim() ? { q: value.trim() } : {})}
          allowClear enterButton={<SearchOutlined />} maxLength={200} />
      </div>
      {saved.data?.items.length ? (
        <div className="story-grid">
          {saved.data.items.map((article) => (
            <ArticleCard key={article.id} article={article} actions={
              <button type="button" className="circle-action is-selected" title={t('removeBookmark')} aria-label={`${t('removeBookmark')} · ${article.title}`}
                disabled={setBookmark.isPending} onClick={() => setBookmark.mutate({ articleId: article.id, saved: false }, {
                  onError: (error) => message.error(getErrorMessage(error)),
                  onSuccess: () => message.success(t('removedBookmark')),
                })}><BookFilled /></button>
            } />
          ))}
        </div>
      ) : (
        <QueryState loading={saved.isPending} error={saved.isError} retry={() => void saved.refetch()} empty={q
          ? (locale === 'vi' ? 'Không có bài đã lưu nào khớp từ khóa.' : 'No saved articles match.') : t('noSaved')} />
      )}
      {saved.data && saved.data.total > PAGE_SIZE && page <= Math.ceil(saved.data.total / PAGE_SIZE) && (
        <Pagination className="news-pagination" current={page} pageSize={PAGE_SIZE} showSizeChanger={false} showLessItems
          total={saved.data.total} onChange={goToPage} />
      )}
      {page > 1 && saved.data?.items.length === 0 && <Button className="mt-4" onClick={() => goToPage(1)}>{t('firstPage')}</Button>}
      {!q && page === 1 && saved.data?.total === 0 && <Link className="primary-action mt-4" to="/tin-tuc">{t('exploreNews')}</Link>}
    </div>
  );
}
