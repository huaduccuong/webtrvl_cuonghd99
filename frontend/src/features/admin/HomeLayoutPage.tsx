import { ArrowDownOutlined, ArrowUpOutlined, DeleteOutlined, EyeOutlined, PlusOutlined, SaveOutlined } from '@ant-design/icons';
import { App, Button, Card, Input, InputNumber, Modal, Select, Space, Switch } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link } from 'react-router';
import { PageIntro } from '../../components/ui/PageIntro';
import { QueryState } from '../../components/ui/QueryState';
import { HomeContent } from '../../pages/HomePage';
import { getErrorMessage } from '../../utils/errors';
import { homeLayoutKey, homeSectionLabels, saveHomeLayout, useHomeLayout, type HomeLayout, type HomeSection, type HomeSectionKind } from '../home/layout';
import { adminCategoriesApi } from './api';

export function HomeLayoutPage() {
  const layout = useHomeLayout();
  if (!layout.data) return <QueryState loading={layout.isPending} error={layout.isError} retry={() => void layout.refetch()} />;
  return <HomeLayoutEditor initial={layout.data} />;
}

function HomeLayoutEditor({ initial }: { initial: HomeLayout }) {
  const client = useQueryClient();
  const { message } = App.useApp();
  const [saved, setSaved] = useState(initial);
  const [sections, setSections] = useState(initial.sections);
  const [preview, setPreview] = useState(false);
  const categories = useQuery({ queryKey: ['admin', 'categories'], queryFn: adminCategoriesApi.list });
  const activeCategories = (categories.data ?? []).filter((category) => category.isActive && category.isReviewCategory);
  const save = useMutation({
    mutationFn: () => saveHomeLayout({ revision: saved.revision, sections }),
    onSuccess: (data) => {
      setSaved(data);
      setSections(data.sections);
      client.setQueryData(homeLayoutKey, data);
      message.success('Đã cập nhật bố cục trang chủ');
    },
    onError: (error) => message.error(getErrorMessage(error)),
  });

  const change = (index: number, patch: Partial<HomeSection>) =>
    setSections((items) => items.map((section, position) => position === index ? { ...section, ...patch } : section));

  const move = (index: number, direction: -1 | 1) => {
    setSections((items) => {
      const next = [...items];
      const target = index + direction;
      [next[index], next[target]] = [next[target], next[index]];
      return next;
    });
  };

  const kinds = (Object.keys(homeSectionLabels) as HomeSectionKind[]).filter((kind) =>
    kind === 'category' ? activeCategories.length > 0 : !sections.some((section) => section.kind === kind));
  const dirty = sections !== saved.sections;

  return (
    <>
      <PageIntro title="Bố cục trang chủ" description="Chọn các phần hiển thị và sắp xếp theo thứ tự xuất hiện trên trang chủ."
        actions={<Space wrap>
          <Link to="/admin/chuyen-muc">Quản lý danh mục</Link>
          <Button icon={<EyeOutlined />} onClick={() => setPreview(true)}>Xem trước</Button>
          <Button type="primary" icon={<SaveOutlined />} loading={save.isPending} disabled={!dirty} onClick={() => save.mutate()}>Lưu và áp dụng</Button>
        </Space>} />
      <div className="grid max-w-4xl gap-4">
        {sections.map((section, index) => (
          <Card key={index} className="layout-section-card" size="small" title={homeSectionLabels[section.kind]} extra={
            <Space wrap>
              <Switch aria-label="Hiện phần này" checked={section.enabled} disabled={save.isPending} onChange={(enabled) => change(index, { enabled })} />
              <Button icon={<ArrowUpOutlined />} aria-label="Chuyển lên" disabled={index === 0 || save.isPending} onClick={() => move(index, -1)} />
              <Button icon={<ArrowDownOutlined />} aria-label="Chuyển xuống" disabled={index === sections.length - 1 || save.isPending} onClick={() => move(index, 1)} />
              <Button danger icon={<DeleteOutlined />} aria-label="Bỏ phần khỏi bố cục" disabled={save.isPending}
                onClick={() => setSections((items) => items.filter((_, position) => position !== index))} />
            </Space>
          }>
            <div className="grid gap-3 sm:grid-cols-2">
              <label>Tiêu đề <Input maxLength={100} value={section.title ?? ''} disabled={save.isPending}
                placeholder="Dùng tiêu đề mặc định" onChange={(event) => change(index, { title: event.target.value })} /></label>
              {section.kind === 'hero' && <>
                <label>URL ảnh bìa <Input maxLength={1000} value={section.imageUrl ?? ''} disabled={save.isPending}
                  placeholder="https://…" onChange={(event) => change(index, { imageUrl: event.target.value })} /></label>
                <label className="sm:col-span-2">Giới thiệu <Input.TextArea maxLength={300} value={section.description ?? ''} disabled={save.isPending}
                  onChange={(event) => change(index, { description: event.target.value })} /></label>
              </>}
              {section.kind === 'category' && <div>
                <label htmlFor={`home-category-${index}`}>Danh mục sản phẩm</label>
                <Select id={`home-category-${index}`} className="w-full" value={section.categorySlug ?? undefined}
                  disabled={save.isPending} loading={categories.isPending} placeholder="Chọn danh mục"
                  options={activeCategories.map(({ slug, name }) => ({ value: slug, label: name }))}
                  onChange={(categorySlug) => change(index, { categorySlug })} />
              </div>}
              {section.kind !== 'hero' && section.kind !== 'categories' && <label>Số bài hiển thị <InputNumber
                className="w-full" min={1} max={12} precision={0} value={section.limit ?? 6} disabled={save.isPending}
                onChange={(limit) => change(index, { limit })} /></label>}
            </div>
          </Card>
        ))}
        <Select aria-label="Thêm phần vào trang chủ" value={null} suffixIcon={<PlusOutlined />} placeholder="Thêm phần hiển thị"
          disabled={sections.length >= 12 || save.isPending}
          options={kinds.map((kind) => ({ value: kind, label: homeSectionLabels[kind] }))}
          onChange={(kind: HomeSectionKind) => setSections((items) => [...items, { kind, enabled: true }])} />
      </div>
      <Modal title="Xem trước trang chủ" open={preview} onCancel={() => setPreview(false)} width={1100} footer={null} destroyOnHidden>
        <HomeContent sections={sections} />
      </Modal>
    </>
  );
}
