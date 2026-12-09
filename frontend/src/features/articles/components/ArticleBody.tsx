import { BulbOutlined } from '@ant-design/icons';
import type { ContentBlock } from '../types';

/** Hiển thị nội dung bài viết dạng khối. Mỗi loại khối một cách hiển thị. */
export function ArticleBody({ blocks }: { blocks: ContentBlock[] }) {
  return (
    <div className="space-y-4 text-[17px] leading-8 text-slate-800">
      {blocks.map((block, i) => (
        <Block key={i} block={block} />
      ))}
    </div>
  );
}

function Block({ block }: { block: ContentBlock }) {
  switch (block.type) {
    case 'heading':
      return <h2 className="pt-4 text-2xl font-bold text-slate-900">{block.text}</h2>;
    case 'paragraph':
      return <p className="whitespace-pre-line">{block.text}</p>;
    case 'tip':
      return (
        <div className="flex gap-3 rounded-lg border border-amber-200 bg-amber-50 p-4 text-base">
          <BulbOutlined className="mt-1 text-amber-500" />
          <p className="whitespace-pre-line">{block.text}</p>
        </div>
      );
    case 'image':
      return (
        <figure>
          <img src={block.url} alt={block.caption ?? ''} className="w-full rounded-lg" loading="lazy" />
          {block.caption && <figcaption className="mt-2 text-center text-sm text-slate-500">{block.caption}</figcaption>}
        </figure>
      );
    case 'video':
      return (
        <figure>
          <div className="aspect-video overflow-hidden rounded-lg">
            <iframe
              className="h-full w-full"
              src={`https://www.youtube-nocookie.com/embed/${encodeURIComponent(block.youtubeId)}`}
              title={block.caption ?? 'Video'}
              allowFullScreen
            />
          </div>
          {block.caption && <figcaption className="mt-2 text-center text-sm text-slate-500">{block.caption}</figcaption>}
        </figure>
      );
    default:
      return null;
  }
}
