import { zodResolver } from '@hookform/resolvers/zod';
import { Alert, Button, Input } from 'antd';
import { useState } from 'react';
import { Controller, useForm } from 'react-hook-form';
import { Link, Navigate, useLocation, useNavigate } from 'react-router';
import { z } from 'zod';
import { getErrorMessage } from '../../../utils/errors';
import { StoryImage } from '../../articles/components/StoryImage';
import { useLocale } from '../../../common/i18n/LocaleProvider';
import { useAuth } from '../useAuth';

const schema = z.object({
  email: z.string().trim().min(1, 'Vui lòng nhập email').email('Email không hợp lệ'),
  password: z.string().min(1, 'Vui lòng nhập mật khẩu'),
});
type FormValues = z.infer<typeof schema>;

export function LoginPage() {
  const { t } = useLocale();
  const { user, login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [error, setError] = useState<string | null>(null);

  // Trang người dùng định vào trước khi bị chuyển tới đăng nhập
  const destination = (location.state as { from?: { pathname: string; search?: string; hash?: string } } | null)?.from;
  const from = destination ? { pathname: destination.pathname, search: destination.search, hash: destination.hash } : '/';

  const { control, handleSubmit, formState } = useForm<FormValues>({
    resolver: zodResolver(schema),
    defaultValues: { email: '', password: '' },
  });

  if (user) return <Navigate to={from} replace />;

  const onSubmit = handleSubmit(async (values) => {
    setError(null);
    try {
      await login(values.email, values.password);
      navigate(from, { replace: true });
    } catch (err) {
      setError(getErrorMessage(err));
    }
  });

  return (
    <AuthCard title={t('signIn')}>
      <form onSubmit={onSubmit} className="space-y-4">
        {error && <Alert type="error" showIcon title={error} />}
        <Field label="Email" error={formState.errors.email?.message}>
          <Controller name="email" control={control} render={({ field }) => <Input {...field} size="large" autoComplete="email" />} />
        </Field>
        <Field label={t('password')} error={formState.errors.password?.message}>
          <Controller
            name="password"
            control={control}
            render={({ field }) => <Input.Password {...field} size="large" autoComplete="current-password" />}
          />
        </Field>
        <Button type="primary" htmlType="submit" size="large" block loading={formState.isSubmitting}>
          {t('signIn')}
        </Button>
        <p className="text-center text-sm text-slate-600">
          {t('noAccount')} <Link to="/dang-ky" state={location.state}>{t('signUp')}</Link>
        </p>
      </form>
    </AuthCard>
  );
}

export function AuthCard({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="auth-card">
      <div className="auth-photo">
        <StoryImage src="/images/reviews/cover.webp" eager />
      </div>
      <div className="auth-content"><h1>{title}</h1>{children}</div>
    </div>
  );
}

export function Field({ label, error, children }: { label: string; error?: string; children: React.ReactNode }) {
  return (
    <label className="block space-y-1">
      <span className="text-sm font-medium text-slate-700">{label}</span>
      {children}
      {error && <span className="block text-sm text-red-600">{error}</span>}
    </label>
  );
}
