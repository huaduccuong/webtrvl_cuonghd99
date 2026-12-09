import { Navigate, Outlet, useLocation } from 'react-router';
import { useAuth } from '../../features/auth/useAuth';
import { PageSpinner } from '../ui/PageSpinner';

/** Chặn các route bên trong: chưa đăng nhập thì chuyển tới /dang-nhap, đăng nhập xong quay lại đúng trang. */
export function RequireAuth() {
  const { user, loading } = useAuth();
  const location = useLocation();

  if (loading) return <PageSpinner />;

  return user ? <Outlet /> : <Navigate to="/dang-nhap" state={{ from: location }} replace />;
}
