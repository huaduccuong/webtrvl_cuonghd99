import { EnvironmentOutlined, StarFilled } from '@ant-design/icons';
import { Button, Empty, Tabs } from 'antd';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import type { MessageKey } from '../../../common/i18n/messages';
import type { ArticlePlace } from '../../articles/types';

const placeTypes: Partial<Record<number, MessageKey>> = { 1: 'hotels', 2: 'restaurants', 3: 'tours', 4: 'vehicleRental', 5: 'sights' };

/** Khách sạn, dịch vụ gắn với bài viết, chia tab theo loại. */
export function NearbyPlaces({ places }: { places: ArticlePlace[] }) {
  const { t } = useLocale();
  if (places.length === 0) return <Empty description={t('noPlaces')} />;

  const types = [...new Set(places.map((p) => p.type))].sort();

  return (
    <Tabs
      items={types.map((type) => ({
        key: String(type),
        label: t(placeTypes[type] ?? 'other'),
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
  const { locale, t } = useLocale();
  const currency = new Intl.NumberFormat(locale, { style: 'currency', currency: 'VND' });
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
          {place.distanceKm != null && ` · ${place.distanceKm.toLocaleString(locale)} km`}
        </p>
      )}
      {place.priceFrom != null && (
        <p className="text-sm text-slate-700">
          {place.priceTo == null ? t('fromPrice', { price: currency.format(place.priceFrom) }) : `${currency.format(place.priceFrom)} – ${currency.format(place.priceTo)}`}
        </p>
      )}
      {place.note && <p className="text-sm text-slate-600">{place.note}</p>}
      {place.bookingUrl && (
        <Button type="link" href={place.bookingUrl} target="_blank" rel="noopener noreferrer" className="self-start !px-0">
          {t('book')}
        </Button>
      )}
    </div>
  );
}
