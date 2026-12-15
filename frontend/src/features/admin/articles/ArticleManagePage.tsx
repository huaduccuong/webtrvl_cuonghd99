import { ExportOutlined, PlusOutlined, StarFilled } from '@ant-design/icons';
import { Input, Select } from 'antd';
import { useQuery } from '@tanstack/react-query';
import { Link, useSearchParams } from 'react-router';
import { PageIntro } from '../../../components/ui/PageIntro';
import { QueryState } from '../../../components/ui/QueryState';
import { ARTICLE_STATUS, formatDateTime } from '../../../utils/format';
import { StoryImage } from '../../articles/components/StoryImage';
import type { ArticleListItem } from '../../articles/types';
import { adminArticlesApi, adminCategoriesApi } from '../api';
import { AdminTable } from '../AdminTable';
import { StatusPill } from '../StatusPill';

const PAGE_SIZE = 20;

export function ArticleManagePage() {
  const [params, setParams] = useSearchParams();
  const q = params.get('q') ?? '';
  const category = params.get('chuyen-muc') || undefined;
  const kind = params.get('loai') ?? 'all';
  const reviewOnly = kind === 'review' ? true : kind === 'travel' ? false : undefined;
  const statusParam = params.get('trang-thai');
  const status = statusParam && /^[0-2]$/.test(statusParam) ? Number(statusParam) : undefined;
  const page = Math.min(1000000, Math.max(1, Math.trunc(Number(params.get('page'))) || 1));
  const categories = useQuery({ queryKey: ['admin', 'categories'], queryFn: adminCategoriesApi.list });
  const articles = useQuery({
    queryKey: ['admin', 'articles', { q, status, page, category, reviewOnly }],
    queryFn: () => adminArticlesApi.list({ q: q || undefined, status, category, page, pageSize: PAGE_SIZE, reviewOnly }),
  });

  const update = (key: string, value?: string) => {
    const next = new URLSearchParams(params);
    if (key !== 'page') next.delete('page');
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next);
  };

  return (
    <>
      <PageIntro title="Quản lý bài viết" description="Biên tập review, nguồn tham khảo và link mua."
        actions={<Link className="primary-action" to="/admin/bai-viet/moi"><PlusOutlined /> Viết bài review</Link>} />
      <section className="admin-panel admin-table-panel" aria-label="Danh sách bài viết">
        <div className="admin-filter-row" aria-label="Lọc theo trạng thái">
          {[{ value: undefined, label: 'Tất cả' }, ...Object.entries(ARTICLE_STATUS).map(([value, item]) => ({ value: Number(value), label: item.label }))].map((filter) => (
            <button key={filter.label} type="button" aria-pressed={status === filter.value} onClick={() => update('trang-thai', filter.value?.toString())}>{filter.label}</button>
          ))}
        </div>
        <div className="admin-table-tools">
          <Input.Search aria-label="Tìm bài viết" placeholder="Tìm theo tiêu đề hoặc tên sản phẩm" key={q} defaultValue={q} allowClear maxLength={200}
            onSearch={(value) => update('q', value.trim())} />
          <Select aria-label="Lọc chuyên mục" placeholder="Tất cả chuyên mục" allowClear value={category}
            onChange={(value) => update('chuyen-muc', value)} options={(categories.data ?? []).map((item) => ({ value: item.slug, label: item.name }))} />
          <Select aria-label="Lọc loại bài" value={kind} onChange={(value) => update('loai', value === 'all' ? undefined : value)}
            options={[{ value: 'all', label: 'Tất cả loại bài' }, { value: 'review', label: 'Review sản phẩm' }, { value: 'travel', label: 'Bài du lịch' }]} />
        </div>
        {articles.isError ? <QueryState error retry={() => void articles.refetch()} /> : (
          <AdminTable<ArticleListItem> loading={articles.isPending} dataSource={articles.data?.items} scroll={{ x: 740 }}
            locale={{ emptyText: 'Chưa có bài viết phù hợp' }}
            mobileItem={(article) => (
              <>
                <Link className="admin-table-story" to={`/admin/bai-viet/${article.id}`}>
                  <StoryImage src={article.coverImageUrl} />
                  <span className="admin-table-title">
                    <strong>{article.title} {article.isFeatured && <StarFilled title="Bài nổi bật" />}</strong>
                    <small>{article.categoryName ?? article.locationName ?? (article.isReview ? 'Review' : 'Du lịch')}</small>
                  </span>
                </Link>
                <div className="admin-mobile-meta"><StatusPill status={article.status} /><span>{formatDateTime(article.lastUpdatedAt)}</span></div>
                <div className="admin-mobile-actions">
                  <Link className="outline-action" to={`/admin/bai-viet/${article.id}`}>Biên tập</Link>
                  {article.status === 1 && <Link className="outline-action" to={`/bai-viet/${article.slug}`}>Xem bài</Link>}
                </div>
              </>
            )}
            pagination={{ current: page, pageSize: PAGE_SIZE, total: articles.data?.total, showSizeChanger: false,
              onChange: (number) => update('page', number > 1 ? String(number) : undefined) }}
            columns={[
              { title: 'Tiêu đề', width: '39%', render: (_, article) => (
                <Link className="admin-table-story" to={`/admin/bai-viet/${article.id}`}>
                  <StoryImage src={article.coverImageUrl} />
                  <span className="admin-table-title"><strong>{article.title} {article.isFeatured && <StarFilled title="Bài nổi bật" />}</strong><small>{article.isReview ? 'Review' : 'Du lịch'} · {article.authorName}</small></span>
                </Link>
              ) },
              { title: 'Chuyên mục', render: (_, article) => article.categoryName ?? article.locationName ?? '—' },
              { title: 'Trạng thái', dataIndex: 'status', render: (value: number) => <StatusPill status={value} /> },
              { title: 'Cập nhật', dataIndex: 'lastUpdatedAt', width: 145, render: formatDateTime },
              { title: 'Lượt xem', dataIndex: 'viewCount', width: 90, align: 'right', render: (value: number) => value.toLocaleString('vi-VN') },
              { title: '', width: 48, render: (_, article) => article.status === 1 && (
                <Link to={`/bai-viet/${article.slug}`} aria-label={`Xem bài ${article.title}`} target="_blank" rel="noreferrer"><ExportOutlined /></Link>
              ) },
            ]} />
        )}
      </section>
    </>
  );
}
