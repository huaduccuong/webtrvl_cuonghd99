import { ShoppingOutlined } from '@ant-design/icons';
import { Link } from 'react-router';

export function Brand({ to = '/', caption = 'Review sản phẩm' }: { to?: string; caption?: string }) {
  return (
    <Link to={to} className="brand">
      <span className="brand-wordmark"><ShoppingOutlined aria-hidden="true" /> Dấu Chân<span>.</span></span>
      {caption && <span className="brand-caption">{caption}</span>}
    </Link>
  );
}
