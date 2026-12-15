import { AppstoreOutlined, ArrowRightOutlined, HeartOutlined, HomeOutlined, LaptopOutlined, TagOutlined } from '@ant-design/icons';
import { Link } from 'react-router';
import { useLocale } from '../common/i18n/LocaleProvider';
import { QueryState } from '../components/ui/QueryState';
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
  return (
    <div className="review-home">
      {sections.filter((section) => section.enabled).map((section) => {
        const key = section.kind === 'category' ? `category-${section.categorySlug}` : section.kind;
        if (section.kind === 'hero') return <HomeHero key={key} section={section} />;
        if (section.kind === 'categories') return <HomeCategories key={key} categories={reviewCategories} title={section.title} />;
        const category = reviewCategories.find((item) => item.slug === section.categorySlug);
        if (section.kind === 'category' && !category) return null;
        return <HomeFeed key={key} section={section} category={category} />;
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

function HomeFeed({ section, category }: { section: HomeSection; category?: Category }) {
  const { locale, t } = useLocale();
  const vi = locale === 'vi';
  const limit = section.limit ?? 6;
  const featured = section.kind === 'featured';
  const latest = useArticles({ reviewOnly: true, category: category?.slug, pageSize: limit });
  const pinnedQuery = useArticles({ reviewOnly: true, featured: true, pageSize: Math.min(3, limit) }, featured);
  const pinned = featured ? (pinnedQuery.data?.items ?? []) : [];
  const seen = new Set(pinned.map((article) => article.id));
  const items = [...pinned, ...(latest.data?.items ?? []).filter((article) => !seen.has(article.id))].slice(0, limit);
  const title = section.title?.trim() || category?.name || (pinned.length
    ? (vi ? 'Review chọn lọc' : 'Selected reviews')
    : (vi ? 'Review mới nhất' : 'Latest reviews'));
  const href = category ? `/chuyen-muc/${category.slug}` : '/review';
  return (
    <section className="stories-section review-stories" aria-label={title}>
      <div className="editorial-section-title">
        <h2>{title}</h2>
        <Link to={href}>{t('viewAll')} <ArrowRightOutlined /></Link>
      </div>
      {items.length > 0
        ? <div className="story-grid">{items.map((article) => <ArticleCard key={article.id} article={article} />)}</div>
        : <QueryState loading={latest.isPending} error={latest.isError} retry={() => void latest.refetch()}
            empty={vi ? 'Chưa có bài review được xuất bản.' : 'Published reviews will appear here.'} />}
    </section>
  );
}
