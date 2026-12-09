// Tên quyền phải trùng với backend (TravelSite.Application/Common/Common.cs -> Permissions).
export const P = {
  ArticleManage: 'article.manage',
  ArticlePublish: 'article.publish',
  PlaceManage: 'place.manage',
  CommentModerate: 'comment.moderate',
  UserManage: 'user.manage',
} as const;

export type Permission = (typeof P)[keyof typeof P];

/** Các quyền cho phép vào khu quản trị. */
export const ADMIN_PERMISSIONS: Permission[] = [P.ArticleManage, P.PlaceManage, P.CommentModerate, P.UserManage];
