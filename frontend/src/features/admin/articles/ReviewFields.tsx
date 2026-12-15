import { DeleteOutlined, PlusOutlined } from '@ant-design/icons';
import { Button, Card, DatePicker, Form, Input, Select } from 'antd';
import dayjs, { type Dayjs } from 'dayjs';
import { marketplaces } from '../../articles/types';

const linkRules = [{ required: true, whitespace: true, message: 'Vui lòng nhập đường dẫn.' },
  { pattern: /^https?:\/\/\S+$/i, message: 'Đường dẫn phải bắt đầu bằng https:// hoặc http://.' }];
const optionalLinkRules = linkRules.slice(1);
const titleRules = [{ required: true, whitespace: true, message: 'Vui lòng nhập tên.' }];
const dateProps = {
  getValueProps: (value?: string) => ({ value: value ? dayjs(value) : null }),
  normalize: (value: Dayjs | null) => value?.toISOString() ?? null,
};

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
                  <Form.Item name={[name, 'affiliateUrl']} label="Link affiliate" rules={linkRules}><Input maxLength={2000} inputMode="url" /></Form.Item>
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
