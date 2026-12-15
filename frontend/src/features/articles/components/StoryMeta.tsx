import { ClockCircleOutlined } from '@ant-design/icons';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { localDate } from '../../../common/i18n/format';

export function StoryMeta({ date, author }: { date?: string | null; author?: string }) {
  const { locale } = useLocale();
  if (!date && !author) return null;
  return (
    <div className="story-meta">
      {author && <span>{author}</span>}
      {date && <time dateTime={date}><ClockCircleOutlined aria-hidden="true" /> {localDate(date, locale)}</time>}
    </div>
  );
}
