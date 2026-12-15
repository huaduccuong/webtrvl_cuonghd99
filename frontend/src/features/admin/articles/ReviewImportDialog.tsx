import { Alert, Input, Modal } from 'antd';
import { useState } from 'react';
import { z } from 'zod';

const webUrl = z.string().trim().max(1000).url().regex(/^https?:\/\//i);
const textBlock = z.object({
  type: z.enum(['introduction', 'pros', 'cons', 'verdict', 'heading', 'paragraph', 'tip']),
  text: z.string().trim().min(1).max(20000),
});
const block = z.union([
  textBlock,
  z.object({ type: z.literal('image'), url: webUrl, caption: z.string().max(500).optional() }),
  z.object({ type: z.literal('video'), youtubeId: z.string().regex(/^[a-zA-Z0-9_-]{11}$/), caption: z.string().max(500).optional() }),
  z.object({ type: z.literal('affiliate'), url: webUrl, text: z.string().trim().min(1).max(160) }),
]);
const reviewImport = z.object({
  title: z.string().trim().min(5).max(300),
  summary: z.string().max(1000).optional(),
  coverImageUrl: webUrl.optional(),
  review: z.object({
    productName: z.string().trim().min(1).max(200),
    sources: z.array(z.object({ title: z.string().trim().min(1).max(200), url: webUrl, note: z.string().max(500).optional() })).max(20).default([]),
    offers: z.array(z.object({
      marketplace: z.enum(['shopee', 'tiktok-shop']),
      title: z.string().trim().min(1).max(200),
      affiliateUrl: webUrl,
      code: z.string().max(100).optional(),
      terms: z.string().max(500).optional(),
      sourceUrl: webUrl.optional(),
      startsAt: z.iso.datetime({ offset: true }).optional(),
      endsAt: z.iso.datetime({ offset: true }).optional(),
    })).max(20).default([]),
  }),
  content: z.array(block).min(1).max(200),
}).superRefine((data, context) => {
  for (const type of ['introduction', 'pros', 'cons', 'verdict']) {
    if (data.content.filter((item) => item.type === type).length > 1) {
      context.addIssue({ code: 'custom', path: ['content'], message: `Mục ${type} chỉ được xuất hiện một lần.` });
    }
  }
});

export type ImportedReview = z.output<typeof reviewImport>;

const example = JSON.stringify({
  title: 'Review tai nghe không dây',
  summary: 'Trải nghiệm sử dụng và các điểm cần cân nhắc trước khi mua.',
  review: { productName: 'Tai nghe không dây', sources: [], offers: [] },
  content: [
    { type: 'introduction', text: 'Giới thiệu sản phẩm và đối tượng sử dụng.' },
    { type: 'pros', text: 'Nêu ưu điểm từ trải nghiệm hoặc nguồn đã kiểm tra.' },
    { type: 'cons', text: 'Nêu các hạn chế.' },
    { type: 'verdict', text: 'Tổng kết sản phẩm phù hợp với ai.' },
  ],
}, null, 2);

export function ReviewImportDialog({ close, apply }: { close: () => void; apply: (data: ImportedReview) => void }) {
  const [text, setText] = useState('');
  const [error, setError] = useState('');

  function submit() {
    let parsed: unknown;
    try { parsed = JSON.parse(text); }
    catch { setError('Nội dung chưa đúng cú pháp JSON. Hãy kiểm tra dấu ngoặc và dấu phẩy.'); return; }
    const result = reviewImport.safeParse(parsed);
    if (!result.success) {
      const issue = result.error.issues[0];
      setError(`${issue.path.join('.') || 'Dữ liệu'}: ${issue.message}`);
      return;
    }
    apply(result.data);
  }

  return (
    <Modal open title="Nhập bài review từ JSON" onCancel={close} onOk={submit} okText="Điền vào trình soạn" cancelText="Hủy" width={740}>
      <p>Dữ liệu nhập sẽ thay nội dung đang soạn. Bạn có thể kiểm tra và chọn danh mục trước khi lưu nháp.</p>
      {error && <Alert type="error" message={error} showIcon className="my-3" />}
      <Input.TextArea aria-label="Dữ liệu review JSON" rows={15} maxLength={300000} value={text} placeholder={example}
        onChange={(event) => { setText(event.target.value); setError(''); }} />
      <button type="button" className="outline-action mt-3" onClick={() => { setText(example); setError(''); }}>Nạp JSON mẫu</button>
    </Modal>
  );
}
