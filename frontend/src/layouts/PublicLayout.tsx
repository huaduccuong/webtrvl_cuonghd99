import { Avatar, Dropdown, type MenuProps } from 'antd';
import { Link, Outlet, useNavigate } from 'react-router';
import { ADMIN_PERMISSIONS } from '../features/auth/permissions';
import { useAuth } from '../features/auth/useAuth';
import { LinkButton } from '../components/ui/LinkButton';

export function PublicLayout() {
  const { user, logout, hasAnyPermission } = useAuth();
  const navigate = useNavigate();

  const menuItems: MenuProps['items'] = [
    { key: 'account', label: <Link to="/tai-khoan">Tài khoản của tôi</Link> },
    ...(hasAnyPermission(ADMIN_PERMISSIONS) ? [{ key: 'admin', label: <Link to="/admin">Trang quản trị</Link> }] : []),
    { type: 'divider' as const },
    {
      key: 'logout',
      label: 'Đăng xuất',
      onClick: async () => {
        await logout();
        navigate('/');
      },
    },
  ];

  return (
    <div className="flex min-h-screen flex-col">
      <header className="sticky top-0 z-10 border-b border-slate-200 bg-white/90 backdrop-blur">
        <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-4">
          <Link to="/" className="text-xl font-bold text-teal-700">
            TravelSite
          </Link>

          {user ? (
            <Dropdown menu={{ items: menuItems }} placement="bottomRight">
              <button type="button" className="flex cursor-pointer items-center gap-2">
                <Avatar className="bg-teal-600">{user.displayName.charAt(0).toUpperCase()}</Avatar>
                <span className="hidden text-sm font-medium sm:inline">{user.displayName}</span>
              </button>
            </Dropdown>
          ) : (
            <div className="flex gap-2">
              <LinkButton to="/dang-nhap">Đăng nhập</LinkButton>
              <LinkButton to="/dang-ky" type="primary">
                Đăng ký
              </LinkButton>
            </div>
          )}
        </div>
      </header>

      <main className="mx-auto w-full max-w-6xl flex-1 px-4 py-8">
        <Outlet />
      </main>

      <footer className="border-t border-slate-200 py-6 text-center text-sm text-slate-500">
        © {new Date().getFullYear()} TravelSite · Review địa điểm du lịch Việt Nam
      </footer>
    </div>
  );
}
