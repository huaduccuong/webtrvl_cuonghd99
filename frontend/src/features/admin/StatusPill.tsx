import { ARTICLE_STATUS } from '../../utils/format';

export function StatusPill({ status }: { status: number }) {
  return <span className={`status-pill status-${status}`}>{ARTICLE_STATUS[status]?.label ?? 'Chưa xác định'}</span>;
}
