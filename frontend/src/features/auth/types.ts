/** Người đang đăng nhập, kèm vai trò và quyền (khớp UserAccess bên C#). */
export interface CurrentUser {
  id: number;
  email: string;
  displayName: string;
  avatarUrl: string | null;
  roles: string[];
  permissions: string[];
}

export interface AuthResponse {
  accessToken: string;
  accessTokenExpiresAt: string;
  user: CurrentUser;
}
