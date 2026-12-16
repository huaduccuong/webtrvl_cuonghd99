import { useEffect, useState } from 'react';
import { ArrowDownOutlined, ArrowLeftOutlined, ArrowUpOutlined, DeleteOutlined, EyeOutlined, PlusOutlined, SaveOutlined, SendOutlined } from '@ant-design/icons';
import { App, Button, Card, Checkbox, Dropdown, Form, Input, InputNumber, Modal, Popconfirm, Select, Space, Switch, Tag } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useLocation, useNavigate, useParams, useSearchParams } from 'react-router';
import { Can } from '../../../components/guards/Can';
import { PageIntro } from '../../../components/ui/PageIntro';
import { PageSpinner } from '../../../components/ui/PageSpinner';
import { QueryState } from '../../../components/ui/QueryState';
import { getErrorMessage } from '../../../utils/errors';
import { ARTICLE_STATUS } from '../../../utils/format';
import { useLocations } from '../../articles/api';
import { ArticleBody } from '../../articles/components/ArticleBody';
import { ReviewOffers, ReviewSources } from '../../articles/components/ReviewDetails';
import { StoryImage } from '../../articles/components/StoryImage';
import { isReviewSection, reviewSectionLabels, type BlockType, type ContentBlock, type ProductReview, type ReviewSection } from '../../articles/types';
import { P } from '../../auth/permissions';
import { adminArticlesApi, adminCategoriesApi, type ArticleEditItem, type ArticleSavePayload } from '../api';
import { StatusPill } from '../StatusPill';
import { ArticleTranslationPanel } from './ArticleTranslationPanel';
import { ReviewFields } from './ReviewFields';
import { ReviewImportDialog, type ImportedReview } from './ReviewImportDialog';
import { ArticleImageInput } from './ArticleImageInput';

const BLOCK_TYPES: { value: BlockType; label: string }[] = [
  { value: 'paragraph', label: 'Đoạn văn' },
  { value: 'heading', label: 'Tiêu đề mục' },
  { value: 'tip', label: 'Hộp mẹo' },
  { value: 'image', label: 'Ảnh' },
  { value: 'video', label: 'Video YouTube' },
  { value: 'affiliate', label: 'Link affiliate trong bài' },
];
const REVIEW_SECTIONS = Object.keys(reviewSectionLabels) as ReviewSection[];

const emptyBlock = (type: BlockType): ContentBlock => {
  switch (type) {
    case 'image':
      return { type, url: '', caption: '' };
    case 'video':
      return { type, youtubeId: '', caption: '' };
    case 'affiliate':
      return { type, url: '', text: '' };
    default:
      return { type, text: '' };
  }
};

interface FormValues {
  title: string;
  slug?: string;
  summary?: string;
  coverImageUrl?: string;
  categoryId?: number;
  isFeatured?: boolean;
  locationId?: number;
  latitude?: number | null;
  longitude?: number | null;
  changeNote?: string;
  isPublicNote: boolean;
  review?: ProductReview;
}

/** Tạo mới (/admin/bai-viet/moi) hoặc sửa bài (/admin/bai-viet/:id). */
export function ArticleEditorPage() {
  const { id } = useParams();
  if (!id || (id !== 'moi' && !/^[1-9]\d*$/.test(id))) return <QueryState empty="Không tìm thấy bài viết." />;
  return <ArticleEditor key={id} articleId={id === 'moi' ? undefined : Number(id)} />;
}

function ArticleEditor({ articleId }: { articleId?: number }) {
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const { state } = useLocation() as { state?: { tiktokProduct?: { title: string; link: string } } };
  const tiktokProduct = !articleId ? state?.tiktokProduct : undefined;
  const queryClient = useQueryClient();
  const { message } = App.useApp();
  const [form] = Form.useForm<FormValues>();
  const [blocks, setBlocks] = useState<ContentBlock[]>([emptyBlock('paragraph')]);
  const [rowVer, setRowVer] = useState<string>();
  const [status, setStatus] = useState(0);
  const [dirty, setDirty] = useState(false);
  const [preview, setPreview] = useState<FormValues | null>(null);
  const [importOpen, setImportOpen] = useState(false);
  const [uploadingImage, setUploadingImage] = useState(false);
  const cover = Form.useWatch('coverImageUrl', form);

  const categories = useQuery({ queryKey: ['admin', 'categories'], queryFn: adminCategoriesApi.list });
  const { data: article, isLoading, isError, refetch } = useQuery({
    queryKey: ['admin', 'article', articleId],
    queryFn: () => adminArticlesApi.get(articleId!),
    enabled: !!articleId,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
  });
  const isReview = !articleId || !!article?.review;
  const { data: locations } = useLocations(!!article && !isReview);
  const requestedCategory = Number(searchParams.get('categoryId'));

  useEffect(() => {
    if (articleId || form.getFieldValue('categoryId')) return;
    if (categories.data?.some((category) => category.id === requestedCategory && category.isActive && category.isReviewCategory))
      form.setFieldValue('categoryId', requestedCategory);
  }, [articleId, categories.data, form, requestedCategory]);

  // Đổ dữ liệu bài vào form khi tải xong
  useEffect(() => {
    if (!article) return;
    form.setFieldsValue({
      title: article.title,
      slug: article.slug,
      summary: article.summary ?? undefined,
      coverImageUrl: article.coverImageUrl ?? undefined,
      categoryId: article.categoryId ?? undefined,
      isFeatured: article.isFeatured,
      locationId: article.locationId ?? undefined,
      review: article.review ?? undefined,
      latitude: article.latitude,
      longitude: article.longitude,
      changeNote: undefined,
      isPublicNote: false,
    });
    setBlocks(article.content.length ? article.content : [emptyBlock('paragraph')]);
    setRowVer(article.rowVer);
    setStatus(article.status);
    setDirty(false);
  }, [article, form]);

  useEffect(() => {
    if (!dirty) return;
    const warn = (event: BeforeUnloadEvent) => {
      event.preventDefault();
      event.returnValue = '';
    };
    window.addEventListener('beforeunload', warn);
    return () => window.removeEventListener('beforeunload', warn);
  }, [dirty]);

  const save = useMutation({
    mutationFn: (payload: ArticleSavePayload) =>
      articleId ? adminArticlesApi.update(articleId, payload) : adminArticlesApi.create(payload),
    onSuccess: (result, payload) => {
      message.success('Đã lưu bài viết');
      setRowVer(result.rowVer);
      setBlocks(payload.content);
      setDirty(false);
      form.setFieldsValue({ slug: result.slug, changeNote: undefined, isPublicNote: false });
      if (article) {
        queryClient.setQueryData<ArticleEditItem>(['admin', 'article', articleId], {
          ...article, title: payload.title, slug: result.slug, summary: payload.summary ?? null,
          coverImageUrl: payload.coverImageUrl ?? null, content: payload.content, categoryId: payload.categoryId ?? (isReview ? null : article.categoryId),
          isFeatured: payload.isFeatured ?? article.isFeatured, locationId: payload.locationId ?? null, latitude: payload.latitude ?? null,
          review: payload.review ?? null,
          longitude: payload.longitude ?? null, version: result.version, rowVer: result.rowVer,
        });
      }
      queryClient.invalidateQueries({ queryKey: ['admin', 'articles'] });
      queryClient.invalidateQueries({ queryKey: ['articles'] });
      if (!articleId) navigate(`/admin/bai-viet/${result.id}`, { replace: true });
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  const changeStatus = useMutation({
    mutationFn: (next: number) => adminArticlesApi.setStatus(articleId!, next, rowVer!),
    onSuccess: (r) => {
      setStatus(r.status);
      setRowVer(r.rowVer);
      if (article) queryClient.setQueryData(['admin', 'article', articleId], { ...article, status: r.status, rowVer: r.rowVer });
      message.success(`Trạng thái mới: ${ARTICLE_STATUS[r.status]?.label}`);
      queryClient.invalidateQueries({ queryKey: ['articles'] });
      queryClient.invalidateQueries({ queryKey: ['admin', 'articles'] });
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  if (articleId && isLoading) return <PageSpinner />;
  if (articleId && (isError || !article)) return <QueryState error retry={() => void refetch()} />;

  const busy = save.isPending || changeStatus.isPending || uploadingImage;

  const onFinish = (values: FormValues) => {
    if (uploadingImage) return;
    const content = blocks.filter((b) =>
      b.type === 'image' ? b.url.trim() : b.type === 'video' ? b.youtubeId.trim()
        : b.type === 'affiliate' ? b.url.trim() || b.text.trim() : b.text.trim(),
    );
    save.mutate({
      ...values,
      review: isReview ? values.review : undefined,
      locationId: isReview ? null : values.locationId,
      content,
      rowVer,
    });
  };

  const importReview = ({ content, ...fields }: ImportedReview) => {
    form.setFieldsValue({
      title: fields.title, summary: fields.summary ?? '', coverImageUrl: fields.coverImageUrl ?? '',
      review: fields.review,
    });
    setBlocks(content);
    setDirty(true);
    setImportOpen(false);
  };

  const updateBlock = (index: number, next: ContentBlock) => {
    setDirty(true);
    setBlocks((bs) => bs.map((b, i) => (i === index ? next : b)));
  };
  const movableTogether = (first: ContentBlock, second: ContentBlock) => {
    if (!isReview) return true;
    const group = (type: BlockType) => ['image', 'video', 'affiliate'].includes(type) ? type : 'extra';
    return !isReviewSection(first.type) && !isReviewSection(second.type) && group(first.type) === group(second.type);
  };

  const moveBlock = (index: number, delta: number) => {
    setDirty(true);
    setBlocks((bs) => {
      let target = index + delta;
      while (target >= 0 && target < bs.length && !movableTogether(bs[index], bs[target])) target += delta;
      if (target < 0 || target >= bs.length) return bs;
      const copy = [...bs];
      [copy[index], copy[target]] = [copy[target], copy[index]];
      return copy;
    });
  };

  // Gom điểm đến theo vùng cho ô chọn khu vực
  const regions = (locations ?? []).filter((l) => l.type === 1);
  const locationOptions = regions.map((r) => ({
    label: r.name,
    options: (locations ?? []).filter((l) => l.parentId === r.id).map((l) => ({ value: l.id, label: l.name })),
  }));

  return (
    <div className="editor-page">
      <Link className="editor-back" to="/admin/bai-viet"><ArrowLeftOutlined /> Danh sách bài viết</Link>
      <PageIntro title={articleId ? 'Biên tập bài viết' : 'Viết bài review'}
        actions={<>
          {!articleId && <Button onClick={() => setImportOpen(true)} disabled={busy}>Nhập JSON</Button>}
          <Button icon={<EyeOutlined />} onClick={() => setPreview(form.getFieldsValue())}>Xem trước</Button>
          <Button type="primary" icon={<SaveOutlined />} onClick={() => form.submit()} loading={save.isPending} disabled={changeStatus.isPending || uploadingImage}>Lưu bài viết</Button>
        </>} />
      <Form<FormValues> form={form} layout="vertical" onFinish={onFinish} onValuesChange={() => setDirty(true)}
        initialValues={{
          isPublicNote: false, isFeatured: false, title: tiktokProduct?.title,
          review: articleId ? undefined : {
            productName: tiktokProduct?.title,
            sources: tiktokProduct ? [{ title: 'Trang sản phẩm TikTok Shop', url: tiktokProduct.link }] : [],
            offers: [],
          },
        }} disabled={busy} className="editor-grid">
        <div className="editor-main">
        <Card title="Thông tin chung">
          {isReview && <Form.Item name={['review', 'productName']} label="Tên sản phẩm" rules={[{ required: true, whitespace: true, message: 'Vui lòng nhập tên sản phẩm.' }]}>
            <Input maxLength={200} />
          </Form.Item>}
          <Form.Item name="title" label="Tiêu đề" rules={[{ required: true, min: 5, max: 300, message: 'Tiêu đề từ 5 đến 300 ký tự' }]}>
            <Input size="large" />
          </Form.Item>
          <Form.Item name="slug" label="Đường dẫn" extra="Để trống để tạo từ tiêu đề.">
            <Input maxLength={200} prefix={<span className="text-slate-400">/bai-viet/</span>} />
          </Form.Item>
          <Form.Item name="summary" label="Tóm tắt">
            <Input.TextArea autoSize={{ minRows: 2, maxRows: 4 }} maxLength={1000} showCount />
          </Form.Item>
        </Card>

        {isReview && <Card title="Nội dung đánh giá">
          {REVIEW_SECTIONS.map((type) => {
            const section = blocks.find((block) => block.type === type);
            return (
              <Form.Item key={type} label={reviewSectionLabels[type]} htmlFor={`review-section-${type}`}>
                <Input.TextArea id={`review-section-${type}`} autoSize={{ minRows: 2, maxRows: 8 }}
                  value={section && 'text' in section ? section.text : ''}
                  onChange={(event) => {
                    const text = event.target.value;
                    setDirty(true);
                    setBlocks((current) => [...current.filter((block) => block.type !== type), { type, text }]);
                  }} />
              </Form.Item>
            );
          })}
        </Card>}

        <Card
          title={isReview ? 'Ảnh, video, link mua và mục bổ sung' : 'Nội dung'}
          extra={
            <Dropdown
              menu={{
                items: BLOCK_TYPES.map((t) => ({ key: t.value, label: t.label })),
                onClick: ({ key }) => { setDirty(true); setBlocks((bs) => [...bs, emptyBlock(key as BlockType)]); },
              }}
            >
              <Button icon={<PlusOutlined />}>Thêm khối</Button>
            </Dropdown>
          }
        >
          <div className="space-y-3">
            {blocks.map((block, i) => !isReviewSection(block.type) && (
              <div key={i} className="editor-block">
                <div className="mb-2 flex items-center justify-between">
                  <Tag>{BLOCK_TYPES.find((t) => t.value === block.type)?.label}</Tag>
                  <Space size={4}>
                    <Button size="small" icon={<ArrowUpOutlined />} aria-label="Đưa khối lên" disabled={busy || !blocks.slice(0, i).some((candidate) => movableTogether(block, candidate))} onClick={() => moveBlock(i, -1)} />
                    <Button size="small" icon={<ArrowDownOutlined />} aria-label="Đưa khối xuống" disabled={busy || !blocks.slice(i + 1).some((candidate) => movableTogether(block, candidate))} onClick={() => moveBlock(i, 1)} />
                    <Button size="small" danger icon={<DeleteOutlined />} aria-label="Xóa khối" disabled={busy} onClick={() => { setDirty(true); setBlocks((bs) => bs.filter((_, j) => j !== i)); }} />
                  </Space>
                </div>
                <BlockEditor block={block} onChange={(b) => updateBlock(i, b)} onUploading={setUploadingImage} disabled={busy} />
              </div>
            ))}
          </div>
        </Card>

        {isReview && <ReviewFields />}
        <Card title="Nhật ký thay đổi">
          <Form.Item name="changeNote" label="Ghi chú thay đổi">
            <Input maxLength={500} />
          </Form.Item>
          <Form.Item name="isPublicNote" valuePropName="checked">
            <Checkbox>Hiện ghi chú này trong "Nhật ký cập nhật" cho người đọc</Checkbox>
          </Form.Item>
        </Card>
        </div>

        <aside className="editor-side">
          <Card title="Xuất bản" extra={<StatusPill status={status} />}>
            {articleId && rowVer ? (
              <Can perm={P.ArticlePublish}>
                <Space wrap>
                  {status !== 1 && <Popconfirm title="Xuất bản bài viết này?" okText="Xuất bản" cancelText="Hủy" disabled={dirty || busy}
                    onConfirm={() => changeStatus.mutate(1)}><Button type="primary" disabled={dirty || busy} icon={<SendOutlined />}>Xuất bản</Button></Popconfirm>}
                  {status !== 0 && <Popconfirm title="Chuyển bài viết về nháp?" okText="Chuyển về nháp" cancelText="Hủy" disabled={dirty || busy}
                    onConfirm={() => changeStatus.mutate(0)}><Button disabled={dirty || busy}>Về nháp</Button></Popconfirm>}
                  {status === 1 && <Popconfirm title="Lưu trữ bài viết này?" okText="Lưu trữ" cancelText="Hủy" disabled={dirty || busy}
                    onConfirm={() => changeStatus.mutate(2)}><Button disabled={dirty || busy}>Lưu trữ</Button></Popconfirm>}
                </Space>
                {dirty && <p className="editor-hint">Lưu thay đổi trước khi đổi trạng thái.</p>}
              </Can>
            ) : <p className="editor-hint">Lưu bản nháp trước khi xuất bản.</p>}
            {status === 1 && article && <Link className="editor-public-link" to={`/bai-viet/${article.slug}`} target="_blank" rel="noreferrer">Mở bài trên trang đọc <EyeOutlined /></Link>}
          </Card>
          <Card title="Phân loại">
            <Form.Item name="categoryId" label="Chuyên mục">
              <Select options={(categories.data ?? []).filter((category) =>
                category.id === article?.categoryId || category.isReviewCategory === isReview,
              ).map((category) => ({ value: category.id, label: category.name }))}
                placeholder="Chọn chuyên mục" loading={categories.isPending} allowClear={isReview} />
            </Form.Item>
            <Form.Item name="isFeatured" label="Đưa vào mục nổi bật" valuePropName="checked"><Switch /></Form.Item>
            {!isReview && <>
              <Form.Item name="locationId" label="Khu vực" rules={[{ required: true, message: 'Vui lòng chọn khu vực' }]}>
                <Select options={locationOptions} placeholder="Chọn điểm đến" showSearch optionFilterProp="label" />
              </Form.Item>
              <div className="editor-coordinates">
                <Form.Item name="latitude" label="Vĩ độ"><InputNumber min={-90} max={90} step={0.0001} /></Form.Item>
                <Form.Item name="longitude" label="Kinh độ"><InputNumber min={-180} max={180} step={0.0001} /></Form.Item>
              </div>
            </>}
          </Card>
          <Card title="Ảnh bìa">
            <StoryImage src={cover} className="editor-cover" />
            <Form.Item name="coverImageUrl" label="Đường dẫn ảnh">
              <ArticleImageInput onUploading={setUploadingImage} disabled={busy} />
            </Form.Item>
          </Card>
          {article && <ArticleTranslationPanel article={article} originalDirty={dirty} />}
        </aside>
      </Form>
      <Modal title="Xem trước bài viết" open={!!preview} onCancel={() => setPreview(null)} width={860} footer={null}
        styles={{ body: { maxHeight: '75vh', overflowY: 'auto' } }}>
        {preview && <article className="preview-article">
          <h2>{preview.title?.trim() || 'Bài viết chưa có tiêu đề'}</h2>
          {preview.summary && <p className="reading-summary">{preview.summary}</p>}
          {preview.coverImageUrl && <StoryImage src={preview.coverImageUrl} className="editor-cover" />}
          <ArticleBody blocks={isReview ? [
            ...REVIEW_SECTIONS.flatMap((type) => blocks.filter((block) => block.type === type && block.text.trim())),
            ...blocks.filter((block) => !isReviewSection(block.type) && !['image', 'video', 'affiliate'].includes(block.type)),
            ...['image', 'video', 'affiliate'].flatMap((type) => blocks.filter((block) => block.type === type)),
          ] : blocks} />
          {preview.review && <>
            <ReviewOffers offers={preview.review.offers ?? []} />
            <ReviewSources sources={preview.review.sources ?? []} />
          </>}
        </article>}
      </Modal>
      {importOpen && <ReviewImportDialog close={() => setImportOpen(false)} apply={importReview} />}
    </div>
  );
}

function BlockEditor({ block, onChange, onUploading, disabled }: {
  block: ContentBlock;
  onChange: (block: ContentBlock) => void;
  onUploading: (uploading: boolean) => void;
  disabled: boolean;
}) {
  switch (block.type) {
    case 'affiliate':
      return (
        <Space orientation="vertical" className="w-full">
          <Input aria-label="Nhãn nút mua" placeholder="Ví dụ: Xem giá trên Shopee" maxLength={160}
            value={block.text} onChange={(e) => onChange({ ...block, text: e.target.value })} />
          <Input aria-label="Địa chỉ link affiliate" placeholder="https://…" maxLength={2000}
            value={block.url} onChange={(e) => onChange({ ...block, url: e.target.value })} />
        </Space>
      );
    case 'image':
      return (
        <Space orientation="vertical" className="w-full">
          <ArticleImageInput value={block.url} onChange={(url) => onChange({ ...block, url })} onUploading={onUploading} disabled={disabled} />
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
