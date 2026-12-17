-- ============================================================
-- 校园二手教材交易平台 数据库验证脚本（可选自测）
-- 用法：mysql -h127.0.0.1 -P3307 -uroot --table -D campus_textbook < project2/ddl/verify.sql
-- 说明：全部在事务中执行，末尾 ROLLBACK，不会污染空库。
-- ============================================================
USE campus_textbook;
START TRANSACTION;

INSERT INTO sys_role(role_code, role_name, is_builtin) VALUES ('STUDENT','学生',1),('ADMIN','管理员',1);
INSERT INTO sys_permission(perm_code, perm_name, resource, action) VALUES
  ('textbook:audit','审核教材','textbook','audit'),
  ('order:create','创建订单','order','create');
INSERT INTO sys_role_permission(role_id, permission_id)
  SELECT r.role_id, p.permission_id FROM sys_role r JOIN sys_permission p
  WHERE r.role_code='ADMIN' AND p.perm_code='textbook:audit';
INSERT INTO sys_user(username, student_no, email, password_hash, nickname) VALUES
  ('202631020442','202631020442','stu@example.edu','$2a$10$demoHashForCourseProject','张同学'),
  ('admin','A0001','admin@example.edu','$2a$10$demoHashForCourseProject','管理员');
INSERT INTO sys_user_role(user_id, role_id)
  SELECT u.user_id, r.role_id FROM sys_user u JOIN sys_role r
  ON r.role_code = CASE WHEN u.username='admin' THEN 'ADMIN' ELSE 'STUDENT' END;
INSERT INTO category(category_name) VALUES ('计算机教材');
INSERT INTO textbook(seller_id, category_id, title, author, condition_level, sale_price, quantity, status)
  SELECT u.user_id, c.category_id, '软件体系结构', '示例作者', 'LIKE_NEW', 45.00, 2, 'ON_SALE'
  FROM sys_user u, category c WHERE u.username='202631020442' AND c.category_name='计算机教材';
INSERT INTO textbook_image(textbook_id, image_url, sort_order, is_cover)
  SELECT textbook_id, 'https://example.edu/img/1.jpg', 0, 1 FROM textbook;
INSERT INTO favorite(user_id, textbook_id)
  SELECT u.user_id, t.textbook_id FROM sys_user u, textbook t WHERE u.username='admin' AND t.title='软件体系结构';
INSERT INTO trade_order(order_no, buyer_id, seller_id, textbook_id, unit_price, quantity, status)
  SELECT 'T202612170001', b.user_id, s.user_id, t.textbook_id, t.sale_price, 2, 'COMPLETED'
  FROM sys_user b, sys_user s, textbook t
  WHERE b.username='admin' AND s.username='202631020442' AND t.title='软件体系结构';
INSERT INTO review(order_id, reviewer_id, textbook_id, rating, content)
  SELECT order_id, buyer_id, textbook_id, 5, '教材成色好，交易顺利' FROM trade_order WHERE order_no='T202612170001';
INSERT INTO report(reporter_id, textbook_id, reason)
  SELECT user_id, (SELECT textbook_id FROM textbook WHERE title='软件体系结构'), '价格欺诈' FROM sys_user WHERE username='admin';
INSERT INTO audit_record(textbook_id, auditor_id, action, before_status, after_status, note)
  SELECT t.textbook_id, u.user_id, 'APPROVE', 'PENDING_AUDIT', 'ON_SALE', '内容与成色描述一致'
  FROM textbook t, sys_user u WHERE t.title='软件体系结构' AND u.username='admin';
INSERT INTO notification(user_id, type, title, content, related_type, related_id)
  SELECT buyer_id, 'ORDER_STATUS', '订单已完成', '您的订单已完成', 'ORDER', order_id FROM trade_order WHERE order_no='T202612170001';

SELECT '--- 正例校验 1：生成列 total_amount 自动计算 ---' AS check_item;
SELECT order_no, unit_price, quantity, total_amount, status FROM trade_order;

SELECT '--- 正例校验 2：RBAC 的 M:N 经两张桥表连通查询 ---' AS check_item;
SELECT u.username, r.role_name, p.perm_code
FROM sys_user u
JOIN sys_user_role ur ON ur.user_id = u.user_id
JOIN sys_role r ON r.role_id = ur.role_id
JOIN sys_role_permission rp ON rp.role_id = r.role_id
JOIN sys_permission p ON p.permission_id = rp.permission_id
ORDER BY u.username, p.perm_code;

SELECT '--- 正例校验 3：订单 1 : 0..1 评价（UNIQUE 保证一单最多一评）---' AS check_item;
SELECT o.order_no, o.status, COUNT(r.review_id) AS review_count, MAX(r.rating) AS rating
FROM trade_order o LEFT JOIN review r ON r.order_id = o.order_id
GROUP BY o.order_id, o.order_no, o.status;

SELECT '--- 正例校验 4：多表业务链路（用户-收藏-教材-图片-通知）---' AS check_item;
SELECT u.username AS collector, t.title,
       (SELECT COUNT(*) FROM textbook_image i WHERE i.textbook_id=t.textbook_id) AS images,
       (SELECT COUNT(*) FROM notification n WHERE n.user_id=u.user_id) AS notifications
FROM favorite f JOIN sys_user u ON u.user_id=f.user_id JOIN textbook t ON t.textbook_id=f.textbook_id;

ROLLBACK;
SELECT '--- 事务已回滚，验证未污染数据库 ---' AS check_item;
SELECT (SELECT COUNT(*) FROM sys_user) AS users_after_rollback, (SELECT COUNT(*) FROM textbook) AS textbooks_after_rollback;
