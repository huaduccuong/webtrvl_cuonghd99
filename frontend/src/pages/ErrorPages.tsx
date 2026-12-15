import { Result } from 'antd';
import { LinkButton } from '../components/ui/LinkButton';
import { useLocale } from '../common/i18n/LocaleProvider';

export function ForbiddenPage() {
  const { t } = useLocale();
  return (
    <Result
      status="403"
      title="403"
      subTitle={t('forbidden')}
      extra={
        <LinkButton to="/" type="primary">
          {t('backHome')}
        </LinkButton>
      }
    />
  );
}

export function NotFoundPage() {
  const { t } = useLocale();
  return (
    <Result
      status="404"
      title="404"
      subTitle={t('notFound')}
      extra={
        <LinkButton to="/" type="primary">
          {t('backHome')}
        </LinkButton>
      }
    />
  );
}
