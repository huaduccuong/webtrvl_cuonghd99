import { ArrowRightOutlined, SearchOutlined } from '@ant-design/icons';
import { Input } from 'antd';
import type { FormEvent } from 'react';
import { useNavigate } from 'react-router';
import { useLocale } from '../../common/i18n/LocaleProvider';

export function SiteSearchForm({ initialQuery, autoFocus, onSearch }: {
  initialQuery?: string;
  autoFocus?: boolean;
  onSearch?: () => void;
}) {
  const { locale, t } = useLocale();
  const navigate = useNavigate();
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const q = String(new FormData(event.currentTarget).get('q') ?? '').trim();
    if (!q) return;
    onSearch?.();
    navigate(`/tim-kiem?${new URLSearchParams({ q })}`);
  }
  return (
    <form className="site-search-form" role="search" onSubmit={submit}>
      <Input name="q" type="search" defaultValue={initialQuery} autoFocus={autoFocus} size="large" maxLength={200}
        prefix={<SearchOutlined />} aria-label={t('search')} required
        placeholder={locale === 'vi' ? 'Tên sản phẩm, mẫu mã hoặc mã voucher…' : 'Product, model or voucher code…'} />
      <button className="primary-action" type="submit">{t('search')} <ArrowRightOutlined /></button>
    </form>
  );
}
