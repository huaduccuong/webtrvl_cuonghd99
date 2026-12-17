import { useState, type FormEvent } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { Alert, Button, Empty, Input, Modal, Select, Spin } from 'antd';
import { http } from '../../api/http';

type Video = {
  id: string; description?: string; handle?: string; createdAt?: number;
  views?: number; likes?: number; isAd: boolean;
};
type Creator = {
  handle: string; nickname?: string; avatarUrl?: string; followers?: number; gmv?: number;
  gmvRange?: string; sold?: number; soldRange?: string; categories: string[]; estimated: boolean;
  averageViews?: number; commissionRange?: string;
};
type Props = {
  mode: 'videos' | 'creators';
  initialKeyword?: string;
  initialCategory?: string;
  categories: { value: string; label: string }[];
  onClose: () => void;
  errorText: (error: unknown) => string;
};
const api = '/admin/tiktok-products/research';
const number = new Intl.NumberFormat('vi-VN');
const money = new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' });
const handlePattern = /^[A-Za-z0-9_][A-Za-z0-9_.]{0,23}$/;

function VideoList({ items }: { items: Video[] }) {
  if (!items.length) return <Empty description="Không tìm thấy video phù hợp." />;
  return <ul className="tiktok-research-list">
    {items.map((video) => {
      const path = video.handle && handlePattern.test(video.handle) ? `/@${video.handle}/video/` : '/player/v1/';
      return <li key={video.id}>
        <h3>{video.description || 'Video TikTok'}</h3>
        {video.handle && <p>@{video.handle}</p>}
        <p>{[
          video.views != null && `${number.format(video.views)} lượt xem`,
          video.likes != null && `${number.format(video.likes)} lượt thích`,
          video.isAd && 'Quảng cáo',
          video.createdAt && new Date(video.createdAt * 1000).toLocaleDateString('vi-VN'),
        ].filter(Boolean).join(' · ')}</p>
        <Button href={`https://www.tiktok.com${path}${video.id}`} target="_blank" rel="noopener noreferrer">Mở video TikTok</Button>
      </li>;
    })}
  </ul>;
}

function CreatorSummary({ creator }: { creator: Creator }) {
  return <>
    {creator.followers != null && <p>{number.format(creator.followers)} người theo dõi</p>}
    {(creator.gmv != null || creator.gmvRange) && <p>
      {creator.estimated ? 'Doanh thu ước tính' : 'Doanh thu'} {creator.gmv != null ? money.format(creator.gmv) : creator.gmvRange}
    </p>}
    {(creator.sold != null || creator.soldRange) && <p>
      Đã bán {creator.sold != null ? number.format(creator.sold) : creator.soldRange} sản phẩm
    </p>}
    {creator.categories.length > 0 && <p>{creator.categories.join(', ')}</p>}
    {creator.averageViews != null && <p>{number.format(creator.averageViews)} lượt xem trung bình mỗi video</p>}
    {creator.commissionRange && <p>Hoa hồng {creator.commissionRange}</p>}
  </>;
}

export function TikTokResearchDialog({ mode, initialKeyword, initialCategory, categories, onClose, errorText }: Props) {
  const queryClient = useQueryClient();
  const [keyword, setKeyword] = useState(initialKeyword?.slice(0, 200) ?? '');
  const [category, setCategory] = useState<string | undefined>(initialCategory);
  const [search, setSearch] = useState<{ keyword: string; category?: string }>();
  const [selected, setSelected] = useState<{ handle: string; kind: 'profile' | 'videos' }>();
  const videoMode = mode === 'videos';

  async function load<T>(path: string, signal: AbortSignal, params?: object) {
    try { return (await http.get<T>(api + path, { signal, params })).data; }
    finally { void queryClient.invalidateQueries({ queryKey: ['admin', 'tiktoday-quota'] }); }
  }

  const videos = useQuery({
    queryKey: ['admin', 'tiktoday-research-videos', search?.keyword],
    queryFn: ({ signal }) => load<Video[]>('/videos', signal, { keyword: search?.keyword }),
    enabled: videoMode && !!search, retry: false, staleTime: 15 * 60_000,
  });
  const creators = useQuery({
    queryKey: ['admin', 'tiktoday-research-creators', search],
    queryFn: ({ signal }) => load<Creator[]>('/creators', signal, search),
    enabled: !videoMode && !!search, retry: false, staleTime: 15 * 60_000,
  });
  const profile = useQuery({
    queryKey: ['admin', 'tiktoday-creator-profile', selected?.handle],
    queryFn: ({ signal }) => load<Creator>('/creators/' + encodeURIComponent(selected!.handle), signal),
    enabled: selected?.kind === 'profile', retry: false, staleTime: 15 * 60_000,
  });
  const latest = useQuery({
    queryKey: ['admin', 'tiktoday-creator-videos', selected?.handle],
    queryFn: ({ signal }) => load<Video[]>('/creators/' + encodeURIComponent(selected!.handle) + '/videos', signal),
    enabled: selected?.kind === 'videos', retry: false, staleTime: 15 * 60_000,
  });
  const results = videoMode ? videos : creators;
  const supplemental = selected?.kind === 'profile' ? profile : latest;

  function submit(event: FormEvent) {
    event.preventDefault();
    const text = keyword.trim();
    if (videoMode && !text) return;
    setSelected(undefined);
    const next = { keyword: text, category: videoMode ? undefined : category };
    if (search?.keyword === next.keyword && search.category === next.category) void results.refetch();
    else setSearch(next);
  }

  return <Modal open title={videoMode ? 'Video tham khảo' : 'Tìm creator affiliate'} onCancel={onClose} footer={null} width={760}>
    <div className="tiktok-detail tiktok-research">
      <form onSubmit={submit}>
        <div className="tiktok-fields">
          <label>{videoMode ? 'Tên hoặc model sản phẩm' : 'Tên hoặc tài khoản creator'}
            <Input value={keyword} maxLength={200} onChange={(event) => setKeyword(event.target.value)} />
          </label>
          {!videoMode && <label>Ngành hàng
            <Select aria-label="Ngành hàng creator" showSearch={{ optionFilterProp: 'label' }} allowClear placeholder="Tất cả ngành hàng"
              options={categories} value={category} onChange={setCategory} />
          </label>}
        </div>
        <div className="tiktok-actions">
          <Button htmlType="submit" type="primary" loading={results.isFetching} disabled={videoMode && !keyword.trim()}>
            {videoMode ? 'Tìm video' : 'Tìm creator'}
          </Button>
        </div>
      </form>
      {search && results.isPending && <Spin />}
      {search && results.isError && <Alert type="error" title={errorText(results.error)} />}
      {videoMode && videos.data && <VideoList items={videos.data} />}
      {!videoMode && creators.data && <>
        {!creators.data.some((creator) => handlePattern.test(creator.handle)) && <Empty description="Không tìm thấy creator phù hợp." />}
        <ul className="tiktok-research-list">
          {creators.data.filter((creator) => handlePattern.test(creator.handle)).map((creator) => <li key={creator.handle}>
            <div className="tiktok-creator-heading">
              {creator.avatarUrl?.startsWith('https://') && <img src={creator.avatarUrl} alt="" loading="lazy" referrerPolicy="no-referrer" />}
              <h3>{creator.nickname || creator.handle}</h3>
            </div>
            <p>@{creator.handle}</p>
            <CreatorSummary creator={creator} />
            <div className="tiktok-actions">
              <Button href={`https://www.tiktok.com/@${creator.handle}`} target="_blank" rel="noopener noreferrer">Mở TikTok</Button>
              <Button onClick={() => setSelected({ handle: creator.handle, kind: 'profile' })}>Hồ sơ affiliate</Button>
              <Button onClick={() => setSelected({ handle: creator.handle, kind: 'videos' })}>Video mới nhất</Button>
            </div>
            {selected?.handle === creator.handle && <section className="tiktok-research-expanded">
              <h4>{selected.kind === 'profile' ? 'Hồ sơ affiliate' : 'Video mới nhất'}</h4>
              {supplemental.isPending && <Spin />}
              {supplemental.isError && <Alert type="error" title={errorText(supplemental.error)}
                action={<Button onClick={() => void supplemental.refetch()}>Thử lại</Button>} />}
              {selected.kind === 'profile' && profile.data && <CreatorSummary creator={profile.data} />}
              {selected.kind === 'videos' && latest.data && <VideoList items={latest.data} />}
            </section>}
          </li>)}
        </ul>
      </>}
      <p>Dữ liệu: TikToday</p>
    </div>
  </Modal>;
}
