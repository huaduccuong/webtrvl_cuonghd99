import type { ReactNode } from 'react';
import { useAuth } from '../../features/auth/useAuth';

/** Chỉ hiện phần bên trong khi người dùng có quyền. Ví dụ: <Can perm={P.ArticlePublish}><Button/></Can> */
export function Can({ perm, children, fallback = null }: { perm: string; children: ReactNode; fallback?: ReactNode }) {
  const { hasPermission } = useAuth();
  return <>{hasPermission(perm) ? children : fallback}</>;
}
