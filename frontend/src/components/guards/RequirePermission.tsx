import { Navigate, Outlet } from 'react-router';
import { useAuth } from '../../features/auth/useAuth';

/**
 * Chặn route theo quyền. Đặt bên trong <RequireAuth />.
 * Lưu ý: đây chỉ là ẩn màn hình cho gọn; API mới là nơi kiểm tra quyền thật.
 */
export function RequirePermission({ perm, anyOf }: { perm?: string; anyOf?: string[] }) {
  const { hasPermission, hasAnyPermission } = useAuth();

  const allowed = perm ? hasPermission(perm) : anyOf ? hasAnyPermission(anyOf) : false;

  return allowed ? <Outlet /> : <Navigate to="/403" replace />;
}
