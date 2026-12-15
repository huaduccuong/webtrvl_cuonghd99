import { useState } from 'react';
import { App, Avatar, Button, Input, Modal, Select, Switch, Tag } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { PageIntro } from '../../../components/ui/PageIntro';
import { QueryState } from '../../../components/ui/QueryState';
import { getErrorMessage } from '../../../utils/errors';
import { formatDateTime } from '../../../utils/format';
import { useAuth } from '../../auth/useAuth';
import { adminUsersApi, type UserListItem } from '../api';
import { AdminTable } from '../AdminTable';

/** Quản lý người dùng: khoá/mở tài khoản, gán vai trò. Chỉ người có quyền user.manage vào được. */
export function UserManagePage() {
  const { user: me } = useAuth();
  const { message } = App.useApp();
  const queryClient = useQueryClient();
  const [q, setQ] = useState('');
  const [page, setPage] = useState(1);
  const [editing, setEditing] = useState<UserListItem | null>(null);
  const [selectedRoles, setSelectedRoles] = useState<string[]>([]);

  const { data, isLoading, isError, refetch } = useQuery({
    queryKey: ['admin', 'users', { q, page }],
    queryFn: () => adminUsersApi.list({ q: q || undefined, page, pageSize: 20 }),
  });
  const { data: roles } = useQuery({ queryKey: ['admin', 'roles'], queryFn: adminUsersApi.roles });

  const refresh = () => queryClient.invalidateQueries({ queryKey: ['admin', 'users'] });

  const setActive = useMutation({
    mutationFn: ({ id, isActive }: { id: number; isActive: boolean }) => adminUsersApi.setActive(id, isActive),
    onSuccess: refresh,
    onError: (err) => message.error(getErrorMessage(err)),
  });

  const saveRoles = useMutation({
    mutationFn: () => adminUsersApi.setRoles(editing!.id, selectedRoles),
    onSuccess: () => {
      message.success('Đã cập nhật vai trò. Người dùng sẽ nhận quyền mới trong tối đa 15 phút.');
      setEditing(null);
      refresh();
    },
    onError: (err) => message.error(getErrorMessage(err)),
  });

  const roleName = (code: string) => roles?.find((r) => r.code === code)?.name ?? code;
  const roleTags = (list: string[]) => list.map((code) => (
    <Tag key={code} color={code === 'admin' ? 'red' : code === 'user' ? 'default' : 'blue'}>{roleName(code)}</Tag>
  ));
  const activeSwitch = (user: UserListItem) => (
    <Switch aria-label={`Trạng thái tài khoản ${user.displayName}`} checked={user.isActive} disabled={user.id === me?.id}
      loading={setActive.isPending && setActive.variables?.id === user.id}
      onChange={(checked) => setActive.mutate({ id: user.id, isActive: checked })} />
  );
  const roleButton = (user: UserListItem) => (
    <Button size="small" onClick={() => {
      setEditing(user);
      setSelectedRoles(user.roleList);
    }}>Phân quyền</Button>
  );
  const userIdentity = (user: UserListItem) => (
    <div className="admin-table-story">
      <Avatar style={{ background: 'var(--accent-soft)', color: 'var(--accent)' }}>{user.displayName.charAt(0).toUpperCase()}</Avatar>
      <span className="admin-table-title"><strong>{user.displayName}</strong><small>{user.email}</small></span>
    </div>
  );

  return (
    <>
      <PageIntro title="Người dùng" description="Quản lý trạng thái tài khoản và vai trò truy cập." />
      <section className="admin-panel admin-table-panel" aria-label="Danh sách người dùng">
      <div className="admin-table-tools"><Input.Search
        aria-label="Tìm người dùng"
        placeholder="Tìm theo email hoặc tên"
        allowClear
        className="max-w-sm"
        onSearch={(v) => {
          setQ(v.trim());
          setPage(1);
        }}
      /></div>
      {isError ? <QueryState error retry={() => void refetch()} /> : <AdminTable<UserListItem>
        loading={isLoading}
        scroll={{ x: 820 }}
        dataSource={data?.items}
        mobileItem={(user) => (
          <>
            {userIdentity(user)}
            <div className="admin-mobile-meta">{roleTags(user.roleList)}</div>
            <div className="admin-mobile-meta">Đăng nhập gần nhất · {formatDateTime(user.lastLoginAt)}</div>
            <div className="admin-mobile-actions">
              <span className="admin-mobile-switch">{activeSwitch(user)} Hoạt động</span>
              {roleButton(user)}
            </div>
          </>
        )}
        pagination={{ current: page, pageSize: 20, total: data?.total, onChange: setPage, showSizeChanger: false }}
        columns={[
          { title: 'Người dùng', render: (_, user) => userIdentity(user) },
          {
            title: 'Vai trò',
            dataIndex: 'roleList',
            render: roleTags,
          },
          { title: 'Đăng nhập gần nhất', dataIndex: 'lastLoginAt', width: 170, render: formatDateTime },
          {
            title: 'Hoạt động',
            dataIndex: 'isActive',
            width: 100,
            render: (_, user) => activeSwitch(user),
          },
          {
            title: '',
            width: 120,
            render: (_, user) => roleButton(user),
          },
        ]}
      />}
      </section>

      <Modal
        title={`Phân quyền: ${editing?.displayName ?? ''}`}
        open={!!editing}
        onCancel={() => setEditing(null)}
        onOk={() => saveRoles.mutate()}
        okText="Lưu"
        cancelText="Huỷ"
        confirmLoading={saveRoles.isPending}
        okButtonProps={{ disabled: selectedRoles.length === 0 }}
      >
        <Select
          aria-label="Vai trò tài khoản"
          mode="multiple"
          className="w-full"
          value={selectedRoles}
          onChange={setSelectedRoles}
          options={roles?.map((r) => ({ value: r.code, label: r.name }))}
        />
        <div className="mt-4 space-y-1 text-sm text-slate-600">
          {roles?.map((r) => (
            <div key={r.code}>
              <b>{r.name}</b>: {r.permissions?.split(',').join(', ') || 'đọc, bình luận, đánh giá'}
            </div>
          ))}
        </div>
      </Modal>
    </>
  );
}
