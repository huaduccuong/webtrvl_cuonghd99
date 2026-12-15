import { ArrowRightOutlined, BookOutlined, CompassOutlined, MenuOutlined, SearchOutlined, UserOutlined } from '@ant-design/icons';
import { App, Avatar, Drawer, Dropdown, Input, Modal, type MenuProps } from 'antd';
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { Link, NavLink, Outlet, ScrollRestoration, useLocation, useNavigate } from 'react-router';
import { Brand } from '../components/ui/Brand';
import { LanguageMenu, LanguageSuggestion } from '../common/i18n/LanguageControls';
import { useLocale } from '../common/i18n/LocaleProvider';
import { articleLanguageSearch, matchLocale, type Locale } from '../common/i18n/locales';
import { ADMIN_PERMISSIONS } from '../features/auth/permissions';
import { useAuth } from '../features/auth/useAuth';

export function PublicLayout() {
  const { locale, setLocale, t } = useLocale();
  const { user, logout, hasAnyPermission } = useAuth();
  const { message } = App.useApp();
  const navigate = useNavigate();
  const location = useLocation();
  const searchTrigger = useRef<HTMLButtonElement>(null);
  const [searchOpen, setSearchOpen] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const readingArticle = location.pathname.startsWith('/bai-viet/');
  const explicitLocale = readingArticle && matchLocale(new URLSearchParams(location.search).get('lang'));

  const selectLocale = (next: Locale) => {
    setLocale(next);
    if (readingArticle) navigate({ pathname: location.pathname, search: articleLanguageSearch(location.search, next), hash: location.hash },
      { replace: true, preventScrollReset: true });
  };

  useEffect(() => {
    const handleShortcut = (event: KeyboardEvent) => {
      if (event.defaultPrevented || event.altKey || event.ctrlKey || event.metaKey || searchOpen || menuOpen) return;
      if (event.key === '/' && event.target instanceof HTMLElement && !event.target.closest('input, textarea, select, [contenteditable]')) {
        event.preventDefault();
        searchTrigger.current?.focus();
        setSearchOpen(true);
      }
    };
    window.addEventListener('keydown', handleShortcut);
    return () => window.removeEventListener('keydown', handleShortcut);
  }, [menuOpen, searchOpen]);

  const links = [
    { to: '/', label: t('home') },
    { to: '/review', label: 'Review' },
    { to: '/voucher', label: 'Voucher' },
  ];

  const menuItems: MenuProps['items'] = [
    { key: 'account', label: <Link to="/tai-khoan">{t('account')}</Link> },
    { key: 'saved', label: <Link to="/da-luu">{t('saved')}</Link> },
    ...(hasAnyPermission(ADMIN_PERMISSIONS) ? [{ key: 'admin', label: <Link to="/admin">{t('admin')}</Link> }] : []),
    { type: 'divider' },
    { key: 'logout', label: t('signOut'), onClick: async () => {
      try { await logout(); } catch { message.error(t('signOutError')); }
      navigate('/');
    } },
  ];

  const submitSearch = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const q = String(new FormData(event.currentTarget).get('q') ?? '').trim();
    if (!q) return;
    setSearchOpen(false);
    navigate(`/review?${new URLSearchParams({ q })}`);
  };

  return (
    <div className="public-shell">
      <a className="skip-link" href="#main-content">{t('skip')}</a>
      <header className="site-header">
        <div className="site-wrap masthead review-masthead">
          <button type="button" className="icon-button mobile-menu" aria-label={t('menu')} onClick={() => setMenuOpen(true)}><MenuOutlined /></button>
          <Brand caption="" />
          <nav className="review-nav" aria-label={t('navigation')}>
            {links.map((link) => <NavLink key={link.to} to={link.to} end>{link.label}</NavLink>)}
          </nav>
          <div className="masthead-side masthead-actions">
            <LanguageMenu onSelect={selectLocale} />
            <button type="button" ref={searchTrigger} className="icon-button" title={`${t('search')} (/)`} aria-label={t('search')}
              onClick={() => setSearchOpen(true)}><SearchOutlined /></button>
            <Link className="icon-button masthead-saved" to="/da-luu" title={t('saved')} aria-label={t('saved')}><BookOutlined /></Link>
            {user ? (
              <Dropdown menu={{ items: menuItems }} trigger={['click']} placement="bottomRight">
                <button type="button" className="user-avatar-trigger" aria-label={`${t('account')} · ${user.displayName}`}>
                  <Avatar size={34} src={user.avatarUrl} style={{ background: 'var(--accent)' }}>{user.displayName.charAt(0).toUpperCase()}</Avatar>
                </button>
              </Dropdown>
            ) : (
              <Link className="sign-in-link" to="/dang-nhap" state={{ from: location }} aria-label={t('signIn')}>
                <UserOutlined /><span>{t('signIn')}</span>
              </Link>
            )}
          </div>
        </div>
      </header>
      {!explicitLocale && <LanguageSuggestion onSelect={selectLocale} />}

      <main id="main-content" className="site-wrap site-main" tabIndex={-1}><Outlet /></main>
      <ScrollRestoration />
      <footer className="site-footer">
        <div className="site-wrap footer-top">
          <div><Brand caption={locale === 'vi' ? 'Review sản phẩm' : 'Product reviews'} /></div>
          <nav aria-label={t('footerNavigation')}>
            {links.map((link) => <Link key={link.to} to={link.to}>{link.label}</Link>)}
          </nav>
        </div>
        <div className="site-wrap footer-bottom"><span>© {new Date().getFullYear()} Dấu Chân</span><Link to="/admin">{t('admin')} <ArrowRightOutlined /></Link></div>
      </footer>

      <Modal open={searchOpen} onCancel={() => setSearchOpen(false)} destroyOnHidden footer={null} centered title={t('searchOnSite')}
        className="site-search-modal">
        <form className="site-search-form" onSubmit={submitSearch}>
          <Input name="q" type="search" autoFocus size="large" maxLength={200} prefix={<SearchOutlined />} aria-label={t('search')}
            placeholder={locale === 'vi' ? 'Nhập tên sản phẩm…' : 'Search by product name…'} defaultValue={new URLSearchParams(location.search).get('q') ?? ''} />
          <button className="primary-action" type="submit">{t('search')} <ArrowRightOutlined /></button>
        </form>
      </Modal>
      <Drawer placement="left" open={menuOpen} onClose={() => setMenuOpen(false)} title={t('discoverBrand')} size="min(320px, calc(100vw - 24px))">
        <nav className="mobile-navigation" aria-label={t('mobileNavigation')}>
          {links.map((link) => <NavLink key={link.to} to={link.to} end={link.to === '/'} onClick={() => setMenuOpen(false)}>{link.label}</NavLink>)}
          <Link to="/da-luu" onClick={() => setMenuOpen(false)}><BookOutlined /> {t('saved')}</Link>
          {hasAnyPermission(ADMIN_PERMISSIONS) && <Link to="/admin" onClick={() => setMenuOpen(false)}><CompassOutlined /> {t('admin')}</Link>}
        </nav>
      </Drawer>
    </div>
  );
}
