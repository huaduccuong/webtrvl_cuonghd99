import { Pagination, Table, type TableProps } from 'antd';
import { useSyncExternalStore, type ReactNode } from 'react';
import { QueryState } from '../../components/ui/QueryState';

const mobileQuery = '(max-width: 740px)';
const getMobile = () => window.matchMedia(mobileQuery).matches;
const subscribe = (listener: () => void) => {
  const media = window.matchMedia(mobileQuery);
  media.addEventListener('change', listener);
  return () => media.removeEventListener('change', listener);
};

type AdminTableProps<T> = Omit<TableProps<T>, 'rowKey'> & {
  mobileItem: (item: T) => ReactNode;
};

export function AdminTable<T extends { id: number }>({ mobileItem, ...table }: AdminTableProps<T>) {
  const mobile = useSyncExternalStore(subscribe, getMobile, () => false);
  if (!mobile) return <Table<T> {...table} rowKey="id" />;
  if (table.loading || !table.dataSource?.length) {
    const empty = table.locale?.emptyText;
    return <QueryState loading={!!table.loading} empty={typeof empty === 'string' ? empty : 'Chưa có dữ liệu.'} />;
  }

  return (
    <>
      <ul className="admin-mobile-list">
        {table.dataSource.map((item) => <li key={item.id}>{mobileItem(item)}</li>)}
      </ul>
      {table.pagination && <Pagination {...table.pagination} className="admin-mobile-pagination"
        simple showSizeChanger={false} hideOnSinglePage />}
    </>
  );
}
