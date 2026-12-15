import { EditOutlined, PlusOutlined } from '@ant-design/icons';
import { App, Button, Form, Input, InputNumber, Modal, Space, Switch, Tag } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link } from 'react-router';
import { PageIntro } from '../../components/ui/PageIntro';
import { QueryState } from '../../components/ui/QueryState';
import { getErrorMessage } from '../../utils/errors';
import type { Category } from '../articles/types';
import { P } from '../auth/permissions';
import { useAuth } from '../auth/useAuth';
import { adminCategoriesApi, type CategoryForm } from './api';
import { AdminTable } from './AdminTable';

const initial: CategoryForm = { name: '', description: null, sortOrder: 100, isActive: true, isReviewCategory: true };

export function CategoryManagePage() {
  const [editor, setEditor] = useState<Category | 'new' | null>(null);
  const [form] = Form.useForm<CategoryForm>();
  const { message } = App.useApp();
  const client = useQueryClient();
  const { hasPermission } = useAuth();
  const canEdit = hasPermission(P.ArticlePublish);
  const categories = useQuery({ queryKey: ['admin', 'categories'], queryFn: adminCategoriesApi.list });
  const save = useMutation({
    mutationFn: (values: CategoryForm) => adminCategoriesApi.save(values, editor && editor !== 'new' ? editor.id : undefined),
    onSuccess: async () => {
      setEditor(null);
      message.success('Đã lưu chuyên mục');
      await Promise.all([
        client.invalidateQueries({ queryKey: ['categories'] }),
        client.invalidateQueries({ queryKey: ['admin', 'categories'] }),
        client.invalidateQueries({ queryKey: ['articles'] }),
        client.invalidateQueries({ queryKey: ['admin', 'articles'] }),
      ]);
    },
    onError: (error) => message.error(getErrorMessage(error)),
  });

  const edit = (category: Category | 'new') => {
    form.setFieldsValue(category === 'new' ? { ...initial, slug: '' } : category);
    setEditor(category);
  };

  const categoryLinks = (category: Category) => (
    <>
      <Link to={`/admin/bai-viet?chuyen-muc=${encodeURIComponent(category.slug)}`}>Xem danh sách</Link>
      {category.isActive && category.isReviewCategory && <Link to={`/admin/bai-viet/moi?categoryId=${category.id}`}>Tạo review</Link>}
    </>
  );

  return (
    <>
      <PageIntro title="Chuyên mục" description="Quản lý danh mục sản phẩm, thứ tự điều hướng và các bài review trong từng danh mục."
        actions={canEdit && <Space wrap>
          <Link to="/admin/bo-cuc">Bố cục trang chủ</Link>
          <Button type="primary" icon={<PlusOutlined />} onClick={() => edit('new')}>Tạo chuyên mục</Button>
        </Space>} />
      <section className="admin-panel admin-table-panel" aria-label="Danh sách chuyên mục">
        {categories.isError ? <QueryState error retry={() => void categories.refetch()} /> : (
          <AdminTable<Category> loading={categories.isPending} dataSource={categories.data}
            mobileItem={(category) => (
              <>
                <div className="admin-table-title"><strong>{category.name}</strong><small>{category.description}</small></div>
                <div className="admin-mobile-meta">
                  <Tag color={category.isActive ? 'green' : 'default'}>{category.isActive ? 'Hiện' : 'Ẩn'}</Tag>
                  <span>{category.isReviewCategory ? 'Sản phẩm' : 'Du lịch'} · Thứ tự {category.sortOrder}</span>
                </div>
                <div className="admin-mobile-actions">
                  {categoryLinks(category)}
                  {canEdit && <Button icon={<EditOutlined />} onClick={() => edit(category)}>Sửa</Button>}
                </div>
              </>
            )}
            pagination={false} scroll={{ x: 635 }} columns={[
              { title: 'Tên chuyên mục', dataIndex: 'name', render: (name: string, item) => (
                <div className="admin-table-title"><strong>{name}</strong><small>{item.description}</small></div>
              ) },
              { title: 'Đường dẫn', dataIndex: 'slug', render: (slug: string) => <Link to={`/chuyen-muc/${slug}`}>/{slug}</Link> },
              { title: 'Thứ tự', dataIndex: 'sortOrder', width: 85 },
              { title: 'Loại', dataIndex: 'isReviewCategory', width: 105, render: (review: boolean) => review ? 'Sản phẩm' : 'Du lịch' },
              { title: 'Điều hướng', dataIndex: 'isActive', width: 104, render: (active: boolean) => <Tag color={active ? 'green' : 'default'}>{active ? 'Hiện' : 'Ẩn'}</Tag> },
              { title: 'Bài viết', render: (_, category) => (
                <Space wrap>{categoryLinks(category)}</Space>
              ) },
              ...(canEdit ? [{
                title: 'Thao tác', width: 95, render: (_: unknown, category: Category) => <Button size="small" icon={<EditOutlined />} onClick={() => edit(category)}>Sửa</Button>,
              }] : []),
            ]} />
        )}
      </section>
      <Modal title={editor === 'new' ? 'Tạo chuyên mục' : 'Sửa chuyên mục'} open={editor !== null} onCancel={() => setEditor(null)}
        onOk={() => form.submit()} okText="Lưu chuyên mục" cancelText="Hủy" confirmLoading={save.isPending} closable={!save.isPending} maskClosable={!save.isPending} forceRender>
        <Form form={form} layout="vertical" onFinish={(values) => save.mutate(values)}>
          <Form.Item name="name" label="Tên chuyên mục" rules={[{ required: true, whitespace: true, min: 2, max: 100 }]}><Input maxLength={100} /></Form.Item>
          <Form.Item name="slug" label="Đường dẫn" extra={editor === 'new' ? 'Để trống để tạo từ tên chuyên mục.' : undefined}>
            <Input maxLength={100} disabled={editor !== 'new'} />
          </Form.Item>
          <Form.Item name="description" label="Mô tả"><Input.TextArea maxLength={300} showCount rows={3} /></Form.Item>
          <Form.Item name="sortOrder" label="Thứ tự hiển thị" rules={[{ required: true }]}><InputNumber min={0} max={9999} precision={0} /></Form.Item>
          <Form.Item name="isReviewCategory" label="Chuyên mục sản phẩm" valuePropName="checked"><Switch /></Form.Item>
          <Form.Item name="isActive" label="Hiện trên thanh điều hướng" valuePropName="checked"><Switch /></Form.Item>
        </Form>
      </Modal>
    </>
  );
}
