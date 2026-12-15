import { AppstoreOutlined, ArrowRightOutlined, HeartOutlined, HomeOutlined, LaptopOutlined, TagOutlined } from '@ant-design/icons';
import { Link } from 'react-router';
import { useLocale } from '../common/i18n/LocaleProvider';
import { QueryState } from '../components/ui/QueryState';
import { useArticles, useCategories } from '../features/articles/api';
import { ArticleCard } from '../features/articles/components/ArticleCard';

const categoryIcons = {
  'cong-nghe': LaptopOutlined,
  'gia-dung': HomeOutlined,
  'lam-dep': HeartOutlined,
  'doi-song': AppstoreOutlined,
};

export function HomePage() {
  const { locale, t } = useLocale();
  const vi = locale === 'vi';
  const latest = useArticles({ reviewOnly: true, pageSize: 6 });
  const featured = useArticles({ reviewOnly: true, featured: true, pageSize: 3 });
  const categories = useCategories();
  const reviewCategories = (categories.data ?? []).filter((category) => category.isReviewCategory);
  const pinned = featured.data?.items ?? [];
  const items = [...pinned, ...(latest.data?.items ?? []).filter((item) => !pinned.some((p) => p.id === item.id))].slice(0, 6);

  return (
    <div className="review-home">
      <section className="review-hero">
        <div className="review-hero-body">
          <p className="review-eyebrow">Shopee <span /> TikTok Shop</p>
          <h1>{vi ? 'Review sản phẩm trước khi mua' : 'Read reviews before you buy'}</h1>
          <p className="review-hero-summary">{vi
            ? 'Tìm món đồ hợp nhu cầu qua bài review có nguồn tham khảo, rồi xem ưu đãi và điều kiện mua ngay trong bài.'
            : 'Find products that fit your needs through sourced reviews, then check offers and their terms in each article.'}</p>
          <div className="review-hero-actions">
            <Link className="primary-action" to="/review">{vi ? 'Khám phá review' : 'Explore reviews'} <ArrowRightOutlined /></Link>
            <Link className="outline-action" to="/voucher"><TagOutlined /> {vi ? 'Xem voucher' : 'Browse vouchers'}</Link>
          </div>
        </div>
        <img src="/images/reviews/cover.webp" alt="" width="1320" height="880" fetchPriority="high" className="review-hero-image" />
      </section>

      {reviewCategories.length > 0 && (
        <nav className="review-categories" aria-label={vi ? 'Chuyên mục sản phẩm' : 'Product categories'}>
          {reviewCategories.map((category) => {
            const Icon = categoryIcons[category.slug as keyof typeof categoryIcons] ?? AppstoreOutlined;
            return <Link key={category.id} to={'/chuyen-muc/' + category.slug}>
              <Icon aria-hidden="true" /><span>{category.name}</span><ArrowRightOutlined aria-hidden="true" />
            </Link>;
          })}
        </nav>
      )}

      <section className="stories-section review-stories" aria-labelledby="reviews-heading">
        <div className="editorial-section-title">
          <h2 id="reviews-heading">{pinned.length ? (vi ? 'Review chọn lọc' : 'Selected reviews') : (vi ? 'Review mới nhất' : 'Latest reviews')}</h2>
          <Link to="/review">{t('viewAll')} <ArrowRightOutlined /></Link>
        </div>
        {items.length > 0
          ? <div className="story-grid">{items.map((article) => <ArticleCard key={article.id} article={article} />)}</div>
          : <QueryState loading={latest.isPending} error={latest.isError} retry={() => void latest.refetch()}
            empty={vi ? 'Các bài review sẽ xuất hiện tại đây sau khi được xuất bản.' : 'Published reviews will appear here.'} />}
      </section>
    </div>
  );
}
