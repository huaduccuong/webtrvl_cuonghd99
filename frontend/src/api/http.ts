import axios, { type AxiosError, type InternalAxiosRequestConfig } from 'axios';
import { config } from '../app/config';
import type { AuthResponse } from '../features/auth/types';

// ---------------------------------------------------------------------------
// Access token chỉ giữ trong bộ nhớ (không lưu localStorage để tránh bị đánh cắp bằng XSS).
// Refresh token nằm trong cookie httpOnly do API đặt, JavaScript không đọc được.
// ---------------------------------------------------------------------------
let accessToken: string | null = null;
const sessionExpiredListeners = new Set<() => void>();

export const setAccessToken = (token: string | null) => {
  accessToken = token;
};

/** AuthProvider đăng ký để biết khi phiên đăng nhập hết hạn hẳn (refresh thất bại). */
export const onSessionExpired = (listener: () => void) => {
  sessionExpiredListeners.add(listener);
  return () => {
    sessionExpiredListeners.delete(listener);
  };
};

/** Axios dùng cho mọi API: tự gắn token, tự làm mới token khi hết hạn. */
export const http = axios.create({
  baseURL: config.apiUrl,
  withCredentials: true,
});

/** Axios riêng cho các lệnh đăng nhập, không qua interceptor để tránh vòng lặp. */
const authHttp = axios.create({
  baseURL: config.apiUrl,
  withCredentials: true,
});

http.interceptors.request.use((req) => {
  if (accessToken) req.headers.Authorization = `Bearer ${accessToken}`;
  return req;
});

// Chỉ cho phép một lần refresh chạy tại một thời điểm: nhiều request cùng bị 401 sẽ dùng chung kết quả.
let refreshPromise: Promise<AuthResponse> | null = null;

export function refreshSession(): Promise<AuthResponse> {
  if (!refreshPromise) {
    refreshPromise = authHttp
      .post<AuthResponse>('/auth/refresh')
      .then((res) => {
        setAccessToken(res.data.accessToken);
        return res.data;
      })
      .finally(() => {
        refreshPromise = null;
      });
  }
  return refreshPromise;
}

export const authApi = {
  login: (email: string, password: string) =>
    authHttp.post<AuthResponse>('/auth/login', { email, password }).then((r) => r.data),
  register: (email: string, password: string, displayName: string) =>
    authHttp.post<AuthResponse>('/auth/register', { email, password, displayName }).then((r) => r.data),
  logout: () => authHttp.post('/auth/logout'),
};

type RetryConfig = InternalAxiosRequestConfig & { _retried?: boolean };

http.interceptors.response.use(
  (res) => res,
  async (error: AxiosError) => {
    const original = error.config as RetryConfig | undefined;

    // Access token hết hạn: làm mới rồi gửi lại request cũ đúng một lần
    if (error.response?.status === 401 && original && !original._retried) {
      original._retried = true;
      try {
        const session = await refreshSession();
        original.headers.Authorization = `Bearer ${session.accessToken}`;
        return http(original);
      } catch {
        setAccessToken(null);
        sessionExpiredListeners.forEach((listener) => listener());
      }
    }

    return Promise.reject(error);
  },
);
