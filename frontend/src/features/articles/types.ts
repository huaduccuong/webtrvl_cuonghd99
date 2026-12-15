import type { Locale } from '../../common/i18n/locales';

// Khớp các class Models.cs bên backend (JSON dạng camelCase).

/** Một khối nội dung trong bài viết. Thêm loại khối mới: thêm vào đây và vào ArticleBody. */
export const reviewSectionLabels = {
  introduction: 'Giới thiệu',
  pros: 'Ưu điểm',
  cons: 'Nhược điểm',
  verdict: 'Kết luận',
};

export type ReviewSection = keyof typeof reviewSectionLabels;

export function isReviewSection(type: string): type is ReviewSection {
  return Object.hasOwn(reviewSectionLabels, type);
}

export type ContentBlock =
  | { type: 'paragraph'; text: string }
  | { type: 'heading'; text: string }
  | { type: 'tip'; text: string }
  | { type: ReviewSection; text: string }
  | { type: 'image'; url: string; caption?: string }
  | { type: 'video'; youtubeId: string; caption?: string }
  | { type: 'affiliate'; url: string; text: string };

export type BlockType = ContentBlock['type'];

export type Marketplace = 'shopee' | 'tiktok-shop';

export const marketplaces: Record<Marketplace, string> = { shopee: 'Shopee', 'tiktok-shop': 'TikTok Shop' };

export interface ReviewSource {
  title: string;
  url: string;
  note?: string | null;
}

export interface ReviewOffer {
  marketplace: Marketplace;
  title: string;
  affiliateUrl: string;
  code?: string | null;
  terms?: string | null;
  sourceUrl?: string | null;
  startsAt?: string | null;
  endsAt?: string | null;
}

export interface ProductReview {
  productName: string;
  sources: ReviewSource[];
  offers: ReviewOffer[];
}

export interface Category {
  id: number;
  name: string;
  slug: string;
  description: string | null;
  sortOrder: number;
  isActive: boolean;
  isReviewCategory: boolean;
}

export interface ArticleListItem {
  id: number;
  slug: string;
  title: string;
  summary: string | null;
  coverImageUrl: string | null;
  status: number;
  publishedAt: string | null;
  lastUpdatedAt: string;
  ratingAvg: number;
  ratingCount: number;
  commentCount: number;
  viewCount: number;
  locationName: string | null;
  locationSlug: string | null;
  authorName: string;
  categoryName: string | null;
  categorySlug: string | null;
  isFeatured: boolean;
  isReview: boolean;
  contentLanguage: Locale;
}

export interface ArticlePlace {
  id: number;
  type: number;
  name: string;
  slug: string;
  address: string | null;
  starRating: number | null;
  priceFrom: number | null;
  priceTo: number | null;
  bookingUrl: string | null;
  relation: number;
  distanceKm: number | null;
  note: string | null;
}

export interface ArticleDetail {
  id: number;
  slug: string;
  title: string;
  summary: string | null;
  content: ContentBlock[];
  coverImageUrl: string | null;
  status: number;
  version: number;
  publishedAt: string | null;
  lastUpdatedAt: string;
  lastReviewedAt: string | null;
  ratingAvg: number;
  ratingCount: number;
  commentCount: number;
  viewCount: number;
  latitude: number | null;
  longitude: number | null;
  locationId: number | null;
  locationName: string | null;
  locationSlug: string | null;
  authorName: string;
  categoryName: string | null;
  categorySlug: string | null;
  contentLanguage: Locale;
  availableLanguages: Locale[];
  isTranslationOutdated: boolean;
  places: ArticlePlace[];
  tags: { name: string; slug: string }[];
  review: ProductReview | null;
}

export interface ArticleUpdateItem {
  version: number;
  changeNote: string;
  createdAt: string;
}

export interface LocationItem {
  id: number;
  parentId: number | null;
  name: string;
  slug: string;
  type: number; // 1 vùng, 2 điểm đến
  latitude: number | null;
  longitude: number | null;
}
