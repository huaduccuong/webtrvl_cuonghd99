import { Button, type ButtonProps } from 'antd';
import { useNavigate } from 'react-router';

/** Nút bấm chuyển trang trong ứng dụng (không lồng <button> vào <a>, không tải lại trang). */
export function LinkButton({ to, ...props }: ButtonProps & { to: string }) {
  const navigate = useNavigate();
  return <Button {...props} onClick={() => navigate(to)} />;
}
