import { AppstoreOutlined, ArrowRightOutlined, HeartOutlined, HomeOutlined, LaptopOutlined, TagOutlined } from '@ant-design/icons';
import { Button, Pagination } from 'antd';
import { Link, useSearchParams } from 'react-router';
import { useLocale } from '../common/i18n/LocaleProvider';
import { QueryState } from '../components/ui/QueryState';
import { SiteSearchForm } from '../components/ui/SiteSearchForm';
import { useArticles, useCategories } from '../features/articles/api';
import { ArticleCard } from '../features/articles/components/ArticleCard';
import type { Category } from '../features/articles/types';
import { defaultHomeSections, useHomeLayout, type HomeSection } from '../features/home/layout';

const categoryIcons = {
  'cong-nghe': LaptopOutlined,
  'gia-dung': HomeOutlined,
  'lam-dep': HeartOutlined,
  'doi-song': AppstoreOutlined,
};

export function HomePage() {
  const layout = useHomeLayout();
  if (layout.isPending) return <QueryState loading />;
  return <HomeContent sections={layout.data?.sections ?? defaultHomeSections} />;
}

export function HomeContent({ sections }: { sections: HomeSection[] }) {
  const categories = useCategories();
  const reviewCategories = (categories.data ?? []).filter((category) => category.isReviewCategory);
  const visibleSections = sections.filter((section) => section.enabled &&
    (section.kind !== 'category' || reviewCategories.some((category) => category.slug === section.categorySlug)));
  const firstFeed = visibleSections.find((section) => section.kind !== 'hero' && section.kind !== 'categories');
  return (
    <div className="review-home">
      {visibleSections.map((section) => {
        const key = section.kind === 'category' ? `category-${section.categorySlug}` : section.kind;
        if (section.kind === 'hero') return <HomeHero key={key} section={section} />;
        if (section.kind === 'categories') return <HomeCategories key={key} categories={reviewCategories} title={section.title} />;
        const category = reviewCategories.find((item) => item.slug === section.categorySlug);
        return <HomeFeed key={key} section={section} category={category} showSearch={section === firstFeed} />;
      })}
    </div>
  );
}

function HomeHero({ section }: { section: HomeSection }) {
  const { locale } = useLocale();
  const vi = locale === 'vi';
  const title = section.title?.trim() || (vi ? 'Review sản phẩm trước khi mua' : 'Read reviews before you buy');
  const description = section.description?.trim() || (vi
    ? 'Tìm món đồ hợp nhu cầu qua bài review có nguồn tham khảo, rồi xem ưu đãi và điều kiện mua ngay trong bài.'
    : 'Find products that fit your needs through sourced reviews, then check offers and their terms in each article.');
  return (
    <section className="review-hero">
      <div className="review-hero-body">
        <h1>{title}</h1>
        <p className="review-hero-summary">{description}</p>
        <div className="review-hero-actions">
          <Link className="primary-action" to="/review">{vi ? 'Khám phá review' : 'Explore reviews'} <ArrowRightOutlined /></Link>
          <Link className="outline-action" to="/voucher"><TagOutlined /> {vi ? 'Xem voucher' : 'Browse vouchers'}</Link>
        </div>
      </div>
      <img src={section.imageUrl?.trim() || '/images/reviews/cover.webp'} alt="" width="1320" height="880" fetchPriority="high" className="review-hero-image" />
    </section>
  );
}

function HomeCategories({ categories, title }: { categories: Category[]; title?: string | null }) {
  const { locale } = useLocale();
  if (!categories.length) return null;
  return (
    <section>
      {title?.trim() && <div className="editorial-section-title"><h2>{title}</h2></div>}
      <nav className="review-categories" aria-label={title?.trim() || (locale === 'vi' ? 'Chuyên mục sản phẩm' : 'Product categories')}>
        {categories.map((category) => {
          const Icon = categoryIcons[category.slug as keyof typeof categoryIcons] ?? AppstoreOutlined;
          return (
            <Link key={category.id} to={`/chuyen-muc/${category.slug}`}>
              <Icon aria-hidden="true" /><span>{category.name}</span><ArrowRightOutlined aria-hidden="true" />
            </Link>
          );
        })}
      </nav>
    </section>
  );
}

function HomeFeed({ section, category, showSearch }: { section: HomeSection; category?: Category; showSearch: boolean }) {
  const { locale, t } = useLocale();
  const vi = locale === 'vi';
  const limit = section.limit ?? 6;
  const homeFeatured = section.kind === 'featured' || undefined;
  const [params, setParams] = useSearchParams();
  const pageKey = `trang-${section.kind === 'category' ? section.categorySlug : section.kind}`;
  const page = Math.min(1000000, Math.max(1, Math.trunc(Number(params.get(pageKey))) || 1));
  const latest = useArticles({ reviewOnly: true, category: category?.slug, pageSize: limit, page, homeFeatured });
  const items = latest.data?.items ?? [];
  const title = section.title?.trim() || category?.name || (homeFeatured
    ? (vi ? 'Review chọn lọc' : 'Selected reviews')
    : (vi ? 'Review mới nhất' : 'Latest reviews'));
  const href = category ? `/chuyen-muc/${category.slug}` : '/review';
  function changePage(next: number) {
    setParams((current) => {
      const query = new URLSearchParams(current);
      if (next > 1) query.set(pageKey, String(next));
      else query.delete(pageKey);
      return query;
    }, { preventScrollReset: true });
  }
  return (
    <section className="stories-section review-stories" aria-label={title}>
      <div className="editorial-section-title">
        <h2>{title}</h2>
        <Link to={href}>{t('viewAll')} <ArrowRightOutlined /></Link>
      </div>
      {showSearch && <div className="home-feed-search"><SiteSearchForm /></div>}
      {items.length > 0
        ? <div className="story-grid">{items.map((article) => <ArticleCard key={article.id} article={article} />)}</div>
        : <QueryState loading={latest.isPending} error={latest.isError} retry={() => void latest.refetch()}
            empty={vi ? 'Chưa có bài review được xuất bản.' : 'Published reviews will appear here.'} />}
      {latest.data && latest.data.total > limit && page <= Math.ceil(latest.data.total / limit) &&
        <Pagination className="news-pagination" current={page} pageSize={limit} total={latest.data.total}
          showSizeChanger={false} showLessItems onChange={changePage} />}
      {page > 1 && latest.data?.items.length === 0 && <Button className="mt-4" onClick={() => changePage(1)}>{t('firstPage')}</Button>}
    </section>
  );
}
