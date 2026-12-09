import { createBrowserRouter } from 'react-router';
import { RequireAuth } from '../components/guards/RequireAuth';
import { RequirePermission } from '../components/guards/RequirePermission';
import { ProfilePage } from '../features/account/ProfilePage';
import { ArticleEditorPage } from '../features/admin/articles/ArticleEditorPage';
import { ArticleManagePage } from '../features/admin/articles/ArticleManagePage';
import { UserManagePage } from '../features/admin/users/UserManagePage';
import { ArticleDetailPage } from '../features/articles/pages/ArticleDetailPage';
import { LoginPage } from '../features/auth/pages/LoginPage';
import { RegisterPage } from '../features/auth/pages/RegisterPage';
import { ADMIN_PERMISSIONS, P } from '../features/auth/permissions';
import { AdminHome, AdminLayout } from '../layouts/AdminLayout';
import { PublicLayout } from '../layouts/PublicLayout';
import { ForbiddenPage, NotFoundPage } from '../pages/ErrorPages';
import { HomePage } from '../pages/HomePage';

// Toàn bộ route và quyền của từng màn hình nằm ở đây: nhìn một file là biết màn nào cần quyền gì.
export const router = createBrowserRouter([
  {
    // Trang công khai cho người đọc
    element: <PublicLayout />,
    children: [
      { path: '/', element: <HomePage /> },
      { path: '/bai-viet/:slug', element: <ArticleDetailPage /> },
      { path: '/dang-nhap', element: <LoginPage /> },
      { path: '/dang-ky', element: <RegisterPage /> },
      { path: '/403', element: <ForbiddenPage /> },

      // Cần đăng nhập
      {
        element: <RequireAuth />,
        children: [{ path: '/tai-khoan', element: <ProfilePage /> }],
      },

      { path: '*', element: <NotFoundPage /> },
    ],
  },
  {
    // Khu quản trị: cần đăng nhập + có ít nhất một quyền quản trị
    element: <RequireAuth />,
    children: [
      {
        element: <RequirePermission anyOf={ADMIN_PERMISSIONS} />,
        children: [
          {
            path: '/admin',
            element: <AdminLayout />,
            children: [
              { index: true, element: <AdminHome /> },
              {
                element: <RequirePermission perm={P.ArticleManage} />,
                children: [
                  { path: 'bai-viet', element: <ArticleManagePage /> },
                  { path: 'bai-viet/:id', element: <ArticleEditorPage /> },
                ],
              },
              {
                element: <RequirePermission perm={P.UserManage} />,
                children: [{ path: 'nguoi-dung', element: <UserManagePage /> }],
              },
            ],
          },
        ],
      },
    ],
  },
]);
