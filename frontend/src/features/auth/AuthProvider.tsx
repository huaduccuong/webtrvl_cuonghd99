import { createContext, useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { authApi, onSessionExpired, refreshSession, setAccessToken } from '../../api/http';
import type { AuthResponse, CurrentUser } from './types';

export interface AuthContextValue {
  user: CurrentUser | null;
  /** true trong lúc đang khôi phục phiên đăng nhập khi mở trang */
  loading: boolean;
  login: (email: string, password: string) => Promise<void>;
  register: (email: string, password: string, displayName: string) => Promise<void>;
  logout: () => Promise<void>;
  hasPermission: (permission: string) => boolean;
  hasAnyPermission: (permissions: string[]) => boolean;
}

export const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient();
  const [user, setUser] = useState<CurrentUser | null>(null);
  const [loading, setLoading] = useState(true);

  const applySession = useCallback((session: AuthResponse) => {
    setAccessToken(session.accessToken);
    setUser(session.user);
  }, []);

  // Mở trang: thử khôi phục phiên từ cookie refresh (nếu người dùng đã đăng nhập trước đó)
  useEffect(() => {
    let cancelled = false;
    refreshSession()
      .then((session) => {
        if (!cancelled) setUser(session.user);
      })
      .catch(() => {
        if (!cancelled) setUser(null);
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, []);

  // Refresh thất bại giữa chừng (hết hạn, bị khoá): coi như đã đăng xuất
  useEffect(() => onSessionExpired(() => setUser(null)), []);

  const login = useCallback(
    async (email: string, password: string) => {
      applySession(await authApi.login(email, password));
      queryClient.invalidateQueries();
    },
    [applySession, queryClient],
  );

  const register = useCallback(
    async (email: string, password: string, displayName: string) => {
      applySession(await authApi.register(email, password, displayName));
      queryClient.invalidateQueries();
    },
    [applySession, queryClient],
  );

  const logout = useCallback(async () => {
    try {
      await authApi.logout();
    } finally {
      setAccessToken(null);
      setUser(null);
      queryClient.clear();
    }
  }, [queryClient]);

  const value = useMemo<AuthContextValue>(
    () => ({
      user,
      loading,
      login,
      register,
      logout,
      hasPermission: (permission) => !!user?.permissions.includes(permission),
      hasAnyPermission: (permissions) => permissions.some((p) => !!user?.permissions.includes(p)),
    }),
    [user, loading, login, register, logout],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}
