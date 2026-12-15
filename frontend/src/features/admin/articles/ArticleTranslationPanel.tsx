import { EditOutlined, GlobalOutlined, RobotOutlined, SaveOutlined, SyncOutlined } from '@ant-design/icons';
import { App, Alert, Button, Card, Input, Modal, Popconfirm, Select, Space, Tag } from 'antd';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { http } from '../../../api/http';
import { allLocales, locales, originalLocale, type Locale } from '../../../common/i18n/locales';
import { QueryState } from '../../../components/ui/QueryState';
import { getErrorMessage } from '../../../utils/errors';
import { ArticleBody } from '../../articles/components/ArticleBody';
import type { ContentBlock } from '../../articles/types';
import { P } from '../../auth/permissions';
import { useAuth } from '../../auth/useAuth';
import type { ArticleEditItem } from '../api';

type TranslationLocale = Exclude<Locale, typeof originalLocale>;

interface TranslationFields {
  title: string;
  summary: string | null;
  content: ContentBlock[];
  sourceVersion: number;
}

interface TranslationDraft extends TranslationFields {
  publishedSourceVersion: number | null;
  rowVer: string;
}

interface TranslationWorkspace {
  draft: TranslationDraft | null;
  sourceVersion: number;
  machineAvailable: boolean;
}

const options = allLocales.filter((locale) => locale !== originalLocale).map((locale) => ({ value: locale, label: locales[locale].name }));

function emptyTranslation(article: ArticleEditItem): TranslationFields {
  return {
    title: '', summary: null, sourceVersion: article.version,
    content: article.content.map((block) => 'text' in block ? { ...block, text: '' } : { ...block, caption: '' }),
  };
}

export function ArticleTranslationPanel({ article, originalDirty }: { article: ArticleEditItem; originalDirty: boolean }) {
  const [open, setOpen] = useState(false);
  const [language, setLanguage] = useState<TranslationLocale>('en');
  const [dirty, setDirty] = useState(false);
  const [busy, setBusy] = useState(false);
  const { modal } = App.useApp();

  const discardOr = (action: () => void) => {
    if (!dirty) { action(); return; }
    modal.confirm({
      title: 'Bỏ những thay đổi chưa lưu của bản dịch?',
      okText: 'Bỏ thay đổi', cancelText: 'Tiếp tục sửa', okType: 'danger',
      onOk: () => { setDirty(false); action(); },
    });
  };

  return <>
    <Card title="Bản dịch" extra={<GlobalOutlined />}>
      <p className="editor-hint">Soạn, xem trước và xuất bản từng ngôn ngữ từ bài gốc tiếng Việt.</p>
      <Button className="mt-3" icon={<EditOutlined />} onClick={() => setOpen(true)}>Quản lý bản dịch</Button>
    </Card>
    <Modal title="Bản dịch bài viết" open={open} onCancel={() => discardOr(() => setOpen(false))}
      width={900} footer={null} destroyOnHidden maskClosable={!busy} closable={!busy} keyboard={!busy}
      styles={{ body: { maxHeight: '76vh', overflowY: 'auto', paddingInline: 2 } }}>
      <div className="translation-editor-heading">
        <label htmlFor="translation-language">Ngôn ngữ đích</label>
        <Select<TranslationLocale> id="translation-language" value={language} options={options}
          disabled={busy} onChange={(value) => discardOr(() => setLanguage(value))} />
      </div>
      {originalDirty && <Alert className="mb-3" type="info" showIcon title="Bản dịch dùng nội dung bài gốc đã lưu lần gần nhất." />}
      <TranslationLanguageEditor key={`${article.id}:${article.version}:${language}`} article={article} language={language}
        onDirty={setDirty} onBusy={setBusy} />
    </Modal>
  </>;
}

function TranslationLanguageEditor({ article, language, onDirty, onBusy }: {
  article: ArticleEditItem;
  language: TranslationLocale;
  onDirty: (value: boolean) => void;
  onBusy: (value: boolean) => void;
}) {
  const path = `/admin/articles/${article.id}/translations/${language}`;
  const key = ['admin', 'translation', article.id, language, article.version] as const;
  const client = useQueryClient();
  const { message, modal } = App.useApp();
  const { hasPermission } = useAuth();
  const [fields, setFields] = useState<TranslationFields>();
  const [preview, setPreview] = useState(false);
  const workspace = useQuery({ queryKey: key, queryFn: () => http.get<TranslationWorkspace>(path).then((r) => r.data),
    refetchOnWindowFocus: false, refetchOnReconnect: false });
  const draft = workspace.data?.draft;
  const current = fields ?? draft ?? emptyTranslation(article);
  const sourceVersion = workspace.data?.sourceVersion ?? article.version;
  const canPublish = hasPermission(P.ArticlePublish);

  const update = (value: TranslationFields) => {
    setFields(value);
    onDirty(true);
  };
  const cacheDraft = (value: TranslationDraft) => {
    client.setQueryData<TranslationWorkspace>(key, (data) => data ? { ...data, draft: value } : data);
    setFields(undefined);
    onDirty(false);
  };
  const save = useMutation({
    mutationFn: () => http.put<TranslationDraft>(path, { ...current, sourceVersion, rowVer: draft?.rowVer }).then((r) => r.data),
    onMutate: () => onBusy(true),
    onSettled: () => onBusy(false),
    onSuccess: (value) => { cacheDraft(value); message.success('Đã lưu bản dịch nháp'); },
    onError: (error) => message.error(getErrorMessage(error)),
  });
  const publication = useMutation({
    mutationFn: (published: boolean) => http.put<TranslationDraft>(`${path}/publication`, { published, rowVer: draft?.rowVer }).then((r) => r.data),
    onMutate: () => onBusy(true),
    onSettled: () => onBusy(false),
    onSuccess: async (value) => {
      cacheDraft(value);
      message.success(value.publishedSourceVersion == null ? 'Đã gỡ bản dịch' : 'Đã xuất bản bản dịch');
      await Promise.all([client.invalidateQueries({ queryKey: ['articles'] }), client.invalidateQueries({ queryKey: ['bookmarks'] })]);
    },
    onError: (error) => message.error(getErrorMessage(error)),
  });
  const generate = useMutation({
    mutationFn: () => http.post<TranslationFields>(`${path}/generate`).then((r) => r.data),
    onMutate: () => onBusy(true),
    onSettled: () => onBusy(false),
    onSuccess: update,
    onError: (error) => message.error(getErrorMessage(error)),
  });

  if (!workspace.data) return <QueryState loading={workspace.isPending} error={workspace.isError} retry={() => void workspace.refetch()} />;

  const processing = save.isPending || publication.isPending || generate.isPending;
  const older = current.sourceVersion !== sourceVersion;
  const published = draft?.publishedSourceVersion != null;
  const replace = (title: string, action: () => void) => {
    if (!fields && !draft) { action(); return; }
    modal.confirm({ title, content: 'Nội dung đang sửa sẽ được thay thế trong biểu mẫu. Bản đã lưu vẫn giữ nguyên đến khi bạn bấm Lưu bản nháp.',
      okText: 'Tiếp tục', cancelText: 'Hủy', onOk: action });
  };

  return (
    <div className="translation-editor">
      <div className="translation-editor-actions">
        <Space wrap>
          <Tag color={published ? 'green' : 'default'}>{published ? 'Có bản công khai' : 'Chưa xuất bản'}</Tag>
          <Button size="small" icon={<SyncOutlined />} disabled={processing}
            onClick={() => replace('Dùng lại khung bài gốc?', () => update(emptyTranslation(article)))}>Dùng khung bài gốc</Button>
          {workspace.data.machineAvailable && <Button size="small" icon={<RobotOutlined />} loading={generate.isPending}
            disabled={processing} onClick={() => replace('Tạo nội dung dịch tự động?', () => generate.mutate())}>Dịch tự động</Button>}
        </Space>
        <Button size="small" onClick={() => setPreview(!preview)}>{preview ? 'Quay lại soạn' : 'Xem trước'}</Button>
      </div>
      {older && <Alert type="warning" showIcon title="Bản này dựa trên phiên bản cũ. Hãy đối chiếu nội dung gốc trước khi lưu." />}
      {!workspace.data.machineAvailable && <p className="editor-hint">Bạn có thể nhập thủ công. Nút dịch tự động xuất hiện khi máy chủ đã kết nối dịch vụ dịch.</p>}
      {preview ? <article className="preview-article" lang={language}>
        <h2>{current.title || 'Bản dịch chưa có tiêu đề'}</h2>
        {current.summary && <p className="reading-summary">{current.summary}</p>}
        <ArticleBody blocks={current.content} />
      </article> : <>
        <label className="translation-field">Tiêu đề bản dịch
          <small lang="vi">{article.title}</small>
          <Input lang={language} value={current.title} maxLength={300} disabled={processing} onChange={(event) => update({ ...current, title: event.target.value })} />
        </label>
        <label className="translation-field">Tóm tắt bản dịch
          {article.summary && <small lang="vi">{article.summary}</small>}
          <Input.TextArea lang={language} rows={2} maxLength={1000} value={current.summary ?? ''} disabled={processing}
            onChange={(event) => update({ ...current, summary: event.target.value })} />
        </label>
        {current.content.map((block, index) => {
          const original = article.content[index];
          const source = original && ('text' in original ? original.text : original.caption);
          const value = 'text' in block ? block.text : block.caption ?? '';
          return <label key={index} className="translation-field translation-block">
            {'text' in block ? (block.type === 'heading' ? 'Tiêu đề mục' : 'Nội dung khối') : 'Chú thích ảnh hoặc video'} {index + 1}
            {source && <small lang="vi">{source}</small>}
            <Input.TextArea lang={language} rows={block.type === 'paragraph' ? 3 : 2} disabled={processing} value={value}
              onChange={(event) => update({ ...current, content: current.content.map((item, position) => {
                if (index !== position) return item;
                return 'text' in item ? { ...item, text: event.target.value } : { ...item, caption: event.target.value };
              }) })} />
          </label>;
        })}
      </>}
      <div className="translation-editor-actions">
        <Button type="primary" icon={<SaveOutlined />} loading={save.isPending}
          disabled={!current.title.trim() || processing} onClick={() => save.mutate()}>Lưu bản nháp</Button>
        {canPublish && draft && <Space wrap>
          {published && <Popconfirm title="Gỡ bản dịch khỏi trang đọc?" okText="Gỡ bản dịch" cancelText="Hủy"
            onConfirm={() => publication.mutate(false)}><Button danger disabled={processing || !!fields}>Gỡ bản dịch</Button></Popconfirm>}
          <Popconfirm title="Xuất bản bản dịch đã lưu?" okText="Xuất bản" cancelText="Hủy" onConfirm={() => publication.mutate(true)}>
            <Button disabled={processing || !!fields || older || article.status !== 1}>{published ? 'Cập nhật bản công khai' : 'Xuất bản bản dịch'}</Button>
          </Popconfirm>
        </Space>}
      </div>
      {article.status !== 1 && <p className="editor-hint">Hãy xuất bản bài gốc trước khi công khai bản dịch.</p>}
    </div>
  );
}
