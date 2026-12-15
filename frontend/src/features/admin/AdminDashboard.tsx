import { AppstoreOutlined, ArrowRightOutlined, CommentOutlined, FileTextOutlined, FolderOpenOutlined, PlusOutlined, SendOutlined, TeamOutlined, UnorderedListOutlined } from '@ant-design/icons';
import { useQueries } from '@tanstack/react-query';
import { Link } from 'react-router';
import { PageIntro } from '../../components/ui/PageIntro';
import { QueryState } from '../../components/ui/QueryState';
import { formatDateTime } from '../../utils/format';
import { P } from '../auth/permissions';
import { useAuth } from '../auth/useAuth';
import { adminArticlesApi, adminUsersApi } from './api';
import { StatusPill } from './StatusPill';

export function AdminDashboard() {
  const { hasPermission } = useAuth();
  const manageArticles = hasPermission(P.ArticleManage);
  const manageUsers = hasPermission(P.UserManage);
  const [all, published, draft, archived, users] = useQueries({
    queries: [
      { queryKey: ['admin', 'articles', 'dashboard'], queryFn: () => adminArticlesApi.list({ pageSize: 5 }), enabled: manageArticles },
      { queryKey: ['admin', 'articles', 'total', 1], queryFn: () => adminArticlesApi.list({ status: 1, pageSize: 1 }), enabled: manageArticles },
      { queryKey: ['admin', 'articles', 'total', 0], queryFn: () => adminArticlesApi.list({ status: 0, pageSize: 1 }), enabled: manageArticles },
      { queryKey: ['admin', 'articles', 'total', 2], queryFn: () => adminArticlesApi.list({ status: 2, pageSize: 1 }), enabled: manageArticles },
      { queryKey: ['admin', 'users', 'total'], queryFn: () => adminUsersApi.list({ pageSize: 1 }), enabled: manageUsers },
    ],
  });
  const stats = [
    { name: 'Tất cả bài viết', result: all, icon: <FileTextOutlined />, to: '/admin/bai-viet', tone: 'accent', visible: manageArticles },
    { name: 'Đã xuất bản', result: published, icon: <SendOutlined />, to: '/admin/bai-viet?trang-thai=1', tone: 'green', visible: manageArticles },
    { name: 'Bản nháp', result: draft, icon: <FolderOpenOutlined />, to: '/admin/bai-viet?trang-thai=0', tone: 'amber', visible: manageArticles },
    { name: 'Lưu trữ', result: archived, icon: <UnorderedListOutlined />, to: '/admin/bai-viet?trang-thai=2', tone: 'neutral', visible: manageArticles },
    { name: 'Người dùng', result: users, icon: <TeamOutlined />, to: '/admin/nguoi-dung', tone: 'neutral', visible: manageUsers },
  ].filter((item) => item.visible);

  return (
    <>
      <PageIntro title="Tổng quan quản trị"
        actions={manageArticles && <Link className="primary-action" to="/admin/bai-viet/moi"><PlusOutlined /> Viết bài review</Link>} />
      {stats.length > 0 && <div className="admin-stats">{stats.map((item) => (
        <Link className="admin-stat" key={item.name} to={item.to}>
          <span className={`admin-stat-icon ${item.tone}`}>{item.icon}</span>
          <span>{item.name}</span>
          <strong>{item.result.data?.total.toLocaleString('vi-VN') ?? (item.result.isError ? '—' : '…')}</strong>
          <ArrowRightOutlined className="admin-stat-arrow" />
        </Link>
      ))}</div>}
      <div className="admin-dashboard-grid">
        {manageArticles && (
          <section className="admin-panel">
            <header><h2>Bài viết gần đây</h2><Link to="/admin/bai-viet">Xem tất cả <ArrowRightOutlined /></Link></header>
            {all.data?.items.length ? (
              <ul className="admin-recent">
                {all.data.items.map((article) => <li key={article.id}>
                  <Link to={`/admin/bai-viet/${article.id}`}>
                    <span><strong>{article.title}</strong><small>{formatDateTime(article.lastUpdatedAt)}</small></span>
                    <StatusPill status={article.status} />
                  </Link>
                </li>)}
              </ul>
            ) : <QueryState loading={all.isPending} error={all.isError} retry={() => void all.refetch()} empty="Chưa có bài viết." />}
          </section>
        )}
        <section className="admin-panel admin-quick-links">
          <header><h2>Truy cập nhanh</h2></header>
          {manageArticles && <Link to="/admin/bai-viet?loai=review"><FileTextOutlined /> Review sản phẩm <ArrowRightOutlined /></Link>}
          {manageArticles && <Link to="/admin/chuyen-muc"><AppstoreOutlined /> Chuyên mục <ArrowRightOutlined /></Link>}
          {hasPermission(P.CommentModerate) && <Link to="/admin/binh-luan"><CommentOutlined /> Kiểm duyệt bình luận <ArrowRightOutlined /></Link>}
          {manageUsers && <Link to="/admin/nguoi-dung"><TeamOutlined /> Quản lý người dùng <ArrowRightOutlined /></Link>}
          <Link to="/"><FileTextOutlined /> Xem trang đọc <ArrowRightOutlined /></Link>
        </section>
      </div>
    </>
  );
}
