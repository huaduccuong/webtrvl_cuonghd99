import { isAxiosError } from 'axios';
import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Alert, App, Button, Card, Form, Input, InputNumber, Modal, Popconfirm, Select, Spin, Tabs } from 'antd';
import { useNavigate, useSearchParams } from 'react-router';
import { http } from '../../api/http';
import { getErrorMessage } from '../../utils/errors';
import { P } from '../auth/permissions';
import { useAuth } from '../auth/useAuth';
import { adminCategoriesApi } from './api';
import { tiktokCategoryLabel } from './tiktokCategoryLabels';
import { TikTokResearchDialog } from './TikTokResearchDialog';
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
  commissionRate?: number;
  estimatedRevenue?: number;
  snapshot?: ProductSnapshot;
};
type ProductSnapshot = {
  details: Record<string, unknown> & { image_urls?: string[]; description?: string[] };
  insights?: Record<string, unknown>;
  retrievedAt: string;
};
type TikTokCategory = { id: string; parentId?: string; name: string };
type SearchParams = { keyword?: string; tiktokCategoryId?: string; cheapest: boolean; includeDetails: boolean; estimatedRevenue: boolean; cursor?: string };
type SearchResult = { products: Product[]; cursor?: string; ratingsIncomplete?: boolean };
type Sort = 'sold' | 'price' | 'rating' | 'revenue';
type TikTokConnection = { configured: boolean; connected: boolean; tikTodayConfigured?: boolean };
type TikTodayQuota = { remaining: number; checkedAt: string; resetAt?: string | null };

const endpoint = '/admin/tiktok-products';
const quotaKey = ['admin', 'tiktoday-quota'];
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

const detailLabels: Record<string, string> = {
  price: 'Giá và ưu đãi', skus: 'Phiên bản sản phẩm', specifications: 'Thông số', shipping: 'Giao hàng',
  shop: 'Gian hàng', reviews: 'Đánh giá gần đây', name: 'Tên', title: 'Tên sản phẩm', rating: 'Điểm sao',
  sale_price_text: 'Giá hiện tại', original_price_text: 'Giá gốc', discount: 'Giảm giá', sold_count: 'Tổng lượt bán',
  review_count: 'Số đánh giá', currency: 'Tiền tệ', revenue: 'Doanh thu ước tính', affiliate_sold_count: 'Lượt bán qua affiliate',
  content: 'Nội dung', comment: 'Bình luận', value: 'Giá trị', stock: 'Tồn kho', product_id: 'Mã sản phẩm',
};

function detailRows(data: unknown, path = ''): { label: string; value: string }[] {
  if (data == null || data === '') return [];
  if (Array.isArray(data)) return data.flatMap((item, index) => detailRows(item, `${path} ${index + 1}`));
  if (typeof data === 'object') return Object.entries(data).flatMap(([key, value]) => {
    const label = detailLabels[key] ?? key.replaceAll('_', ' ');
    return detailRows(value, path ? `${path} / ${label}` : label);
  });
  return [{ label: path, value: typeof data === 'boolean' ? (data ? 'Có' : 'Không') : String(data) }];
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
  const [viewing, setViewing] = useState<Product>();
  const [research, setResearch] = useState<{ mode: 'videos' | 'creators'; keyword?: string }>();
  const [form] = Form.useForm<Product>();

  const categories = useQuery({ queryKey: ['admin', 'categories'], queryFn: adminCategoriesApi.list });
  const connection = useQuery({
    queryKey: ['admin', 'tiktok-creator-connection'],
    queryFn: () => http.get<TikTokConnection>(endpoint + '/connection').then((response) => response.data),
    retry: false,
  });
  const quotaStatus = useQuery({
    queryKey: quotaKey,
    queryFn: () => http.get<{ quota: TikTodayQuota | null }>(endpoint + '/quota').then((response) => response.data),
    enabled: connection.data?.tikTodayConfigured === true,
    refetchInterval: 60_000,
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
  const detail = useQuery({
    queryKey: ['admin', 'tiktok-product-details', viewing?.id],
    queryFn: () => http.get<ProductSnapshot>(endpoint + '/' + viewing?.id + '/details').then((response) => response.data),
    enabled: !!viewing?.id && !viewing.snapshot,
    staleTime: 15 * 60 * 1000,
    retry: false,
  });
  const snapshot = viewing?.snapshot ?? detail.data;
  useEffect(() => {
    if (connection.data?.tikTodayConfigured) void queryClient.invalidateQueries({ queryKey: quotaKey });
  }, [connection.data?.tikTodayConfigured, detail.dataUpdatedAt, detail.errorUpdatedAt,
    tiktokCategories.dataUpdatedAt, tiktokCategories.errorUpdatedAt, queryClient]);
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
    onSettled: () => { void queryClient.invalidateQueries({ queryKey: quotaKey }); },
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
    onSettled: () => { void queryClient.invalidateQueries({ queryKey: quotaKey }); },
  });

  const categoryOptions = tiktokCategoryOptions(tiktokCategories.data ?? []);
  const creatorCategoryOptions = tiktokCategoryOptions((tiktokCategories.data ?? []).filter((category) =>
    !category.parentId || category.parentId === '0'));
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
    if (sort === 'revenue') return (b.estimatedRevenue ?? -1) - (a.estimatedRevenue ?? -1);
    if (sort === 'price') return (a.minPrice ?? Infinity) - (b.minPrice ?? Infinity) ||
      (b.sold ?? -1) - (a.sold ?? -1);
    if (sort === 'rating') return (b.rating ?? -1) - (a.rating ?? -1) ||
      (b.reviewCount ?? -1) - (a.reviewCount ?? -1);
    return (b.sold ?? -1) - (a.sold ?? -1) || (a.minPrice ?? Infinity) - (b.minPrice ?? Infinity);
  });

  function beginSearch() {
    if (!canSearch) return;
    const params = { keyword: keyword.trim() || undefined, tiktokCategoryId: categoryCode || undefined,
      estimatedRevenue: sort === 'revenue',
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
      {connection.data?.tikTodayConfigured && <p>Dữ liệu: TikToday</p>}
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
        {connection.data?.tikTodayConfigured && <p className="tiktok-quota" role="status">
          {quotaStatus.isError ? 'Chưa kiểm tra được hạn mức TikToday.' : quotaStatus.data?.quota
            ? <>TikToday còn <strong>{number.format(quotaStatus.data.quota.remaining)} lượt gọi API</strong>
                {' · Cập nhật lúc '}{new Date(quotaStatus.data.quota.checkedAt).toLocaleTimeString('vi-VN')}</>
            : quotaStatus.isPending ? 'Đang kiểm tra hạn mức TikToday…' : 'TikToday chưa trả số lượt gọi còn lại.'}
        </p>}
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
              ...(connection.data?.tikTodayConfigured ? [{ value: 'revenue' as const, label: 'Doanh thu ước tính' }] : []),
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
          {connection.data?.tikTodayConfigured && <Button onClick={() => setResearch({ mode: 'creators' })}>
            Tìm creator affiliate
          </Button>}
        </div>
      </Card>
      {tiktokCategories.isError && <Alert type="warning" title={catalogError(tiktokCategories.error)}
        action={<Button onClick={() => tiktokCategories.refetch()}>Thử lại</Button>} />}
      {categories.isError && <Alert type="error" title={getErrorMessage(categories.error)} />}
      <Tabs activeKey={tab} onChange={setTab} items={[
        { key: 'saved', label: 'Yêu thích' }, { key: 'search', label: 'Kết quả tìm kiếm' },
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
      {tab === 'search' && activeSearch?.estimatedRevenue && activeSearch.tiktokCategoryId &&
        <p>Doanh thu ước tính được thống kê theo ngành hàng cấp 1.</p>}
      <div className="tiktok-products">
        {candidates.map((product) => (
          <Card className="tiktok-product-card" key={product.id ?? product.link} size="small">
            <div className="tiktok-product-media">
              {product.imageUrl && /^https:\/\//i.test(product.imageUrl)
                ? <img className="tiktok-product-image" src={product.imageUrl} alt="" loading="lazy" referrerPolicy="no-referrer" />
                : <span>Chưa có ảnh</span>}
              {savedById.has(product.id) && <span className="tiktok-saved-badge">Đã lưu</span>}
            </div>
            <h2>{product.title}</h2>
            <p className="tiktok-product-shop">{product.shop ?? 'Chưa có tên shop'}</p>
            <p className="tiktok-product-price">{priceLabel(product)}</p>
            <p>{product.sold == null ? 'Chưa có lượt bán' :
              number.format(product.sold) + (product.monthlySales ? ' lượt bán trong tháng' : ' lượt bán')} · {
              product.rating == null ? 'Chưa có điểm sao' : number.format(product.rating) + '/5 sao'
            }{product.reviewCount != null && ' · ' + number.format(product.reviewCount) + ' đánh giá'}</p>
            {product.model && <p>Model / biến thể: {product.model}</p>}
            {product.inStock === false && <p>Hết hàng</p>}
            {product.commissionRate != null && <p>Hoa hồng {number.format(product.commissionRate)}%</p>}
            {product.estimatedRevenue != null && <p>Doanh thu ước tính {money.format(product.estimatedRevenue)}</p>}
            {product.seenAt && <p>Dữ liệu nguồn ngày {new Date(product.seenAt).toLocaleDateString('vi-VN')}</p>}
            <div className="tiktok-actions">
              {connection.data?.tikTodayConfigured && <Button onClick={() =>
                setResearch({ mode: 'videos', keyword: product.model?.trim() || product.title })}>Video tham khảo</Button>}
              {!!product.id && /^\d{1,32}$/.test(product.id) &&
                <Button onClick={() => setViewing(product)}>Xem chi tiết</Button>}
              <Button href={validLink(product.link) ? product.link : undefined} target="_blank" rel="noopener noreferrer">Mở link mua TikTok Shop</Button>
              <Button type={tab === 'search' && !savedById.has(product.id) ? 'primary' : 'default'}
                disabled={!categoryId || changes.isPending} onClick={() => edit(product)}>{
                tab === 'saved' ? 'Chỉnh sửa' : savedById.has(product.id) ? 'Cập nhật' : 'Lưu yêu thích'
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
      {research && <TikTokResearchDialog mode={research.mode} initialKeyword={research.keyword}
        initialCategory={tiktokCategories.data?.find((category) => category.id === categoryCode)?.parentId || categoryCode}
        categories={creatorCategoryOptions} errorText={catalogError} onClose={() => setResearch(undefined)} />}
      <Modal title={viewing?.title} open={!!viewing} onCancel={() => setViewing(undefined)} footer={null} width={760}>
        <div className="tiktok-detail">
          {viewing && !snapshot && detail.isPending && <Spin />}
          {viewing && !snapshot && detail.isError &&
            <Alert type="error" title={catalogError(detail.error)} action={<Button onClick={() => detail.refetch()}>Thử lại</Button>} />}
          {snapshot && <>
            <div className="tiktok-detail-images">
              {(snapshot.details.image_urls ?? []).filter((url) => typeof url === 'string' && /^https:\/\//i.test(url))
                .map((url, index) => <img key={url + index} src={url} loading="lazy" alt={`Ảnh sản phẩm ${index + 1}`} referrerPolicy="no-referrer" />)}
            </div>
            {(snapshot.details.description ?? []).filter((paragraph) => typeof paragraph === 'string')
              .map((paragraph, index) => <p key={index}>{paragraph}</p>)}
            {Object.entries(snapshot.details).filter(([key]) => !['title', 'description', 'image_urls'].includes(key))
              .map(([key, value]) => {
                const rows = detailRows(value, detailLabels[key] ?? key);
                return rows.length > 0 && <details key={key}><summary>{detailLabels[key] ?? key}</summary>
                  <dl>{rows.map(({ label, value }, index) => <div key={index}><dt>{label}</dt><dd>{value}</dd></div>)}</dl>
                </details>;
              })}
            {snapshot.insights && <details><summary>Chỉ số và doanh thu ước tính của TikToday</summary>
              <dl>{detailRows(snapshot.insights).map(({ label, value }, index) =>
                <div key={index}><dt>{label}</dt><dd>{value}</dd></div>)}</dl>
            </details>}
            {!snapshot.insights && <p>TikToday chưa cung cấp chỉ số doanh thu cho bản dữ liệu này.</p>}
            <p>Dữ liệu: TikToday · Lấy ngày {new Date(snapshot.retrievedAt).toLocaleDateString('vi-VN')}</p>
          </>}
        </div>
      </Modal>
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
