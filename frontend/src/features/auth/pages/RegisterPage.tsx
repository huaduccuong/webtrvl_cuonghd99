import { zodResolver } from '@hookform/resolvers/zod';
import { Alert, Button, Input } from 'antd';
import { useState } from 'react';
import { Controller, useForm } from 'react-hook-form';
import { Link, Navigate, useNavigate } from 'react-router';
import { z } from 'zod';
import { getErrorMessage } from '../../../utils/errors';
import { useAuth } from '../useAuth';
import { AuthCard, Field } from './LoginPage';

const schema = z
  .object({
    displayName: z.string().trim().min(2, 'Tên hiển thị từ 2 ký tự').max(100, 'Tên hiển thị tối đa 100 ký tự'),
    email: z.string().trim().min(1, 'Vui lòng nhập email').email('Email không hợp lệ'),
    password: z.string().min(8, 'Mật khẩu tối thiểu 8 ký tự').max(100, 'Mật khẩu tối đa 100 ký tự'),
    confirm: z.string(),
  })
  .refine((v) => v.password === v.confirm, { message: 'Mật khẩu nhập lại không khớp', path: ['confirm'] });
type FormValues = z.infer<typeof schema>;

export function RegisterPage() {
  const { user, register } = useAuth();
  const navigate = useNavigate();
  const [error, setError] = useState<string | null>(null);

  const { control, handleSubmit, formState } = useForm<FormValues>({
    resolver: zodResolver(schema),
    defaultValues: { displayName: '', email: '', password: '', confirm: '' },
  });

  if (user) return <Navigate to="/" replace />;

  const onSubmit = handleSubmit(async (values) => {
    setError(null);
    try {
      await register(values.email, values.password, values.displayName);
      navigate('/', { replace: true });
    } catch (err) {
      setError(getErrorMessage(err));
    }
  });

  return (
    <AuthCard title="Tạo tài khoản">
      <form onSubmit={onSubmit} className="space-y-4">
        {error && <Alert type="error" showIcon title={error} />}
        <Field label="Tên hiển thị" error={formState.errors.displayName?.message}>
          <Controller name="displayName" control={control} render={({ field }) => <Input {...field} size="large" />} />
        </Field>
        <Field label="Email" error={formState.errors.email?.message}>
          <Controller name="email" control={control} render={({ field }) => <Input {...field} size="large" autoComplete="email" />} />
        </Field>
        <Field label="Mật khẩu" error={formState.errors.password?.message}>
          <Controller
            name="password"
            control={control}
            render={({ field }) => <Input.Password {...field} size="large" autoComplete="new-password" />}
          />
        </Field>
        <Field label="Nhập lại mật khẩu" error={formState.errors.confirm?.message}>
          <Controller
            name="confirm"
            control={control}
            render={({ field }) => <Input.Password {...field} size="large" autoComplete="new-password" />}
          />
        </Field>
        <Button type="primary" htmlType="submit" size="large" block loading={formState.isSubmitting}>
          Đăng ký
        </Button>
        <p className="text-center text-sm text-slate-600">
          Đã có tài khoản? <Link to="/dang-nhap">Đăng nhập</Link>
        </p>
      </form>
    </AuthCard>
  );
}
