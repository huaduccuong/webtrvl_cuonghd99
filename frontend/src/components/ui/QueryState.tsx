import { CompassOutlined, ReloadOutlined } from '@ant-design/icons';
import { Button, Skeleton } from 'antd';
import { useLocale } from '../../common/i18n/LocaleProvider';

export function QueryState({ loading, error, retry, empty }: {
  loading?: boolean;
  error?: boolean;
  retry?: () => void;
  empty?: string;
}) {
  const { t } = useLocale();
  if (loading) return <div className="query-state" role="status" aria-label={t('loading')}><Skeleton active paragraph={{ rows: 4 }} /></div>;
  return (
    <div className="query-state query-state-message" role={error ? 'alert' : 'status'}>
      <CompassOutlined aria-hidden="true" />
      <p>{error ? t('loadError') : empty ?? t('noStories')}</p>
      {error && retry && <Button icon={<ReloadOutlined />} onClick={retry}>{t('retry')}</Button>}
    </div>
  );
}
