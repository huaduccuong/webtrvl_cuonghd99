import { BulbOutlined } from '@ant-design/icons';
import type { ContentBlock } from '../types';

/** Hiển thị nội dung bài viết dạng khối. Mỗi loại khối một cách hiển thị. */
export function ArticleBody({ blocks, outline = false }: { blocks: ContentBlock[]; outline?: boolean }) {
  return (
    <div className="article-copy">
      {blocks.map((block, i) => (
        <Block key={i} block={block} headingId={outline ? `muc-${i + 1}` : undefined} />
      ))}
    </div>
  );
}

function Block({ block, headingId }: { block: ContentBlock; headingId?: string }) {
  switch (block.type) {
    case 'heading':
      return <h2 id={headingId}>{block.text}</h2>;
    case 'paragraph':
      return <p className="whitespace-pre-line">{block.text}</p>;
    case 'tip':
      return (
        <div className="article-tip">
          <BulbOutlined aria-hidden="true" />
          <p className="whitespace-pre-line">{block.text}</p>
        </div>
      );
    case 'image':
      return (
        <figure>
          <img src={block.url} alt={block.caption ?? ''} className="w-full rounded-lg" loading="lazy" decoding="async" />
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
              loading="lazy"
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
