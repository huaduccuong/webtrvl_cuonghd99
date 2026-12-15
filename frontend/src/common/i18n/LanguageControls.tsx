import { GlobalOutlined } from '@ant-design/icons';
import { Dropdown } from 'antd';
import { allLocales, locales, type Locale } from './locales';
import { useLocale } from './LocaleProvider';
import { translate } from './messages';

export function LanguageMenu({ onSelect }: { onSelect: (locale: Locale) => void }) {
  const { locale, t } = useLocale();

  return (
    <Dropdown placement="bottomRight" trigger={['click']} menu={{
      selectable: true, selectedKeys: [locale],
      items: allLocales.map((key) => ({ key, label: <span lang={key}>{locales[key].name}</span> })),
      onClick: ({ key }) => onSelect(key as Locale),
    }}>
      <button type="button" className="icon-button site-language" title={`${t('language')} · ${locales[locale].name}`}
        aria-label={`${t('language')}: ${locales[locale].name}`}>
        <GlobalOutlined aria-hidden="true" /><span>{locales[locale].short}</span>
      </button>
    </Dropdown>
  );
}

export function LanguageSuggestion({ onSelect }: { onSelect: (locale: Locale) => void }) {
  const { suggested, dismissSuggestion } = useLocale();
  if (!suggested) return null;

  return (
    <div className="locale-suggestion site-wrap" lang={suggested} aria-label={translate(suggested, 'language')}>
      <GlobalOutlined aria-hidden="true" />
      <p>{translate(suggested, 'suggestion', { language: locales[suggested].name })}</p>
      <button type="button" className="outline-action" onClick={() => onSelect(suggested)}>{translate(suggested, 'switchTo')}</button>
      <button type="button" className="locale-dismiss" onClick={dismissSuggestion} aria-label={translate(suggested, 'dismiss')}>×</button>
    </div>
  );
}
