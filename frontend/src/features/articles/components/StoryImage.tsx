import { PictureOutlined } from '@ant-design/icons';
import { useState } from 'react';

interface StoryImageProps {
  src?: string | null;
  alt?: string;
  eager?: boolean;
  className?: string;
}

export function StoryImage({ src, alt = '', eager, className }: StoryImageProps) {
  const [failedSource, setFailedSource] = useState<string>();
  return (
    <span className={`story-image ${className ?? ''}`}>
      {src && failedSource !== src ? (
        <img src={src} alt={alt} loading={eager ? 'eager' : 'lazy'} fetchPriority={eager ? 'high' : 'auto'} decoding="async"
          onError={() => setFailedSource(src)} />
      ) : <PictureOutlined aria-hidden="true" />}
    </span>
  );
}
