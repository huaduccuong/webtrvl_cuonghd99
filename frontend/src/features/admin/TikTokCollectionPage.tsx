import { isAxiosError } from 'axios';
import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Alert, App, Button, Card, Form, Input, InputNumber, Modal, Popconfirm, Select, Spin, Tabs } from 'antd';
import { useNavigate, useSearchParams } from 'react-router';
import { http } from '../../api/http';
import { getErrorMessage } from '../../utils/errors';
import { P } from '../auth/permissions';
import { useAuth } from '../auth/useAuth';
import { adminCategoriesApi } from './api';
import { tiktokCategoryLabel } from './tiktokCategoryLabels';
import './tiktok-collection.css';

type Product = {
  id?: string;
  title: string;
  link: string;
  shop?: string;
  minPrice?: number | null;
  maxPrice?: number | null;
  sold?: number | null;
  monthlySales?: boolean | null;
  inStock?: boolean | null;
  rating?: number | null;
  reviewCount?: number | null;
  model?: string;
  seenAt?: string;
  imageUrl?: string;
};
type TikTokCategory = { id: string; parentId?: string; name: string };
type SearchParams = { keyword?: string; tiktokCategoryId?: string; cheapest: boolean; includeDetails: boolean; cursor?: string };
type SearchResult = { products: Product[]; cursor?: string; ratingsIncomplete?: boolean };
type Sort = 'sold' | 'price' | 'rating';
type TikTokConnection = { configured: boolean; connected: boolean; tikTodayConfigured?: boolean };

const endpoint = '/admin/tiktok-products';
const connectionResults = new Map([
  ['expired', 'Phiên ủy quyền đã hết hạn. Bấm Kết nối TikTok Shop để bắt đầu lại.'],
  ['cancelled', 'Phiên ủy quyền đã dừng trước khi TikTok cấp mã.'],
  ['not-configured', 'Máy chủ chưa có App Key và App Secret của TikTok Shop.'],
  ['missing-scope', 'Tài khoản chưa cấp quyền Read Creator Affiliate Collaborations. Kiểm tra Manage scope rồi kết nối lại.'],
  ['provider-error', 'TikTok chưa cấp token nhà sáng tạo. Kiểm tra trạng thái app và tài khoản đã dùng để ủy quyền.'],
]);
const money = new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' });
const number = new Intl.NumberFormat('vi-VN');
const collectionKey = (categoryId?: number) => ['admin', 'tiktok-products', categoryId];

function validLink(value: string) {
  try {
    const url = new URL(value);
    return url.protocol === 'https:' && !url.port && !url.username && !url.password &&
      /(^|\.)(tiktok\.com|tiktokshop\.com)$/.test(url.hostname);
  } catch {
    return false;
  }
}

function catalogError(error: unknown) {
  return isAxiosError<{ detail?: string }>(error)
    ? error.response?.data?.detail || getErrorMessage(error)
    : getErrorMessage(error);
}

function priceLabel(product: Product) {
  if (product.minPrice == null) return 'Chưa có giá';
  const minimum = money.format(product.minPrice);
  return product.maxPrice != null && product.maxPrice > product.minPrice
    ? minimum + ' – ' + money.format(product.maxPrice) : minimum;
}

function tiktokCategoryOptions(categories: TikTokCategory[]) {
  const byId = new Map(categories.map((category) => [category.id, category]));
  return categories.map((category) => {
    const path = [category.name];
    const visited = new Set([category.id]);
    let parent = category.parentId ? byId.get(category.parentId) : undefined;
    while (parent && !visited.has(parent.id)) {
      visited.add(parent.id);
      path.unshift(parent.name);
      parent = parent.parentId ? byId.get(parent.parentId) : undefined;
    }
    return { value: category.id, label: path.map(tiktokCategoryLabel).join(' / '),
      originalLabel: path.join(' / ') };
  }).sort((a, b) => a.label.localeCompare(b.label, 'vi'));
}

export function TikTokCollectionPage() {
  const { message } = App.useApp();
  const navigate = useNavigate();
  const { hasPermission } = useAuth();
  const [params, setParams] = useSearchParams();
  const authorizationResult = params.get('tiktok');
  const authorizationIssue = authorizationResult ? connectionResults.get(authorizationResult) : undefined;
  const queryClient = useQueryClient();
  const [categoryId, setCategoryId] = useState<number>();
  const [keyword, setKeyword] = useState('');
  const [tiktokCategoryId, setTikTokCategoryId] = useState<string>();
  const [sort, setSort] = useState<Sort>('sold');
  const [maxPrice, setMaxPrice] = useState<number | null>(null);
  const [minSold, setMinSold] = useState<number | null>(null);
  const [minRating, setMinRating] = useState<number | null>(null);
  const [minReviews, setMinReviews] = useState<number | null>(null);
  const [available, setAvailable] = useState(false);
  const [model, setModel] = useState('');
  const [shop, setShop] = useState('');
  const [tab, setTab] = useState('saved');
  const [results, setResults] = useState<Product[]>([]);
  const [cursor, setCursor] = useState<string>();
  const [ratingsIncomplete, setRatingsIncomplete] = useState(false);
  const [activeSearch, setActiveSearch] = useState<SearchParams>();
  const [editing, setEditing] = useState<Product>();
  const [form] = Form.useForm<Product>();

  const categories = useQuery({ queryKey: ['admin', 'categories'], queryFn: adminCategoriesApi.list });
  const connection = useQuery({
    queryKey: ['admin', 'tiktok-creator-connection'],
    queryFn: () => http.get<TikTokConnection>(endpoint + '/connection').then((response) => response.data),
    retry: false,
  });
  const authorize = useMutation({
    mutationFn: () => http.post<{ url: string }>(endpoint + '/connection').then((response) => response.data),
    onSuccess: ({ url }) => window.location.assign(url),
    onError: (error) => message.error(catalogError(error)),
  });
  const tiktokCategories = useQuery({
    queryKey: ['admin', 'tiktok-shop-categories'],
    queryFn: () => http.get<TikTokCategory[]>(endpoint + '/categories').then((response) => response.data),
    staleTime: 15 * 60 * 1000,
    retry: false,
  });
  const collection = useQuery({
    queryKey: collectionKey(categoryId),
    queryFn: () => http.get<Product[]>(endpoint, { params: { categoryId } }).then((response) => response.data),
    enabled: categoryId !== undefined,
  });
  const search = useMutation({
    mutationFn: (params: SearchParams) =>
      http.get<SearchResult>(endpoint + '/search', { params }).then((response) => response.data),
    onSuccess: (data, params) => {
      setCursor(data.cursor === params.cursor ? undefined : data.cursor);
      setRatingsIncomplete((previous) => !!data.ratingsIncomplete || (!!params.cursor && previous));
      setResults((previous) => Array.from(new Map(
        (params.cursor ? [...previous, ...data.products] : data.products).map((product) => [product.id, product]),
      ).values()));
    },
  });
  const changes = useMutation({
    mutationFn: (change: { categoryId: number; product: Product; remove?: boolean }): Promise<void> => (change.remove
      ? http.delete(endpoint, { params: { categoryId: change.categoryId, id: change.product.id } })
      : http.put(endpoint, change.product, { params: { categoryId: change.categoryId } })).then(() => undefined),
    onSuccess: async (_, change) => {
      await queryClient.invalidateQueries({ queryKey: collectionKey(change.categoryId) });
      setEditing(undefined);
      message.success(change.remove ? 'Đã bỏ sản phẩm khỏi bộ sưu tập.' : 'Đã lưu sản phẩm.');
    },
    onError: (error) => message.error(catalogError(error)),
  });

  const categoryOptions = tiktokCategoryOptions(tiktokCategories.data ?? []);
  const categoryCode = tiktokCategoryId?.trim();
  const validCategoryCode = !categoryCode || /^[0-9]{1,32}$/.test(categoryCode);
  const canSearch = validCategoryCode && Boolean(categoryCode || keyword.trim());
  const saved = collection.data ?? [];
  const savedById = new Map(saved.map((product) => [product.id, product]));
  const candidates = (tab === 'saved' ? saved : results.map((product) => {
    const existing = savedById.get(product.id);
    return existing ? { ...product, rating: product.rating ?? existing.rating,
      reviewCount: product.reviewCount ?? existing.reviewCount, model: existing.model } : product;
  })).filter((product) =>
    (maxPrice == null || (product.minPrice != null && product.minPrice <= maxPrice)) &&
    (minSold == null || (product.sold != null && product.sold >= minSold)) &&
    (minRating == null || (product.rating != null && product.rating >= minRating)) &&
    (minReviews == null || (product.reviewCount != null && product.reviewCount >= minReviews)) &&
    (!available || product.inStock === true) &&
    (!shop.trim() || (product.shop ?? '').toLocaleLowerCase('vi').includes(shop.trim().toLocaleLowerCase('vi'))) &&
    (!model.trim() || (product.model ?? '').toLocaleLowerCase('vi').includes(model.trim().toLocaleLowerCase('vi'))),
  ).sort((a, b) => {
    if (sort === 'price') return (a.minPrice ?? Infinity) - (b.minPrice ?? Infinity) ||
      (b.sold ?? -1) - (a.sold ?? -1);
    if (sort === 'rating') return (b.rating ?? -1) - (a.rating ?? -1) ||
      (b.reviewCount ?? -1) - (a.reviewCount ?? -1);
    return (b.sold ?? -1) - (a.sold ?? -1) || (a.minPrice ?? Infinity) - (b.minPrice ?? Infinity);
  });

  function beginSearch() {
    if (!canSearch) return;
    const params = { keyword: keyword.trim() || undefined, tiktokCategoryId: categoryCode || undefined,
      cheapest: sort === 'price', includeDetails: sort === 'rating' || minRating != null || minReviews != null };
    setActiveSearch(params);
    setResults([]);
    setCursor(undefined);
    setRatingsIncomplete(false);
    setTab('search');
    search.mutate(params);
  }

  function edit(product: Product) {
    form.resetFields();
    form.setFieldsValue(product);
    setEditing(product);
  }

  return (
    <section className="tiktok-collection">
      <h1>Bộ sưu tập TikTok Shop</h1>
      <p>Tìm sản phẩm TikTok Shop Việt Nam và lưu theo chuyên mục review.</p>
      {connection.data?.tikTodayConfigured && <p>Nguồn sản phẩm TikTok Shop Việt Nam qua TikToday</p>}
      {connection.isSuccess && !connection.data.tikTodayConfigured && <div className="tiktok-connection">
        <span>{connection.data.connected ? 'Đã kết nối tài khoản nhà sáng tạo TikTok Shop' :
          connection.data.configured ? 'Chưa kết nối tài khoản nhà sáng tạo TikTok Shop' :
            'Chưa cấu hình App Key và App Secret trên máy chủ'}</span>
        {connection.data.configured && hasPermission(P.UserManage) &&
          <Button loading={authorize.isPending} onClick={() => authorize.mutate()}>
            {connection.data.connected ? 'Kết nối lại' : 'Kết nối TikTok Shop'}
          </Button>}
      </div>}
      {connection.isError && <Alert type="warning" title={catalogError(connection.error)} />}
      {!connection.data?.tikTodayConfigured &&
        (authorizationIssue || (authorizationResult === 'connected' && connection.data?.connected)) &&
        <Alert type={authorizationIssue ? 'warning' : 'success'} closable
          onClose={() => setParams((current) => { current.delete('tiktok'); return current; }, { replace: true })}
          title={authorizationIssue ?? 'Đã cấp quyền đọc sản phẩm affiliate cho Dấu Chân.'} />}
      <Card>
        <div className="tiktok-fields">
          <label>Chuyên mục lưu trên Dấu Chân
            <Select aria-label="Chuyên mục lưu trên Dấu Chân" placeholder="Chọn chuyên mục" value={categoryId}
              loading={categories.isPending} disabled={changes.isPending || !!editing}
              onChange={setCategoryId} options={(categories.data ?? [])
                .filter((category) => category.isActive && category.isReviewCategory)
                .map((category) => ({ value: category.id, label: category.name }))} />
          </label>
          <label>Ngành hàng TikTok Shop
            {tiktokCategories.isError || (tiktokCategories.isSuccess && categoryOptions.length === 0)
              ? <Input value={tiktokCategoryId ?? ''} onChange={(event) => setTikTokCategoryId(event.target.value)}
                  placeholder="Nhập mã ngành hàng TikTok" maxLength={32} inputMode="numeric"
                  status={validCategoryCode ? undefined : 'error'} />
              : <Select aria-label="Ngành hàng TikTok Shop" placeholder="Chọn ngành hàng của TikTok Shop"
                  loading={tiktokCategories.isPending} options={categoryOptions} showSearch={{
                    filterOption: (input, option) => {
                      const query = input.trim().toLocaleLowerCase('vi');
                      return [option?.label, option?.originalLabel].some((label) =>
                        label?.toLocaleLowerCase('vi').includes(query));
                    },
                  }}
                  allowClear value={tiktokCategoryId} onChange={setTikTokCategoryId} />}
          </label>
          <label>Từ khóa
            <Input placeholder="Ví dụ bình giữ nhiệt 750 ml" value={keyword} maxLength={150}
              onChange={(event) => setKeyword(event.target.value)}
              onPressEnter={() => { if (!search.isPending) beginSearch(); }} />
          </label>
          <label>Ưu tiên
            <Select aria-label="Ưu tiên" value={sort} onChange={setSort} options={[
              { value: 'sold', label: 'Bán chạy' }, { value: 'price', label: 'Giá thấp' },
              { value: 'rating', label: 'Đánh giá tốt' },
            ]} />
          </label>
          <label>Giá tối đa (₫)
            <InputNumber min={0} value={maxPrice} onChange={setMaxPrice} />
          </label>
          <label>Lượt bán tối thiểu
            <InputNumber min={0} precision={0} value={minSold} onChange={setMinSold} />
          </label>
          <label>Điểm sao tối thiểu
            <InputNumber min={0} max={5} step={0.1} value={minRating} onChange={setMinRating} />
          </label>
          <label>Số đánh giá tối thiểu
            <InputNumber min={0} precision={0} value={minReviews} onChange={setMinReviews} />
          </label>
          <label>Gian hàng
            <Input value={shop} onChange={(event) => setShop(event.target.value)} />
          </label>
          <label>Model / biến thể đã đối chiếu
            <Input value={model} onChange={(event) => setModel(event.target.value)}
              placeholder="Ví dụ ABC750 · xanh · 750 ml" />
          </label>
          <label className="tiktok-check">
            <input type="checkbox" checked={available} onChange={(event) => setAvailable(event.target.checked)} />
            Chỉ hiện sản phẩm xác nhận còn hàng
          </label>
        </div>
        <div className="tiktok-actions">
          <Button type="primary" loading={search.isPending} disabled={!canSearch} onClick={beginSearch}>Tìm sản phẩm</Button>
          <Button disabled={!categoryId} onClick={() => edit({ title: '', link: '' })}>Thêm bằng link</Button>
        </div>
      </Card>
      {tiktokCategories.isError && <Alert type="warning" title={catalogError(tiktokCategories.error)}
        action={<Button onClick={() => tiktokCategories.refetch()}>Thử lại</Button>} />}
      {categories.isError && <Alert type="error" title={getErrorMessage(categories.error)} />}
      <Tabs activeKey={tab} onChange={setTab} items={[
        { key: 'saved', label: 'Đã lưu' }, { key: 'search', label: 'Kết quả tìm kiếm' },
      ]} />
      {tab === 'saved' && collection.isError && <Alert type="error" title={getErrorMessage(collection.error)} />}
      {tab === 'search' && search.isError && <Alert type="error" title={catalogError(search.error)} />}
      {tab === 'search' && !search.isPending && ratingsIncomplete &&
        <Alert type="warning" title="TikToday chưa trả đánh giá cho một số sản phẩm. Bộ lọc đánh giá chỉ dùng dữ liệu hiện có." />}
      {tab === 'saved' && categoryId && collection.isPending && <Spin />}
      {tab === 'search' && search.isPending && <Spin />}
      {candidates.length === 0 && ((tab === 'saved' && !collection.isError && (!categoryId || collection.isSuccess)) ||
        (tab === 'search' && !search.isPending && !search.isError)) &&
        <p>{tab === 'saved' && !categoryId ? 'Chọn chuyên mục để xem bộ sưu tập.' :
          tab === 'search' && !activeSearch ? 'Chọn ngành hàng TikTok Shop hoặc nhập từ khóa để tìm sản phẩm.' : 'Không có sản phẩm phù hợp với bộ lọc.'}</p>}
      {tab === 'search' && activeSearch?.tiktokCategoryId &&
        <p>Ngành hàng đang xem: {categoryOptions.find((option) => option.value === activeSearch.tiktokCategoryId)?.label
          ?? activeSearch.tiktokCategoryId}</p>}
      <div className="tiktok-products">
        {candidates.map((product) => (
          <Card key={product.id ?? product.link} size="small">
            {product.imageUrl && /^https:\/\//i.test(product.imageUrl) && <img className="tiktok-product-image"
              src={product.imageUrl} alt="" loading="lazy" referrerPolicy="no-referrer" />}
            <h2>{product.title}</h2>
            <p>{product.shop ?? 'Chưa có tên shop'} · {priceLabel(product)}</p>
            <p>{product.sold == null ? 'Chưa có lượt bán' :
              number.format(product.sold) + (product.monthlySales ? ' lượt bán trong tháng' : ' lượt bán')} · {
              product.rating == null ? 'Chưa có điểm sao' : number.format(product.rating) + '/5 sao'
            }{product.reviewCount != null && ' · ' + number.format(product.reviewCount) + ' đánh giá'}</p>
            {product.model && <p>Model / biến thể: {product.model}</p>}
            {product.inStock === false && <p>Hết hàng</p>}
            {product.seenAt && <p>Dữ liệu nguồn ngày {new Date(product.seenAt).toLocaleDateString('vi-VN')}</p>}
            <div className="tiktok-actions">
              <Button href={validLink(product.link) ? product.link : undefined} target="_blank" rel="noopener noreferrer">Mở link mua TikTok Shop</Button>
              <Button disabled={!categoryId || changes.isPending} onClick={() => edit(product)}>{
                tab === 'saved' ? 'Chỉnh sửa' : savedById.has(product.id) ? 'Cập nhật' : 'Lưu vào bộ sưu tập'
              }</Button>
              {tab === 'saved' && <>
                <Button onClick={() => navigate('/admin/bai-viet/moi?categoryId=' + categoryId, {
                  state: { tiktokProduct: { title: product.title, link: product.link } },
                })}>Viết review</Button>
                <Popconfirm title="Bỏ sản phẩm khỏi bộ sưu tập?" okText="Bỏ sản phẩm" cancelText="Hủy"
                  onConfirm={() => categoryId && changes.mutate({ categoryId, product, remove: true })}>
                  <Button danger disabled={changes.isPending}>Bỏ sản phẩm</Button>
                </Popconfirm>
              </>}
            </div>
          </Card>
        ))}
      </div>
      {tab === 'search' && cursor && activeSearch && <Button loading={search.isPending}
        onClick={() => search.mutate({ ...activeSearch, cursor })}>Tải thêm kết quả</Button>}
      <Modal title="Lưu sản phẩm vào bộ sưu tập" open={!!editing} onCancel={() => setEditing(undefined)}
        okText="Lưu sản phẩm" cancelText="Hủy" confirmLoading={changes.isPending} onOk={() => form.submit()}>
        <Form form={form} layout="vertical" disabled={changes.isPending}
          onFinish={(values) => {
            if (categoryId && editing) changes.mutate({ categoryId, product: { ...editing, ...values } });
          }}>
          <Form.Item name="title" label="Tên sản phẩm" rules={[{ required: true, whitespace: true }]}>
            <Input maxLength={300} />
          </Form.Item>
          <Form.Item name="link" label="Link sản phẩm TikTok Shop" rules={[{
            validator: (_, value: string) => validLink(value ?? '') ? Promise.resolve() :
              Promise.reject(new Error('Nhập link HTTPS của TikTok Shop.')),
          }]}>
            <Input maxLength={2000} disabled={!!editing?.id} />
          </Form.Item>
          <Form.Item name="shop" label="Tên shop"><Input maxLength={200} /></Form.Item>
          <Form.Item name="model" label="Model / biến thể đã đối chiếu"><Input maxLength={150} /></Form.Item>
          <div className="tiktok-fields">
            <Form.Item name="minPrice" label="Giá từ (₫)"><InputNumber min={0} precision={0} /></Form.Item>
            <Form.Item name="maxPrice" label="Giá đến (₫)" dependencies={['minPrice']} rules={[({ getFieldValue }) => ({
              validator: (_, value: number | null) => value == null || value >= (getFieldValue('minPrice') ?? 0)
                ? Promise.resolve() : Promise.reject(new Error('Giá đến phải từ mức giá thấp nhất trở lên.')),
            })]}><InputNumber min={0} precision={0} /></Form.Item>
            <Form.Item name="sold" label="Lượt bán"><InputNumber min={0} precision={0} /></Form.Item>
            <Form.Item name="rating" label="Điểm sao"><InputNumber min={0} max={5} step={0.1} /></Form.Item>
            <Form.Item name="reviewCount" label="Số đánh giá"><InputNumber min={0} precision={0} /></Form.Item>
          </div>
        </Form>
      </Modal>
    </section>
  );
}
