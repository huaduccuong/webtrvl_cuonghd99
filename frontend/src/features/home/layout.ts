import { useQuery } from '@tanstack/react-query';
import { http } from '../../api/http';

export const homeSectionLabels = {
  hero: 'Ảnh bìa và lời giới thiệu',
  categories: 'Danh mục sản phẩm',
  featured: 'Review nổi bật',
  latest: 'Review mới nhất',
  category: 'Review theo danh mục',
};

export type HomeSectionKind = keyof typeof homeSectionLabels;

export interface HomeSection {
  kind: HomeSectionKind;
  enabled: boolean;
  title?: string | null;
  description?: string | null;
  imageUrl?: string | null;
  categorySlug?: string | null;
  limit?: number | null;
}

export interface HomeLayout {
  revision: number;
  sections: HomeSection[];
}

export const defaultHomeSections: HomeSection[] = [
  { kind: 'hero', enabled: true },
  { kind: 'categories', enabled: true },
  { kind: 'featured', enabled: true, limit: 6 },
];

export const homeLayoutKey = ['home-layout'] as const;

export const useHomeLayout = () => useQuery({
  queryKey: homeLayoutKey,
  queryFn: () => http.get<HomeLayout>('/home-layout').then((response) => response.data),
});

export const saveHomeLayout = (layout: HomeLayout) =>
  http.put<HomeLayout>('/admin/home-layout', layout).then((response) => response.data);
