import { DeleteOutlined, PlusOutlined } from '@ant-design/icons';
import { Button, Card, DatePicker, Form, Input, Select } from 'antd';
import dayjs, { type Dayjs } from 'dayjs';
import { useEffect, useRef, useState } from 'react';
import { http } from '../../../api/http';
import { marketplaces } from '../../articles/types';

const linkRules = [{ required: true, whitespace: true, message: 'Vui lòng nhập đường dẫn.' },
  { pattern: /^https?:\/\/\S+$/i, message: 'Đường dẫn phải bắt đầu bằng https:// hoặc http://.' }];
const optionalLinkRules = linkRules.slice(1);
const titleRules = [{ required: true, whitespace: true, message: 'Vui lòng nhập tên.' }];
const dateProps = {
  getValueProps: (value?: string) => ({ value: value ? dayjs(value) : null }),
  normalize: (value: Dayjs | null) => value?.toISOString() ?? null,
};

type OfferSuggestion = { productTitle: string; salePrice?: string | null; discount?: string | null };
type Lookup = { url: string };

function tiktokProductId(value: string) {
  try {
    const url = new URL(value);
    if (url.protocol !== 'https:' || url.port || url.username || url.password ||
        !/(^|\.)(tiktok\.com|tiktokshop\.com)$/.test(url.hostname)) return null;
    return url.pathname.match(/\/(?:view\/product|pdp)\/(?:[^/]+\/)?([0-9]{1,32})\/?$/)?.[1] ?? null;
  } catch {
    return null;
  }
}

function suggestedOfferTitle(offer: OfferSuggestion) {
  const discount = offer.discount?.match(/^\s*-?(\d{1,3}(?:[.,]\d{1,2})?)\s*%\s*$/)?.[1];
  const percent = discount ? Number(discount.replace(',', '.')) : 0;
  const parts = [offer.salePrice?.trim(), percent > 0 && percent <= 100 ? `Giảm ${discount}%` : null].filter(Boolean);
  const suffix = parts.length ? ' · ' + parts.join(' · ') : '';
  return offer.productTitle.trim().slice(0, Math.max(0, 200 - suffix.length)).trimEnd() + suffix;
}

function OfferAffiliateField({ name }: { name: number }) {
  const form = Form.useFormInstance();
  const [lookup, setLookup] = useState<Lookup>();
  const [suggestion, setSuggestion] = useState<string>();
  const [state, setState] = useState<'idle' | 'loading' | 'unsupported' | 'error'>('idle');
  const autoTitle = useRef<string>(undefined);
  const marketplace = Form.useWatch(['review', 'offers', name, 'marketplace'], form);
  const titlePath = ['review', 'offers', name, 'title'];

  useEffect(() => {
    if (marketplace !== 'tiktok-shop' || !lookup?.url) return;
    const path = ['review', 'offers', name];
    const productId = tiktokProductId(lookup.url);
    if (!productId) {
      setState('unsupported');
      return;
    }
    const controller = new AbortController();
    const timer = window.setTimeout(async () => {
      setState('loading');
      try {
        const { data } = await http.get<OfferSuggestion>(
          '/admin/tiktok-products/' + productId + '/offer-suggestion', { signal: controller.signal });
        if (controller.signal.aborted ||
            form.getFieldValue([...path, 'affiliateUrl'])?.trim() !== lookup.url ||
            form.getFieldValue([...path, 'marketplace']) !== 'tiktok-shop') return;
        const suggestion = suggestedOfferTitle(data);
        const current = form.getFieldValue([...path, 'title']);
        if (!current?.trim() || current === autoTitle.current) {
          autoTitle.current = suggestion;
          form.setFieldValue([...path, 'title'], suggestion);
        }
        setSuggestion(suggestion);
        setState('idle');
      } catch {
        if (!controller.signal.aborted) setState('error');
      }
    }, 500);
    return () => {
      controller.abort();
      window.clearTimeout(timer);
    };
  }, [form, lookup, marketplace, name]);

  function request(url: string) {
    setSuggestion(undefined);
    setState('idle');
    setLookup({ url: url.trim() });
  }

  const latestLink = Form.useWatch(['review', 'offers', name, 'affiliateUrl'], form);
  return <>
    <Form.Item name={[name, 'affiliateUrl']} label="Link affiliate" rules={linkRules}>
      <Input maxLength={2000} inputMode="url" onChange={(event) => request(event.target.value)} />
    </Form.Item>
    {marketplace === 'tiktok-shop' && <>
      <div className="review-offer-suggestion" aria-live="polite">
        {state === 'loading' && <p>Đang tra giá sản phẩm TikTok Shop…</p>}
        {state === 'unsupported' && <p>Dùng link sản phẩm TikTok có mã sản phẩm. Với link rút gọn, mở link để lấy địa chỉ sản phẩm.</p>}
        {state === 'error' && <p>Chưa lấy được giá từ TikToday. Bạn vẫn có thể nhập tên ưu đãi.</p>}
        {suggestion && latestLink?.trim() === lookup?.url && <>
          <p>Gợi ý từ TikToday: {suggestion}</p>
          <Button htmlType="button" onClick={() => {
            autoTitle.current = suggestion;
            form.setFieldValue(titlePath, suggestion);
          }}>Dùng tên gợi ý</Button>
        </>}
        {!suggestion && state !== 'loading' && latestLink && tiktokProductId(latestLink.trim()) &&
          <Button htmlType="button" onClick={() => request(latestLink)}>Lấy gợi ý từ TikTok Shop</Button>}
      </div>
    </>}
  </>;
}

export function ReviewFields() {
  return (
    <>
      <Card title="Nguồn tham khảo">
        <p className="editor-hint">Thêm ít nhất một nguồn để xuất bản. Ghi rõ nguồn hỗ trợ thông tin nào trong bài.</p>
        <Form.List name={['review', 'sources']}>
          {(fields, { add, remove }) => (
            <>
              {fields.map(({ key, name }) => (
                <fieldset key={key} className="review-fieldset">
                  <legend>Nguồn {name + 1}</legend>
                  <div className="review-form-pair">
                    <Form.Item name={[name, 'title']} label="Tên nguồn" rules={titleRules}><Input maxLength={200} /></Form.Item>
                    <Form.Item name={[name, 'url']} label="Link nguồn" rules={linkRules}><Input maxLength={2000} inputMode="url" /></Form.Item>
                  </div>
                  <Form.Item name={[name, 'note']} label="Thông tin đã đối chiếu"><Input.TextArea rows={2} maxLength={500} /></Form.Item>
                  <Button size="small" danger icon={<DeleteOutlined />} onClick={() => remove(name)}>Gỡ nguồn</Button>
                </fieldset>
              ))}
              <Button icon={<PlusOutlined />} disabled={fields.length >= 20} onClick={() => add()}>Thêm nguồn</Button>
            </>
          )}
        </Form.List>
      </Card>
      <Card title="Voucher và link affiliate">
        <p className="editor-hint">Dán link do sàn cấp. Thêm hạn kết thúc để đưa ưu đãi lên trang Voucher trong thời gian hiệu lực.</p>
        <Form.List name={['review', 'offers']}>
          {(fields, { add, remove }) => (
            <>
              {fields.map(({ key, name }) => (
                <fieldset key={key} className="review-fieldset">
                  <legend>Link mua {name + 1}</legend>
                  <div className="review-form-pair">
                    <Form.Item name={[name, 'marketplace']} label="Sàn" rules={[{ required: true, message: 'Chọn sàn.' }]}>
                      <Select options={Object.entries(marketplaces).map(([value, label]) => ({ value, label }))} />
                    </Form.Item>
                    <Form.Item name={[name, 'title']} label="Tên ưu đãi hoặc link mua" rules={titleRules}><Input maxLength={200} /></Form.Item>
                  </div>
                  <OfferAffiliateField name={name} />
                  <div className="review-form-pair">
                    <Form.Item name={[name, 'code']} label="Mã voucher (nếu có)"><Input maxLength={80} /></Form.Item>
                    <Form.Item name={[name, 'sourceUrl']} label="Link nguồn ưu đãi" rules={optionalLinkRules}><Input maxLength={2000} inputMode="url" /></Form.Item>
                    <Form.Item name={[name, 'startsAt']} label="Bắt đầu" {...dateProps}><DatePicker showTime format="DD/MM/YYYY HH:mm" /></Form.Item>
                    <Form.Item name={[name, 'endsAt']} label="Kết thúc theo giờ thiết bị" {...dateProps}><DatePicker showTime format="DD/MM/YYYY HH:mm" /></Form.Item>
                  </div>
                  <Form.Item name={[name, 'terms']} label="Điều kiện áp dụng"><Input.TextArea rows={2} maxLength={500} /></Form.Item>
                  <Button size="small" danger icon={<DeleteOutlined />} onClick={() => remove(name)}>Gỡ link mua</Button>
                </fieldset>
              ))}
              <Button icon={<PlusOutlined />} disabled={fields.length >= 20} onClick={() => add({ marketplace: 'shopee' })}>Thêm link mua</Button>
            </>
          )}
        </Form.List>
      </Card>
    </>
  );
}
