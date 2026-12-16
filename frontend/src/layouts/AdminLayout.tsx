import { AppstoreOutlined, ExportOutlined, CommentOutlined, DashboardOutlined, FileTextOutlined, LayoutOutlined, LogoutOutlined, MenuOutlined, TeamOutlined } from '@ant-design/icons';
import { App, Avatar, Drawer, Dropdown } from 'antd';
import { useState } from 'react';
import { Link, NavLink, Outlet, useLocation, useNavigate } from 'react-router';
import { Brand } from '../components/ui/Brand';
import { P } from '../features/auth/permissions';
import { useAuth } from '../features/auth/useAuth';

const navigation = [
  { path: '/admin', label: 'Tổng quan', icon: <DashboardOutlined />, perm: undefined },
  { path: '/admin/bai-viet', label: 'Bài viết', icon: <FileTextOutlined />, perm: P.ArticleManage },
  { path: '/admin/bo-suu-tap-tiktok', label: 'Bộ sưu tập TikTok', icon: <AppstoreOutlined />, perm: P.ArticleManage },
  { path: '/admin/chuyen-muc', label: 'Chuyên mục', icon: <AppstoreOutlined />, perm: P.ArticleManage },
  { path: '/admin/bo-cuc', label: 'Bố cục trang chủ', icon: <LayoutOutlined />, perm: P.ArticlePublish },
  { path: '/admin/binh-luan', label: 'Bình luận', icon: <CommentOutlined />, perm: P.CommentModerate },
  { path: '/admin/nguoi-dung', label: 'Người dùng', icon: <TeamOutlined />, perm: P.UserManage },
];

export function AdminLayout() {
  const { user, hasPermission, logout } = useAuth();
  const { message } = App.useApp();
  const navigate = useNavigate();
  const location = useLocation();
  const [menuOpen, setMenuOpen] = useState(false);
  const items = navigation.filter((item) => !item.perm || hasPermission(item.perm));
  const selection = items.slice(1).find((item) =>
    location.pathname === item.path || location.pathname.startsWith(`${item.path}/`)) ?? items[0];

  const sidebar = (
    <>
      <Brand to="/admin" caption="Tòa soạn" />
      <nav className="admin-nav" aria-label="Điều hướng quản trị">
        {items.map((item) => (
          <NavLink key={item.path} end={item.path === '/admin'} to={item.path} onClick={() => setMenuOpen(false)}>
            {item.icon}<span>{item.label}</span>
          </NavLink>
        ))}
      </nav>
      <Link to="/" className="admin-external" onClick={() => setMenuOpen(false)}>Xem trang đọc <ExportOutlined /></Link>
    </>
  );

  return (
    <div className="admin-shell">
      <a className="skip-link" href="#admin-content">Chuyển tới nội dung</a>
      <aside className="admin-sidebar">{sidebar}</aside>
      <Drawer className="admin-drawer" placement="left" open={menuOpen} onClose={() => setMenuOpen(false)} title="Điều hướng quản trị" size="min(300px, calc(100vw - 24px))">
        {sidebar}
      </Drawer>
      <div className="admin-frame">
        <header className="admin-topbar">
          <div>
            <button type="button" className="icon-button admin-menu-toggle" aria-label="Mở điều hướng quản trị" onClick={() => setMenuOpen(true)}><MenuOutlined /></button>
            <span className="admin-breadcrumb">Tòa soạn <span aria-hidden="true">/</span> <strong>{selection.label}</strong></span>
          </div>
          <Dropdown trigger={['click']} menu={{ items: [{
            key: 'logout', label: 'Đăng xuất', icon: <LogoutOutlined />,
            onClick: async () => {
              try { await logout(); } catch { message.error('Không thể kết thúc phiên trên máy chủ.'); }
              navigate('/');
            },
          }] }}>
            <button type="button" className="admin-account" aria-label={`Tài khoản của ${user?.displayName}`}>
              <Avatar size={32} src={user?.avatarUrl} style={{ background: 'var(--accent)' }}>{user?.displayName.charAt(0).toUpperCase()}</Avatar>
              <span>{user?.displayName}</span>
            </button>
          </Dropdown>
        </header>
        <main className="admin-content" id="admin-content" tabIndex={-1}><Outlet /></main>
      </div>
    </div>
  );
}
