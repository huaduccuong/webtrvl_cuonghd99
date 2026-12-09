import dayjs from 'dayjs';

export const formatDate = (value?: string | null) => (value ? dayjs(value).format('DD/MM/YYYY') : '');

export const formatDateTime = (value?: string | null) => (value ? dayjs(value).format('DD/MM/YYYY HH:mm') : '');

export const fromNow = (value?: string | null) => (value ? dayjs(value).fromNow() : '');

export const formatPrice = (value?: number | null) =>
  value == null ? '' : `${value.toLocaleString('vi-VN')}đ`;

export const PLACE_TYPES: Record<number, string> = {
  1: 'Khách sạn',
  2: 'Ăn uống',
  3: 'Tour',
  4: 'Thuê xe',
  5: 'Tham quan',
};

export const ARTICLE_STATUS: Record<number, { label: string; color: string }> = {
  0: { label: 'Nháp', color: 'default' },
  1: { label: 'Đã xuất bản', color: 'green' },
  2: { label: 'Lưu trữ', color: 'orange' },
};
