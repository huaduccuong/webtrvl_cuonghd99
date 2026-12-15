import { CopyOutlined, ExportOutlined, LinkOutlined, TagOutlined } from '@ant-design/icons';
import { App } from 'antd';
import { useEffect, useState } from 'react';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { marketplaces, type ReviewOffer, type ReviewSource } from '../types';

function webLink(value?: string | null) {
  try {
    const url = new URL(value ?? '');
    if (url.protocol === 'https:' || url.protocol === 'http:') return url.href;
  } catch {
    return undefined;
  }
}

export function ReviewOffers({ offers }: { offers: ReviewOffer[] }) {
  const { message } = App.useApp();
  const { locale } = useLocale();
  const timeFormat = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short', timeZone: 'Asia/Ho_Chi_Minh' });
  const [now, setNow] = useState(Date.now);
  useEffect(() => {
    if (!offers.some((offer) => offer.startsAt || offer.endsAt)) return;
    const timer = window.setInterval(() => setNow(Date.now()), 1000);
    return () => window.clearInterval(timer);
  }, [offers]);
  const current = offers.filter((offer) => webLink(offer.affiliateUrl)
    && (!offer.startsAt || Date.parse(offer.startsAt) <= now)
    && (!offer.endsAt || Date.parse(offer.endsAt) > now));
  if (!current.length) return null;

  const copy = async (code: string) => {
    try {
      await navigator.clipboard.writeText(code);
      message.success('Đã sao chép mã');
    } catch {
      message.error('Không sao chép được. Bạn có thể chọn mã để sao chép.');
    }
  };

  return (
    <section className="review-offers reading-panel" id="uu-dai">
      <h2><TagOutlined aria-hidden="true" /> Nơi mua và ưu đãi</h2>
      <p>Trang có thể nhận hoa hồng từ đơn đủ điều kiện qua các link bên dưới. Kiểm tra giá và lượt dùng mã tại sàn.</p>
      <ul>
        {current.map((offer, index) => (
          <li key={index} className="review-offer">
            <div>
              <span className="review-market">{marketplaces[offer.marketplace]}</span>
              <strong>{offer.title}</strong>
              {offer.terms && <p>{offer.terms}</p>}
              {offer.endsAt && <small>Đến <time dateTime={offer.endsAt}>{timeFormat.format(new Date(offer.endsAt))} (giờ Việt Nam)</time></small>}
              {webLink(offer.sourceUrl) && <a className="review-offer-source" href={webLink(offer.sourceUrl)} target="_blank" rel="noopener noreferrer">Nguồn ưu đãi <ExportOutlined /></a>}
            </div>
            <div className="review-offer-actions">
              {offer.code && <button type="button" className="outline-action" onClick={() => void copy(offer.code!)} aria-label={'Sao chép mã ' + offer.code}>
                <code>{offer.code}</code><CopyOutlined />
              </button>}
              <a className="primary-action" href={webLink(offer.affiliateUrl)} target="_blank" rel="sponsored noopener noreferrer">
                Mở {marketplaces[offer.marketplace]} <ExportOutlined />
              </a>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}

export function ReviewSources({ sources }: { sources: ReviewSource[] }) {
  const links = sources.filter((source) => webLink(source.url));
  if (!links.length) return null;
  return (
    <section className="review-sources reading-panel" id="nguon-tham-khao">
      <h2><LinkOutlined aria-hidden="true" /> Nguồn tham khảo</h2>
      <ul>
        {links.map((source, index) => (
          <li key={index}>
            <a href={webLink(source.url)} target="_blank" rel="noopener noreferrer">{source.title} <ExportOutlined /></a>
            {source.note && <p>{source.note}</p>}
          </li>
        ))}
      </ul>
    </section>
  );
}
