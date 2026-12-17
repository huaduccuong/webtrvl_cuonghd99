import { createBrowserRouter } from 'react-router';
import { RequireAuth } from '../components/guards/RequireAuth';
import { RequirePermission } from '../components/guards/RequirePermission';
import { PageSpinner } from '../components/ui/PageSpinner';
import { ADMIN_PERMISSIONS, P } from '../features/auth/permissions';
import { PublicLayout } from '../layouts/PublicLayout';
import { ForbiddenPage, NotFoundPage } from '../pages/ErrorPages';
import { HomePage } from '../pages/HomePage';
import { NewsPage } from '../pages/NewsPage';

// Toàn bộ route và quyền của từng màn hình nằm ở đây: nhìn một file là biết màn nào cần quyền gì.
export const router = createBrowserRouter([
  {
    // Trang công khai cho người đọc
    element: <PublicLayout />,
    HydrateFallback: PageSpinner,
    children: [
      { path: '/', element: <HomePage /> },
      { path: '/tin-tuc', element: <NewsPage /> },
      { path: '/tim-kiem', element: <NewsPage mode="search" /> },
      { path: '/review', element: <NewsPage mode="reviews" /> },
      { path: '/voucher', element: <NewsPage mode="vouchers" /> },
      { path: '/chuyen-muc/:category', element: <NewsPage mode="category" /> },
      { path: '/bai-viet/:slug', lazy: async () => ({ Component: (await import('../features/articles/pages/ArticleDetailPage')).ArticleDetailPage }) },
      { path: '/dang-nhap', lazy: async () => ({ Component: (await import('../features/auth/pages/LoginPage')).LoginPage }) },
      { path: '/dang-ky', lazy: async () => ({ Component: (await import('../features/auth/pages/RegisterPage')).RegisterPage }) },
      { path: '/403', element: <ForbiddenPage /> },

      // Cần đăng nhập
      {
        element: <RequireAuth />,
        children: [
          { path: '/tai-khoan', lazy: async () => ({ Component: (await import('../features/account/ProfilePage')).ProfilePage }) },
          { path: '/da-luu', lazy: async () => ({ Component: (await import('../features/articles/pages/SavedArticlesPage')).SavedArticlesPage }) },
        ],
      },

      { path: '*', element: <NotFoundPage /> },
    ],
  },
  {
    // Khu quản trị: cần đăng nhập + có ít nhất một quyền quản trị
    element: <RequireAuth />,
    HydrateFallback: PageSpinner,
    children: [
      {
        element: <RequirePermission anyOf={ADMIN_PERMISSIONS} />,
        children: [
          {
            path: '/admin',
            lazy: async () => ({ Component: (await import('../layouts/AdminLayout')).AdminLayout }),
            children: [
              { index: true, lazy: async () => ({ Component: (await import('../features/admin/AdminDashboard')).AdminDashboard }) },
              {
                element: <RequirePermission perm={P.ArticleManage} />,
                children: [
                  { path: 'bo-suu-tap-tiktok', lazy: async () => ({ Component: (await import('../features/admin/TikTokCollectionPage')).TikTokCollectionPage }) },
                  { path: 'bai-viet', lazy: async () => ({ Component: (await import('../features/admin/articles/ArticleManagePage')).ArticleManagePage }) },
                  { path: 'bai-viet/:id', lazy: async () => ({ Component: (await import('../features/admin/articles/ArticleEditorPage')).ArticleEditorPage }) },
                  { path: 'chuyen-muc', lazy: async () => ({ Component: (await import('../features/admin/CategoryManagePage')).CategoryManagePage }) },
                ],
              },
              {
                element: <RequirePermission perm={P.ArticlePublish} />,
                children: [{ path: 'bo-cuc', lazy: async () => ({ Component: (await import('../features/admin/HomeLayoutPage')).HomeLayoutPage }) }],
              },
              {
                element: <RequirePermission perm={P.CommentModerate} />,
                children: [{ path: 'binh-luan', lazy: async () => ({ Component: (await import('../features/admin/CommentModerationPage')).CommentModerationPage }) }],
              },
              {
                element: <RequirePermission perm={P.UserManage} />,
                children: [{ path: 'nguoi-dung', lazy: async () => ({ Component: (await import('../features/admin/users/UserManagePage')).UserManagePage }) }],
              },
              { path: '*', element: <NotFoundPage /> },
            ],
          },
        ],
      },
    ],
  },
]);
