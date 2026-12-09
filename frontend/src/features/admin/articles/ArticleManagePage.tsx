import { useState } from 'react';
import { PlusOutlined } from '@ant-design/icons';
import { Input, Select, Space, Table, Tag } from 'antd';
import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router';
import { ARTICLE_STATUS, formatDateTime } from '../../../utils/format';
import type { ArticleListItem } from '../../articles/types';
import { adminArticlesApi } from '../api';
import { LinkButton } from '../../../components/ui/LinkButton';

export function ArticleManagePage() {
  const [q, setQ] = useState('');
  const [status, setStatus] = useState<number | undefined>();
  const [page, setPage] = useState(1);

  const { data, isLoading } = useQuery({
    queryKey: ['admin', 'articles', { q, status, page }],
    queryFn: () => adminArticlesApi.list({ q: q || undefined, status, page, pageSize: 20 }),
  });

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-bold">Bài viết</h1>
        <LinkButton to="/admin/bai-viet/moi" type="primary" icon={<PlusOutlined />}>
          Viết bài mới
        </LinkButton>
      </div>

      <Space wrap>
        <Input.Search
          placeholder="Tìm theo tiêu đề"
          allowClear
          onSearch={(v) => {
            setQ(v.trim());
            setPage(1);
          }}
          className="w-72"
        />
        <Select
          placeholder="Trạng thái"
          allowClear
          className="w-44"
          value={status}
          onChange={(v) => {
            setStatus(v);
            setPage(1);
          }}
          options={Object.entries(ARTICLE_STATUS).map(([value, s]) => ({ value: Number(value), label: s.label }))}
        />
      </Space>

      <Table<ArticleListItem>
        rowKey="id"
        loading={isLoading}
        dataSource={data?.items}
        pagination={{ current: page, pageSize: 20, total: data?.total, onChange: setPage, showSizeChanger: false }}
        columns={[
          {
            title: 'Tiêu đề',
            dataIndex: 'title',
            render: (title: string, a) => <Link to={`/admin/bai-viet/${a.id}`}>{title}</Link>,
          },
          { title: 'Khu vực', dataIndex: 'locationName', width: 140 },
          {
            title: 'Trạng thái',
            dataIndex: 'status',
            width: 130,
            render: (s: number) => <Tag color={ARTICLE_STATUS[s]?.color}>{ARTICLE_STATUS[s]?.label}</Tag>,
          },
          { title: 'Cập nhật', dataIndex: 'lastUpdatedAt', width: 160, render: formatDateTime },
          { title: 'Bình luận', dataIndex: 'commentCount', width: 100, align: 'right' },
          {
            title: '',
            width: 90,
            render: (_, a) =>
              a.status === 1 ? (
                <Link to={`/bai-viet/${a.slug}`} target="_blank">
                  Xem
                </Link>
              ) : null,
          },
        ]}
      />
    </div>
  );
}
