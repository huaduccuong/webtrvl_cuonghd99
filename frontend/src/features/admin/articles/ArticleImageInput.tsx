import { UploadOutlined } from '@ant-design/icons';
import { App, Button, Input } from 'antd';
import { isAxiosError } from 'axios';
import { useEffect, useRef, useState, type ChangeEvent } from 'react';
import { http } from '../../../api/http';
import { getErrorMessage } from '../../../utils/errors';

const accepted = 'image/jpeg,image/png,image/webp,.jpg,.jpeg,.png,.webp';
const maxBytes = 4 * 1024 * 1024;

export function ArticleImageInput({ id, value, onChange, onUploading, disabled = false }: {
  id?: string;
  value?: string;
  onChange?: (value: string) => void;
  onUploading: (uploading: boolean) => void;
  disabled?: boolean;
}) {
  const { message } = App.useApp();
  const fileInput = useRef<HTMLInputElement>(null);
  const request = useRef<AbortController | null>(null);
  const [uploading, setUploading] = useState(false);

  useEffect(() => () => request.current?.abort(), []);

  async function upload(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file || request.current) return;
    if (file.size === 0 || file.size > maxBytes) {
      message.error('Chọn một ảnh có dung lượng tối đa 4 MB.');
      return;
    }
    if (file.type && !['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
      message.error('Chỉ chấp nhận ảnh JPEG, PNG hoặc WebP.');
      return;
    }

    const controller = new AbortController();
    request.current = controller;
    setUploading(true);
    onUploading(true);
    try {
      const response = await http.post<{ url: string }>('/article-images', file, {
        headers: { 'Content-Type': file.type || 'application/octet-stream' },
        signal: controller.signal,
        timeout: 25_000,
      });
      onChange?.(response.data.url);
      message.success('Đã tải ảnh. Lưu bài để áp dụng ảnh.');
    } catch (error) {
      if (!controller.signal.aborted) {
        const status = isAxiosError(error) ? error.response?.status : undefined;
        message.error(getErrorMessage(error, status === 429
          ? 'Đã đạt giới hạn tải ảnh hoặc máy chủ đang bận. Vui lòng thử lại sau.'
          : status === 413 ? 'Ảnh vượt quá giới hạn dung lượng hoặc kích thước.' : 'Không tải được ảnh.'));
      }
    } finally {
      request.current = null;
      if (!controller.signal.aborted) setUploading(false);
      onUploading(false);
    }
  }

  return (
    <div className="grid min-w-0 gap-2">
      <Input id={id} aria-label={id ? undefined : 'Đường dẫn ảnh'} placeholder="https://…" maxLength={1000}
        value={value ?? ''} disabled={disabled || uploading} onChange={(event) => onChange?.(event.target.value)} />
      <input ref={fileInput} type="file" accept={accepted} hidden onChange={(event) => void upload(event)} />
      <Button htmlType="button" className="min-h-11 justify-self-start" icon={<UploadOutlined />} loading={uploading}
        disabled={disabled} onClick={() => fileInput.current?.click()}>Tải ảnh lên</Button>
      <small className="text-sm text-slate-600">JPEG, PNG hoặc WebP · tối đa 4 MB mỗi ảnh</small>
    </div>
  );
}
