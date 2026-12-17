import { EnvironmentOutlined, SearchOutlined } from '@ant-design/icons';
import { Button, Input, Pagination, Segmented, Select } from 'antd';
import { isAxiosError } from 'axios';
import { useParams, useSearchParams } from 'react-router';
import { PageIntro } from '../components/ui/PageIntro';
import { QueryState } from '../components/ui/QueryState';
import { useLocale } from '../common/i18n/LocaleProvider';
import { categoryLabel } from '../common/i18n/messages';
import { useArticles, useCategory, useLocations } from '../features/articles/api';
import { ArticleCard } from '../features/articles/components/ArticleCard';
import { NotFoundPage } from './ErrorPages';

const PAGE_SIZE = 9;

export function NewsPage({ mode = 'legacy' }: { mode?: 'legacy' | 'reviews' | 'vouchers' | 'category' | 'search' }) {
  const { locale, t } = useLocale();
  const { category: categorySlug } = useParams();
  const [params, setParams] = useSearchParams();
  const q = params.get('q')?.trim() || undefined;
  const globalSearch = mode === 'search';
  const scope = globalSearch && ['review', 'voucher'].includes(params.get('loai') ?? '') ? params.get('loai') : 'all';
  const page = Math.min(1000000, Math.max(1, Math.trunc(Number(params.get('page'))) || 1));
  const sort = params.get('sap-xep') === 'doc-nhieu' ? 'popular' : undefined;
  const category = useCategory(categorySlug ?? '');
  const vouchers = mode === 'vouchers' || scope === 'voucher';
  const reviews = vouchers || scope === 'review' || mode === 'reviews' || !!category.data?.isReviewCategory;
  const location = reviews || globalSearch ? undefined : params.get('location') || undefined;
  const locations = useLocations(!globalSearch && !reviews && (!categorySlug || !!category.data));
  const articles = useArticles({ category: categorySlug, location, q, sort, page, pageSize: PAGE_SIZE,
    reviewOnly: globalSearch && !reviews ? undefined : reviews, vouchersOnly: vouchers,
  }, (!categorySlug || !!category.data) && (!globalSearch || !!q));

  const update = (key: string, value?: string) => {
    const next = new URLSearchParams(params);
    if (key !== 'page') next.delete('page');
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next);
  };

  if (categorySlug && category.isError && isAxiosError(category.error) && category.error.response?.status === 404) return <NotFoundPage />;
  if (categorySlug && !category.data) return <QueryState loading={category.isPending} error={category.isError} retry={() => void category.refetch()} />;

  const title = category.data ? categoryLabel(locale, category.data.slug, category.data.name)
    : globalSearch || q ? t('searchResults') : vouchers ? 'Voucher' : reviews ? (locale === 'vi' ? 'Review sản phẩm' : 'Product reviews') : t('news');

  return (
    <div className="inner-page">
      <PageIntro title={title} description={locale === 'vi' ? category.data?.description
        ?? (vouchers ? 'Xem điều kiện voucher và link mua từ các bài review.' : undefined) : undefined} />
      <div className={reviews || globalSearch ? 'news-filters review-filters' : 'news-filters'}>
        <Input.Search key={q ?? ''} aria-label={t('search')} defaultValue={q}
          placeholder={reviews || globalSearch ? (locale === 'vi' ? 'Tên sản phẩm, mẫu mã hoặc mã voucher…' : 'Product, model or voucher code…') : t('searchTitleOrPlace')}
          onSearch={(value) => update('q', value.trim())} allowClear enterButton={<SearchOutlined />} maxLength={200} />
        {!globalSearch && !reviews && <Select aria-label={t('filterByRegion')} prefix={<EnvironmentOutlined />} value={location ?? null}
          onChange={(value) => update('location', value ?? undefined)} options={[
            { value: null, label: t('allRegions') },
            ...(locations.data ?? []).map((item) => ({ value: item.slug, label: item.name })),
          ]} />}
        <Select aria-label={t('sortStories')} value={sort ?? 'latest'}
          onChange={(value) => update('sap-xep', value === 'popular' ? 'doc-nhieu' : undefined)}
          options={[{ value: 'latest', label: q ? (locale === 'vi' ? 'Liên quan nhất' : 'Most relevant') : t('latest') },
            { value: 'popular', label: t('popular') }]} />
      </div>
      {globalSearch && <Segmented className="site-search-scope" aria-label={locale === 'vi' ? 'Loại kết quả' : 'Result type'}
        value={scope ?? 'all'} onChange={(value) => update('loai', value === 'all' ? undefined : value)}
        options={[{ value: 'all', label: locale === 'vi' ? 'Tất cả' : 'All' }, { value: 'review', label: 'Review' },
          { value: 'voucher', label: 'Voucher' }]} />}
      {articles.data && q && <p className="result-count">{t('resultCount', { count: articles.data.total.toLocaleString(locale) })} <strong>“{q}”</strong></p>}
      {articles.data?.items.length ? (
        <div className="story-grid">{articles.data.items.map((item) => <ArticleCard article={item} key={item.id} voucher={vouchers} />)}</div>
      ) : (
        <QueryState loading={articles.isPending && (!globalSearch || !!q)} error={articles.isError} retry={() => void articles.refetch()}
          empty={globalSearch && !q ? (locale === 'vi' ? 'Nhập từ khóa để tìm trên Dấu Chân.' : 'Enter a keyword to search Dấu Chân.')
            : vouchers && !q ? (locale === 'vi' ? 'Chưa có voucher đang mở.' : 'No active vouchers yet.') : undefined} />
      )}
      {articles.data && articles.data.total > PAGE_SIZE && page <= Math.ceil(articles.data.total / PAGE_SIZE) && (
        <Pagination className="news-pagination" current={page} pageSize={PAGE_SIZE} total={articles.data.total} showSizeChanger={false} showLessItems
          onChange={(number) => update('page', number === 1 ? undefined : String(number))} />
      )}
      {page > 1 && articles.data?.items.length === 0 && <Button className="mt-4" onClick={() => update('page')}>{t('firstPage')}</Button>}
    </div>
  );
}
