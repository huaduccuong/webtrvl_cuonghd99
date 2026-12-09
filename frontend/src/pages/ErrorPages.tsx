import { Result } from 'antd';
import { LinkButton } from '../components/ui/LinkButton';

export function ForbiddenPage() {
  return (
    <Result
      status="403"
      title="403"
      subTitle="Bạn không có quyền truy cập trang này."
      extra={
        <LinkButton to="/" type="primary">
          Về trang chủ
        </LinkButton>
      }
    />
  );
}

export function NotFoundPage() {
  return (
    <Result
      status="404"
      title="404"
      subTitle="Trang bạn tìm không tồn tại."
      extra={
        <LinkButton to="/" type="primary">
          Về trang chủ
        </LinkButton>
      }
    />
  );
}
