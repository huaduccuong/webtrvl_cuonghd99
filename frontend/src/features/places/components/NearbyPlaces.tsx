import { EnvironmentOutlined, StarFilled } from '@ant-design/icons';
import { Button, Empty, Tabs } from 'antd';
import { formatPrice, PLACE_TYPES } from '../../../utils/format';
import type { ArticlePlace } from '../../articles/types';

/** Khách sạn, dịch vụ gắn với bài viết, chia tab theo loại. */
export function NearbyPlaces({ places }: { places: ArticlePlace[] }) {
  if (places.length === 0) return <Empty description="Chưa có địa điểm gợi ý" />;

  const types = [...new Set(places.map((p) => p.type))].sort();

  return (
    <Tabs
      items={types.map((type) => ({
        key: String(type),
        label: PLACE_TYPES[type] ?? 'Khác',
        children: (
          <div className="grid gap-3 sm:grid-cols-2">
            {places
              .filter((p) => p.type === type)
              .map((p) => (
                <PlaceCard key={p.id} place={p} />
              ))}
          </div>
        ),
      }))}
    />
  );
}

function PlaceCard({ place }: { place: ArticlePlace }) {
  return (
    <div className="flex flex-col gap-1 rounded-lg border border-slate-200 bg-white p-4">
      <div className="flex items-start justify-between gap-2">
        <h4 className="font-semibold text-slate-900">{place.name}</h4>
        {place.starRating && (
          <span className="shrink-0 text-xs !text-amber-500">
            {Array.from({ length: place.starRating }, (_, i) => (
              <StarFilled key={i} />
            ))}
          </span>
        )}
      </div>
      {place.address && (
        <p className="text-sm text-slate-500">
          <EnvironmentOutlined /> {place.address}
          {place.distanceKm != null && ` · cách ${place.distanceKm} km`}
        </p>
      )}
      {place.priceFrom != null && (
        <p className="text-sm text-slate-700">
          Giá từ <b>{formatPrice(place.priceFrom)}</b>
          {place.priceTo != null && ` đến ${formatPrice(place.priceTo)}`}
        </p>
      )}
      {place.note && <p className="text-sm text-slate-600">{place.note}</p>}
      {place.bookingUrl && (
        <Button type="link" href={place.bookingUrl} target="_blank" rel="noopener noreferrer" className="self-start !px-0">
          Xem và đặt chỗ
        </Button>
      )}
    </div>
  );
}
