import { Descriptions, Tag } from 'antd';
import { useAuth } from '../auth/useAuth';

/** Trang tài khoản: ví dụ một màn chỉ cần đăng nhập, không cần quyền riêng. */
export function ProfilePage() {
  const { user } = useAuth();
  if (!user) return null;

  return (
    <div className="mx-auto max-w-2xl space-y-6">
      <h1 className="text-2xl font-bold">Tài khoản của tôi</h1>
      <Descriptions
        bordered
        column={1}
        items={[
          { key: 'name', label: 'Tên hiển thị', children: user.displayName },
          { key: 'email', label: 'Email', children: user.email },
          {
            key: 'roles',
            label: 'Vai trò',
            children: user.roles.map((r) => (
              <Tag key={r} color="blue">
                {r}
              </Tag>
            )),
          },
          {
            key: 'perms',
            label: 'Quyền',
            children:
              user.permissions.length > 0
                ? user.permissions.map((p) => <Tag key={p}>{p}</Tag>)
                : 'Người dùng thường (đọc, bình luận, đánh giá)',
          },
        ]}
      />
    </div>
  );
}
