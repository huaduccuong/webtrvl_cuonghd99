import { useEffect, useState } from 'react';
import { ArrowDownOutlined, ArrowUpOutlined, DeleteOutlined, PlusOutlined } from '@ant-design/icons';
import { App, Button, Card, Checkbox, Dropdown, Form, Input, InputNumber, Select, Space, Tag } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useNavigate, useParams } from 'react-router';
import { Can } from '../../../components/guards/Can';
import { PageSpinner } from '../../../components/ui/PageSpinner';
import { getErrorMessage } from '../../../utils/errors';
import { ARTICLE_STATUS } from '../../../utils/format';
import { useLocations } from '../../articles/api';
import type { BlockType, ContentBlock } from '../../articles/types';
import { P } from '../../auth/permissions';
import { adminArticlesApi, type ArticleSavePayload } from '../api';

const BLOCK_TYPES: { value: BlockType; label: string }[] = [
  { value: 'paragraph', label: 'Đoạn văn' },
  { value: 'heading', label: 'Tiêu đề mục' },
  { value: 'tip', label: 'Hộp mẹo' },
  { value: 'image', label: 'Ảnh' },
  { value: 'video', label: 'Video YouTube' },
];

const emptyBlock = (type: BlockType): ContentBlock => {
  switch (type) {
    case 'image':
      return { type, url: '', caption: '' };
    case 'video':
      return { type, youtubeId: '', caption: '' };
    default:
      return { type, text: '' };
  }
};

interface FormValues {
  title: string;
  slug?: string;
  summary?: string;
  coverImageUrl?: string;
  locationId?: number;
  latitude?: number | null;
  longitude?: number | null;
  changeNote?: string;
  isPublicNote: boolean;
}

/** Tạo mới (/admin/bai-viet/moi) hoặc sửa bài (/admin/bai-viet/:id). */
export function ArticleEditorPage() {
  const { id } = useParams();
  const articleId = id && id !== 'moi' ? Number(id) : undefined;
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { message } = App.useApp();
  const [form] = Form.useForm<FormValues>();
  const [blocks, setBlocks] = useState<ContentBlock[]>([emptyBlock('paragraph')]);
  const [rowVer, setRowVer] = useState<string>();
  const [status, setStatus] = useState(0);

  const { data: locations } = useLocations();
  const { data: article, isLoading } = useQuery({
    queryKey: ['admin', 'article', articleId],
    queryFn: () => adminArticlesApi.get(articleId!),
    enabled: !!articleId,
  });

  // Đổ dữ liệu bài vào form khi tải xong
  useEffect(() => {
    if (!article) return;
    form.setFieldsValue({
      title: article.title,
      slug: article.slug,
      summary: article.summary ?? undefined,
      coverImageUrl: article.coverImageUrl ?? undefined,
      locationId: article.locationId,
      latitude: article.latitude,
      longitude: article.longitude,
      changeNote: undefined,
      isPublicNote: false,
    });
    setBlocks(article.content.length ? article.content : [emptyBlock('paragraph')]);
    setRowVer(article.rowVer);
    setStatus(article.status);
  }, [article, form]);

  const save = useMutation({
    mutationFn: (payload: ArticleSavePayload) =>
      articleId ? adminArticlesApi.update(articleId, payload) : adminArticlesApi.create(payload),
    onSuccess: (result) => {
      message.success('Đã lưu bài viết');
      setRowVer(result.rowVer);
      form.setFieldsValue({ slug: result.slug, changeNote: undefined, isPublicNote: false });
      queryClient.invalidateQueries({ queryKey: ['admin', 'articles'] });
      queryClient.invalidateQueries({ queryKey: ['articles'] });
      if (!articleId) navigate(`/admin/bai-viet/${result.id}`, { replace: true });
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  const changeStatus = useMutation({
    mutationFn: (next: number) => adminArticlesApi.setStatus(articleId!, next),
    onSuccess: (r) => {
      setStatus(r.status);
      setRowVer(r.rowVer);
      message.success(r.status === 1 ? 'Đã xuất bản' : 'Đã chuyển về nháp');
      queryClient.invalidateQueries({ queryKey: ['articles'] });
      queryClient.invalidateQueries({ queryKey: ['admin', 'articles'] });
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  if (articleId && isLoading) return <PageSpinner />;

  const onFinish = (values: FormValues) => {
    const content = blocks.filter((b) =>
      b.type === 'image' ? b.url.trim() : b.type === 'video' ? b.youtubeId.trim() : b.text.trim(),
    );
    save.mutate({
      ...values,
      locationId: values.locationId!,
      content,
      rowVer,
    });
  };

  const updateBlock = (index: number, next: ContentBlock) => setBlocks((bs) => bs.map((b, i) => (i === index ? next : b)));
  const moveBlock = (index: number, delta: number) =>
    setBlocks((bs) => {
      const target = index + delta;
      if (target < 0 || target >= bs.length) return bs;
      const copy = [...bs];
      [copy[index], copy[target]] = [copy[target], copy[index]];
      return copy;
    });

  // Gom điểm đến theo vùng cho ô chọn khu vực
  const regions = (locations ?? []).filter((l) => l.type === 1);
  const locationOptions = regions.map((r) => ({
    label: r.name,
    options: (locations ?? []).filter((l) => l.parentId === r.id).map((l) => ({ value: l.id, label: l.name })),
  }));

  return (
    <div className="mx-auto max-w-4xl space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <Space>
          <Link to="/admin/bai-viet">← Danh sách</Link>
          <h1 className="text-2xl font-bold">{articleId ? 'Sửa bài viết' : 'Viết bài mới'}</h1>
          {articleId && <Tag color={ARTICLE_STATUS[status]?.color}>{ARTICLE_STATUS[status]?.label}</Tag>}
        </Space>

        {articleId && (
          <Can perm={P.ArticlePublish}>
            {status === 1 ? (
              <Button onClick={() => changeStatus.mutate(0)} loading={changeStatus.isPending}>
                Gỡ xuống nháp
              </Button>
            ) : (
              <Button type="primary" ghost onClick={() => changeStatus.mutate(1)} loading={changeStatus.isPending}>
                Xuất bản
              </Button>
            )}
          </Can>
        )}
      </div>

      <Form<FormValues> form={form} layout="vertical" onFinish={onFinish} initialValues={{ isPublicNote: false }}>
        <Card title="Thông tin chung" className="mb-4">
          <Form.Item name="title" label="Tiêu đề" rules={[{ required: true, min: 5, max: 300, message: 'Tiêu đề từ 5 đến 300 ký tự' }]}>
            <Input size="large" />
          </Form.Item>
          <Form.Item name="slug" label="Đường dẫn (slug)" extra="Để trống thì tự tạo từ tiêu đề">
            <Input prefix={<span className="text-slate-400">/bai-viet/</span>} />
          </Form.Item>
          <Form.Item name="summary" label="Tóm tắt">
            <Input.TextArea autoSize={{ minRows: 2, maxRows: 4 }} maxLength={1000} showCount />
          </Form.Item>
          <Form.Item name="coverImageUrl" label="Ảnh bìa (URL)">
            <Input placeholder="https://..." />
          </Form.Item>
          <Space wrap align="start">
            <Form.Item name="locationId" label="Khu vực" rules={[{ required: true, message: 'Vui lòng chọn khu vực' }]}>
              <Select className="!w-60" options={locationOptions} placeholder="Chọn điểm đến" showSearch optionFilterProp="label" />
            </Form.Item>
            <Form.Item name="latitude" label="Vĩ độ">
              <InputNumber className="!w-40" min={-90} max={90} step={0.0001} />
            </Form.Item>
            <Form.Item name="longitude" label="Kinh độ">
              <InputNumber className="!w-40" min={-180} max={180} step={0.0001} />
            </Form.Item>
          </Space>
        </Card>

        <Card
          title="Nội dung"
          className="mb-4"
          extra={
            <Dropdown
              menu={{
                items: BLOCK_TYPES.map((t) => ({ key: t.value, label: t.label })),
                onClick: ({ key }) => setBlocks((bs) => [...bs, emptyBlock(key as BlockType)]),
              }}
            >
              <Button icon={<PlusOutlined />}>Thêm khối</Button>
            </Dropdown>
          }
        >
          <div className="space-y-3">
            {blocks.map((block, i) => (
              <div key={i} className="rounded-lg border border-slate-200 p-3">
                <div className="mb-2 flex items-center justify-between">
                  <Tag>{BLOCK_TYPES.find((t) => t.value === block.type)?.label}</Tag>
                  <Space size={4}>
                    <Button size="small" icon={<ArrowUpOutlined />} onClick={() => moveBlock(i, -1)} />
                    <Button size="small" icon={<ArrowDownOutlined />} onClick={() => moveBlock(i, 1)} />
                    <Button size="small" danger icon={<DeleteOutlined />} onClick={() => setBlocks((bs) => bs.filter((_, j) => j !== i))} />
                  </Space>
                </div>
                <BlockEditor block={block} onChange={(b) => updateBlock(i, b)} />
              </div>
            ))}
          </div>
        </Card>

        <Card title="Lưu thay đổi">
          <Form.Item name="changeNote" label="Ghi chú thay đổi" extra="Ví dụ: Cập nhật giá vé tham quan năm 2027">
            <Input maxLength={500} />
          </Form.Item>
          <Form.Item name="isPublicNote" valuePropName="checked">
            <Checkbox>Hiện ghi chú này trong "Nhật ký cập nhật" cho người đọc</Checkbox>
          </Form.Item>
          <Button type="primary" htmlType="submit" size="large" loading={save.isPending}>
            Lưu bài viết
          </Button>
        </Card>
      </Form>
    </div>
  );
}

function BlockEditor({ block, onChange }: { block: ContentBlock; onChange: (b: ContentBlock) => void }) {
  switch (block.type) {
    case 'image':
      return (
        <Space orientation="vertical" className="w-full">
          <Input placeholder="URL ảnh" value={block.url} onChange={(e) => onChange({ ...block, url: e.target.value })} />
          <Input placeholder="Chú thích" value={block.caption} onChange={(e) => onChange({ ...block, caption: e.target.value })} />
        </Space>
      );
    case 'video':
      return (
        <Space orientation="vertical" className="w-full">
          <Input
            placeholder="Mã video YouTube (phần sau v= trong link)"
            value={block.youtubeId}
            onChange={(e) => onChange({ ...block, youtubeId: e.target.value })}
          />
          <Input placeholder="Chú thích" value={block.caption} onChange={(e) => onChange({ ...block, caption: e.target.value })} />
        </Space>
      );
    default:
      return (
        <Input.TextArea
          value={block.text}
          onChange={(e) => onChange({ ...block, text: e.target.value })}
          autoSize={{ minRows: block.type === 'heading' ? 1 : 3 }}
          placeholder={block.type === 'heading' ? 'Tiêu đề mục' : 'Nội dung'}
        />
      );
  }
}
