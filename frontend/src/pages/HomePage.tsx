import { Empty, Input, Pagination, Skeleton } from 'antd';
import { useSearchParams } from 'react-router';
import { useArticles, useLocations } from '../features/articles/api';
import { ArticleCard } from '../features/articles/components/ArticleCard';

const PAGE_SIZE = 9;

/** Trang chủ: lọc theo khu vực, tìm kiếm, danh sách bài. Bộ lọc nằm trên URL để chia sẻ được link. */
export function HomePage() {
  const [params, setParams] = useSearchParams();
  const location = params.get('location') ?? '';
  const q = params.get('q') ?? '';
  const page = Number(params.get('page') ?? 1);

  const { data: locations } = useLocations();
  const { data, isLoading } = useArticles({ location: location || undefined, q: q || undefined, page, pageSize: PAGE_SIZE });

  const update = (next: Record<string, string | number | undefined>) => {
    const merged = new URLSearchParams(params);
    Object.entries(next).forEach(([k, v]) => (v ? merged.set(k, String(v)) : merged.delete(k)));
    setParams(merged);
  };

  const destinations = (locations ?? []).filter((l) => l.type === 2);

  return (
    <div className="space-y-8">
      <section className="rounded-2xl bg-gradient-to-r from-teal-700 to-sky-700 px-6 py-12 text-white sm:px-10">
        <h1 className="text-3xl font-bold sm:text-4xl">Đi đâu, ở đâu, ăn gì?</h1>
        <p className="mt-2 max-w-xl text-teal-50">Review địa điểm du lịch, khách sạn và dịch vụ quanh đó, cập nhật liên tục.</p>
        <Input.Search
          className="mt-6 max-w-xl"
          size="large"
          placeholder="Tìm bài viết, ví dụ: da lat, hồ Tuyền Lâm..."
          defaultValue={q}
          allowClear
          enterButton="Tìm"
          onSearch={(value) => update({ q: value.trim() || undefined, page: undefined })}
        />
      </section>

      <section className="flex flex-wrap gap-2">
        <Chip active={!location} onClick={() => update({ location: undefined, page: undefined })}>
          Tất cả
        </Chip>
        {destinations.map((l) => (
          <Chip key={l.id} active={location === l.slug} onClick={() => update({ location: l.slug, page: undefined })}>
            {l.name}
          </Chip>
        ))}
      </section>

      {isLoading ? (
        <Skeleton active paragraph={{ rows: 6 }} />
      ) : data && data.items.length > 0 ? (
        <>
          <div className="grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
            {data.items.map((a) => (
              <ArticleCard key={a.id} article={a} />
            ))}
          </div>
          <Pagination
            className="flex justify-center"
            current={page}
            pageSize={PAGE_SIZE}
            total={data.total}
            onChange={(p) => update({ page: p > 1 ? p : undefined })}
            showSizeChanger={false}
          />
        </>
      ) : (
        <Empty description="Chưa có bài viết phù hợp" />
      )}
    </div>
  );
}

function Chip({ active, onClick, children }: { active: boolean; onClick: () => void; children: React.ReactNode }) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`cursor-pointer rounded-full border px-4 py-1.5 text-sm transition ${
        active ? 'border-teal-700 bg-teal-700 text-white' : 'border-slate-300 bg-white text-slate-700 hover:border-teal-600'
      }`}
    >
      {children}
    </button>
  );
}
