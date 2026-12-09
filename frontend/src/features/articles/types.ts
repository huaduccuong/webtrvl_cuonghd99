// Khớp các class Models.cs bên backend (JSON dạng camelCase).

/** Một khối nội dung trong bài viết. Thêm loại khối mới: thêm vào đây và vào ArticleBody. */
export type ContentBlock =
  | { type: 'paragraph'; text: string }
  | { type: 'heading'; text: string }
  | { type: 'tip'; text: string }
  | { type: 'image'; url: string; caption?: string }
  | { type: 'video'; youtubeId: string; caption?: string };

export type BlockType = ContentBlock['type'];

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
  locationName: string;
  locationSlug: string;
  authorName: string;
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
  locationId: number;
  locationName: string;
  locationSlug: string;
  authorName: string;
  places: ArticlePlace[];
  tags: { name: string; slug: string }[];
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
