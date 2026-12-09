import { useState } from 'react';
import { App, Button, Input, Modal, Select, Switch, Table, Tag } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { getErrorMessage } from '../../../utils/errors';
import { formatDateTime } from '../../../utils/format';
import { useAuth } from '../../auth/useAuth';
import { adminUsersApi, type UserListItem } from '../api';

/** Quản lý người dùng: khoá/mở tài khoản, gán vai trò. Chỉ người có quyền user.manage vào được. */
export function UserManagePage() {
  const { user: me } = useAuth();
  const { message } = App.useApp();
  const queryClient = useQueryClient();
  const [q, setQ] = useState('');
  const [page, setPage] = useState(1);
  const [editing, setEditing] = useState<UserListItem | null>(null);
  const [selectedRoles, setSelectedRoles] = useState<string[]>([]);

  const { data, isLoading } = useQuery({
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

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-bold">Người dùng</h1>

      <Input.Search
        placeholder="Tìm theo email hoặc tên"
        allowClear
        className="max-w-sm"
        onSearch={(v) => {
          setQ(v.trim());
          setPage(1);
        }}
      />

      <Table<UserListItem>
        rowKey="id"
        loading={isLoading}
        dataSource={data?.items}
        pagination={{ current: page, pageSize: 20, total: data?.total, onChange: setPage, showSizeChanger: false }}
        columns={[
          { title: 'Tên hiển thị', dataIndex: 'displayName' },
          { title: 'Email', dataIndex: 'email' },
          {
            title: 'Vai trò',
            dataIndex: 'roleList',
            render: (list: string[]) =>
              list.map((code) => (
                <Tag key={code} color={code === 'admin' ? 'red' : code === 'user' ? 'default' : 'blue'}>
                  {roleName(code)}
                </Tag>
              )),
          },
          { title: 'Đăng nhập gần nhất', dataIndex: 'lastLoginAt', width: 170, render: formatDateTime },
          {
            title: 'Hoạt động',
            dataIndex: 'isActive',
            width: 100,
            render: (isActive: boolean, u) => (
              <Switch
                checked={isActive}
                disabled={u.id === me?.id}
                loading={setActive.isPending && setActive.variables?.id === u.id}
                onChange={(checked) => setActive.mutate({ id: u.id, isActive: checked })}
              />
            ),
          },
          {
            title: '',
            width: 120,
            render: (_, u) => (
              <Button
                size="small"
                onClick={() => {
                  setEditing(u);
                  setSelectedRoles(u.roleList);
                }}
              >
                Phân quyền
              </Button>
            ),
          },
        ]}
      />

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
    </div>
  );
}
