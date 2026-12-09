import { FileTextOutlined, HomeOutlined, LogoutOutlined, TeamOutlined } from '@ant-design/icons';
import { Button, Layout, Menu, type MenuProps } from 'antd';
import { Link, Navigate, Outlet, useLocation, useNavigate } from 'react-router';
import { P } from '../features/auth/permissions';
import { useAuth } from '../features/auth/useAuth';
import { LinkButton } from '../components/ui/LinkButton';

const { Sider, Header, Content } = Layout;

/** Menu quản trị: mỗi mục gắn với một quyền, thiếu quyền thì không hiện. */
const MENU = [
  { key: '/admin/bai-viet', label: 'Bài viết', icon: <FileTextOutlined />, perm: P.ArticleManage },
  { key: '/admin/nguoi-dung', label: 'Người dùng', icon: <TeamOutlined />, perm: P.UserManage },
];

export function AdminLayout() {
  const { user, logout, hasPermission } = useAuth();
  const location = useLocation();
  const navigate = useNavigate();

  const items: MenuProps['items'] = MENU.filter((m) => hasPermission(m.perm)).map((m) => ({
    key: m.key,
    icon: m.icon,
    label: <Link to={m.key}>{m.label}</Link>,
  }));

  const selected = MENU.find((m) => location.pathname.startsWith(m.key))?.key;

  return (
    <Layout style={{ minHeight: '100vh' }}>
      <Sider breakpoint="lg" collapsedWidth={0} theme="light" className="border-r border-slate-200">
        <Link to="/admin" className="block px-6 py-5 text-lg font-bold text-teal-700">
          TravelSite Admin
        </Link>
        <Menu mode="inline" items={items} selectedKeys={selected ? [selected] : []} />
      </Sider>

      <Layout>
        <Header className="flex items-center justify-end gap-3 border-b border-slate-200 !bg-white !px-6">
          <span className="text-sm text-slate-600">{user?.displayName}</span>
          <LinkButton to="/" icon={<HomeOutlined />}>
            Trang chủ
          </LinkButton>
          <Button
            icon={<LogoutOutlined />}
            onClick={async () => {
              await logout();
              navigate('/');
            }}
          >
            Đăng xuất
          </Button>
        </Header>

        <Content className="p-6">
          <Outlet />
        </Content>
      </Layout>
    </Layout>
  );
}

/** Vào /admin thì chuyển tới mục quản trị đầu tiên mà người dùng có quyền. */
export function AdminHome() {
  const { hasPermission } = useAuth();
  const first = MENU.find((m) => hasPermission(m.perm));

  if (!first) {
    return <p className="text-slate-600">Tài khoản của bạn chưa được giao mục quản trị nào.</p>;
  }

  return <Navigate to={first.key} replace />;
}
