import { Descriptions, Tag } from 'antd';
import { useLocale } from '../../common/i18n/LocaleProvider';
import { useAuth } from '../auth/useAuth';

/** Trang tài khoản: ví dụ một màn chỉ cần đăng nhập, không cần quyền riêng. */
export function ProfilePage() {
  const { t } = useLocale();
  const { user } = useAuth();
  if (!user) return null;

  return (
    <div className="profile-page mx-auto max-w-2xl space-y-6">
      <h1 className="text-2xl font-bold">{t('account')}</h1>
      <Descriptions
        bordered
        column={1}
        items={[
          { key: 'name', label: t('displayName'), children: user.displayName },
          { key: 'email', label: 'Email', children: user.email },
          {
            key: 'roles',
            label: t('roles'),
            children: user.roles.map((r) => (
              <Tag key={r} color="blue">
                {r}
              </Tag>
            )),
          },
          {
            key: 'perms',
            label: t('permissions'),
            children:
              user.permissions.length > 0
                ? user.permissions.map((p) => <Tag key={p}>{p}</Tag>)
                : t('reader'),
          },
        ]}
      />
    </div>
  );
}
