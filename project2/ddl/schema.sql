-- ============================================================
-- 校园二手教材交易平台 数据库建表脚本（DDL）
-- 课程：软件体系结构与架构技术 · 项目二
-- 班级：26软件工程204    学号：202631020442    姓名：张玉林
-- 目标数据库：MySQL 8.0+（InnoDB / utf8mb4）
-- 说明：本脚本用于课程项目环境，会重建 campus_textbook 库中的项目表；
--       请勿在正式生产数据库上直接执行。
-- ============================================================

CREATE DATABASE IF NOT EXISTS `campus_textbook`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE `campus_textbook`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `notification`;
DROP TABLE IF EXISTS `audit_record`;
DROP TABLE IF EXISTS `report`;
DROP TABLE IF EXISTS `review`;
DROP TABLE IF EXISTS `trade_order`;
DROP TABLE IF EXISTS `favorite`;
DROP TABLE IF EXISTS `textbook_image`;
DROP TABLE IF EXISTS `textbook`;
DROP TABLE IF EXISTS `category`;
DROP TABLE IF EXISTS `sys_role_permission`;
DROP TABLE IF EXISTS `sys_user_role`;
DROP TABLE IF EXISTS `sys_permission`;
DROP TABLE IF EXISTS `sys_role`;
DROP TABLE IF EXISTS `sys_user`;

SET FOREIGN_KEY_CHECKS = 1;

-- ------------------------------------------------------------
-- 1. 用户表（学生与管理员共用）
-- ------------------------------------------------------------
CREATE TABLE `sys_user` (
  `user_id`       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '用户ID，主键',
  `username`      VARCHAR(50)  NOT NULL COMMENT '登录账号（学号或工号）',
  `student_no`    VARCHAR(20)  DEFAULT NULL COMMENT '学号（学生用户填写）',
  `email`         VARCHAR(120) DEFAULT NULL COMMENT '邮箱',
  `phone`         VARCHAR(20)  DEFAULT NULL COMMENT '手机号',
  `password_hash` VARCHAR(100) NOT NULL COMMENT '密码哈希（BCrypt，不存明文）',
  `nickname`      VARCHAR(50)  NOT NULL COMMENT '昵称',
  `real_name`     VARCHAR(50)  DEFAULT NULL COMMENT '真实姓名',
  `avatar_url`    VARCHAR(255) DEFAULT NULL COMMENT '头像地址',
  `college`       VARCHAR(100) DEFAULT NULL COMMENT '学院',
  `major`         VARCHAR(100) DEFAULT NULL COMMENT '专业',
  `grade`         VARCHAR(20)  DEFAULT NULL COMMENT '年级',
  `status`        ENUM('ACTIVE','DISABLED','LOCKED') NOT NULL DEFAULT 'ACTIVE' COMMENT '账号状态：ACTIVE正常，DISABLED停用，LOCKED锁定',
  `last_login_at` DATETIME     DEFAULT NULL COMMENT '最近登录时间',
  `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `uk_sys_user_username` (`username`),
  UNIQUE KEY `uk_sys_user_student_no` (`student_no`),
  UNIQUE KEY `uk_sys_user_email` (`email`),
  UNIQUE KEY `uk_sys_user_phone` (`phone`),
  KEY `idx_sys_user_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='用户表：学生与管理员共用，账号状态受 CHECK/ENUM 约束';

-- ------------------------------------------------------------
-- 2. 角色表
-- ------------------------------------------------------------
CREATE TABLE `sys_role` (
  `role_id`     SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '角色ID，主键',
  `role_code`   VARCHAR(30)  NOT NULL COMMENT '角色编码，如 STUDENT、ADMIN',
  `role_name`   VARCHAR(50)  NOT NULL COMMENT '角色名称',
  `description` VARCHAR(255) DEFAULT NULL COMMENT '角色说明',
  `is_builtin`  TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '是否内置角色：1是，0否',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`role_id`),
  UNIQUE KEY `uk_sys_role_code` (`role_code`),
  CONSTRAINT `ck_sys_role_builtin` CHECK (`is_builtin` IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='角色表：RBAC 中的角色主体';

-- ------------------------------------------------------------
-- 3. 权限表
-- ------------------------------------------------------------
CREATE TABLE `sys_permission` (
  `permission_id` SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '权限ID，主键',
  `perm_code`     VARCHAR(80) NOT NULL COMMENT '权限编码，如 textbook:audit',
  `perm_name`     VARCHAR(50) NOT NULL COMMENT '权限名称',
  `resource`      VARCHAR(40) NOT NULL COMMENT '资源，如 textbook、order、user、report',
  `action`        VARCHAR(30) NOT NULL COMMENT '动作，如 read、create、audit、manage',
  `description`   VARCHAR(255) DEFAULT NULL COMMENT '权限说明',
  `created_at`    DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`permission_id`),
  UNIQUE KEY `uk_sys_permission_code` (`perm_code`),
  UNIQUE KEY `uk_sys_permission_resource_action` (`resource`, `action`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='权限表：RBAC 中的权限（资源+动作）定义';

-- ------------------------------------------------------------
-- 4. 用户-角色关联表（M:N 中间表）
-- ------------------------------------------------------------
CREATE TABLE `sys_user_role` (
  `user_id`     BIGINT UNSIGNED   NOT NULL COMMENT '用户ID，外键',
  `role_id`     SMALLINT UNSIGNED NOT NULL COMMENT '角色ID，外键',
  `assigned_at` DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '分配时间',
  PRIMARY KEY (`user_id`, `role_id`),
  KEY `idx_sys_user_role_role` (`role_id`),
  CONSTRAINT `fk_sys_user_role_user`
    FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_sys_user_role_role`
    FOREIGN KEY (`role_id`) REFERENCES `sys_role` (`role_id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='用户-角色关联表：把用户与角色的 M:N 联系消解为两个 1:N';

-- ------------------------------------------------------------
-- 5. 角色-权限关联表（M:N 中间表）
-- ------------------------------------------------------------
CREATE TABLE `sys_role_permission` (
  `role_id`       SMALLINT UNSIGNED NOT NULL COMMENT '角色ID，外键',
  `permission_id` SMALLINT UNSIGNED NOT NULL COMMENT '权限ID，外键',
  `granted_at`    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '授权时间',
  PRIMARY KEY (`role_id`, `permission_id`),
  KEY `idx_sys_role_permission_permission` (`permission_id`),
  CONSTRAINT `fk_sys_role_permission_role`
    FOREIGN KEY (`role_id`) REFERENCES `sys_role` (`role_id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_sys_role_permission_permission`
    FOREIGN KEY (`permission_id`) REFERENCES `sys_permission` (`permission_id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='角色-权限关联表：把角色与权限的 M:N 联系消解为两个 1:N';

-- ------------------------------------------------------------
-- 6. 教材分类表（自关联层级）
-- ------------------------------------------------------------
CREATE TABLE `category` (
  `category_id`   SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '分类ID，主键',
  `parent_id`     SMALLINT UNSIGNED DEFAULT NULL COMMENT '父分类ID，顶级分类为 NULL（自关联外键）',
  `category_name` VARCHAR(50)       NOT NULL COMMENT '分类名称',
  `sort_order`    INT               NOT NULL DEFAULT 0 COMMENT '排序值，越小越靠前',
  `status`        ENUM('ACTIVE','DISABLED') NOT NULL DEFAULT 'ACTIVE' COMMENT '分类状态：ACTIVE启用，DISABLED停用',
  `created_at`    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`category_id`),
  UNIQUE KEY `uk_category_parent_name` (`parent_id`, `category_name`),
  KEY `idx_category_parent` (`parent_id`),
  CONSTRAINT `fk_category_parent`
    FOREIGN KEY (`parent_id`) REFERENCES `category` (`category_id`)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `ck_category_sort_order` CHECK (`sort_order` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='教材分类表：parent_id 自关联形成分类树';

-- ------------------------------------------------------------
-- 7. 教材表（二手教材商品/挂牌信息）
-- ------------------------------------------------------------
CREATE TABLE `textbook` (
  `textbook_id`     BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT COMMENT '教材ID，主键',
  `seller_id`       BIGINT UNSIGNED   NOT NULL COMMENT '卖家用户ID，外键',
  `category_id`     SMALLINT UNSIGNED NOT NULL COMMENT '分类ID，外键',
  `title`           VARCHAR(150)      NOT NULL COMMENT '教材名称',
  `author`          VARCHAR(100)      NOT NULL COMMENT '作者',
  `isbn`            VARCHAR(20)       DEFAULT NULL COMMENT 'ISBN',
  `publisher`       VARCHAR(100)      DEFAULT NULL COMMENT '出版社',
  `edition`         VARCHAR(30)       DEFAULT NULL COMMENT '版次',
  `course_name`     VARCHAR(100)      DEFAULT NULL COMMENT '适用课程',
  `condition_level` ENUM('NEW','LIKE_NEW','GOOD','FAIR') NOT NULL DEFAULT 'GOOD' COMMENT '成色：NEW全新，LIKE_NEW九成新，GOOD七成新，FAIR有笔记/破损',
  `original_price`  DECIMAL(10,2)     DEFAULT NULL COMMENT '原价（元）',
  `sale_price`      DECIMAL(10,2)     NOT NULL COMMENT '售价（元）',
  `quantity`        INT UNSIGNED      NOT NULL DEFAULT 1 COMMENT '可售数量（二手教材通常为 1）',
  `description`     TEXT              DEFAULT NULL COMMENT '详细描述（笔记、瑕疵、交易方式等）',
  `status`          ENUM('DRAFT','PENDING_AUDIT','ON_SALE','REJECTED','LOCKED','SOLD','OFF_SHELF') NOT NULL DEFAULT 'DRAFT' COMMENT '教材状态：草稿/待审核/在售/驳回/锁定/已售/下架',
  `version`         INT UNSIGNED      NOT NULL DEFAULT 0 COMMENT '乐观锁版本号，用于并发更新',
  `view_count`      INT UNSIGNED      NOT NULL DEFAULT 0 COMMENT '浏览次数（统计计数）',
  `created_at`      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `published_at`    DATETIME          DEFAULT NULL COMMENT '上架时间',
  PRIMARY KEY (`textbook_id`),
  KEY `idx_textbook_seller` (`seller_id`),
  KEY `idx_textbook_category` (`category_id`),
  KEY `idx_textbook_status_category_created` (`status`, `category_id`, `created_at`),
  KEY `idx_textbook_title` (`title`),
  CONSTRAINT `fk_textbook_seller`
    FOREIGN KEY (`seller_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_textbook_category`
    FOREIGN KEY (`category_id`) REFERENCES `category` (`category_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `ck_textbook_sale_price` CHECK (`sale_price` >= 0),
  CONSTRAINT `ck_textbook_original_price` CHECK (`original_price` IS NULL OR `original_price` >= 0),
  CONSTRAINT `ck_textbook_quantity` CHECK (`quantity` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='教材表：卖家发布的二手教材信息';

-- ------------------------------------------------------------
-- 8. 教材图片表
-- ------------------------------------------------------------
CREATE TABLE `textbook_image` (
  `image_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '图片ID，主键',
  `textbook_id` BIGINT UNSIGNED NOT NULL COMMENT '教材ID，外键',
  `image_url`   VARCHAR(255)    NOT NULL COMMENT '图片存储地址（对象存储/文件服务器）',
  `sort_order`  INT UNSIGNED    NOT NULL DEFAULT 0 COMMENT '图片排序，0 为封面优先',
  `is_cover`    TINYINT(1)      NOT NULL DEFAULT 0 COMMENT '是否封面：1是，0否',
  `created_at`  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
  PRIMARY KEY (`image_id`),
  UNIQUE KEY `uk_textbook_image_sort` (`textbook_id`, `sort_order`),
  CONSTRAINT `fk_textbook_image_textbook`
    FOREIGN KEY (`textbook_id`) REFERENCES `textbook` (`textbook_id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `ck_textbook_image_cover` CHECK (`is_cover` IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='教材图片表：一条教材对应多张图片（1:N）';

-- ------------------------------------------------------------
-- 9. 收藏表（用户-教材 M:N 中间表）
-- ------------------------------------------------------------
CREATE TABLE `favorite` (
  `user_id`     BIGINT UNSIGNED NOT NULL COMMENT '用户ID，外键',
  `textbook_id` BIGINT UNSIGNED NOT NULL COMMENT '教材ID，外键',
  `created_at`  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '收藏时间',
  PRIMARY KEY (`user_id`, `textbook_id`),
  KEY `idx_favorite_textbook` (`textbook_id`),
  CONSTRAINT `fk_favorite_user`
    FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_favorite_textbook`
    FOREIGN KEY (`textbook_id`) REFERENCES `textbook` (`textbook_id`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='收藏表：用户收藏教材的 M:N 联系中间表';

-- ------------------------------------------------------------
-- 10. 订单表
-- ------------------------------------------------------------
CREATE TABLE `trade_order` (
  `order_id`        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '订单ID，主键',
  `order_no`        VARCHAR(32)     NOT NULL COMMENT '订单号（业务唯一）',
  `buyer_id`        BIGINT UNSIGNED NOT NULL COMMENT '买家用户ID，外键',
  `seller_id`       BIGINT UNSIGNED NOT NULL COMMENT '卖家用户ID，外键（下单时快照）',
  `textbook_id`     BIGINT UNSIGNED NOT NULL COMMENT '教材ID，外键',
  `unit_price`      DECIMAL(10,2)   NOT NULL COMMENT '下单时单价快照（元）',
  `quantity`        INT UNSIGNED    NOT NULL DEFAULT 1 COMMENT '购买数量',
  `total_amount`    DECIMAL(12,2)   GENERATED ALWAYS AS (`unit_price` * `quantity`) STORED COMMENT '订单总额（生成列：单价 × 数量）',
  `status`          ENUM('PENDING_CONFIRM','CONFIRMED','COMPLETED','CANCELLED') NOT NULL DEFAULT 'PENDING_CONFIRM' COMMENT '订单状态：待确认/已确认/已完成/已取消',
  `pickup_location` VARCHAR(120)    DEFAULT NULL COMMENT '校园自提地点',
  `buyer_message`   VARCHAR(255)    DEFAULT NULL COMMENT '买家留言',
  `version`         INT UNSIGNED    NOT NULL DEFAULT 0 COMMENT '乐观锁版本号',
  `confirmed_at`    DATETIME        DEFAULT NULL COMMENT '卖家确认时间',
  `completed_at`    DATETIME        DEFAULT NULL COMMENT '交易完成时间',
  `cancelled_at`    DATETIME        DEFAULT NULL COMMENT '取消时间',
  `created_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `uk_trade_order_no` (`order_no`),
  KEY `idx_trade_order_buyer_status` (`buyer_id`, `status`),
  KEY `idx_trade_order_seller_status` (`seller_id`, `status`),
  KEY `idx_trade_order_textbook` (`textbook_id`),
  CONSTRAINT `fk_trade_order_buyer`
    FOREIGN KEY (`buyer_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_trade_order_seller`
    FOREIGN KEY (`seller_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_trade_order_textbook`
    FOREIGN KEY (`textbook_id`) REFERENCES `textbook` (`textbook_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `ck_trade_order_unit_price` CHECK (`unit_price` >= 0),
  CONSTRAINT `ck_trade_order_quantity` CHECK (`quantity` > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='订单表：记录买家、卖家、教材与下单时价格快照';

-- ------------------------------------------------------------
-- 11. 评价表（订单 1:1 评价）
-- ------------------------------------------------------------
CREATE TABLE `review` (
  `review_id`   BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT COMMENT '评价ID，主键',
  `order_id`    BIGINT UNSIGNED   NOT NULL COMMENT '订单ID，外键；UNIQUE 保证一单最多一条评价',
  `reviewer_id` BIGINT UNSIGNED   NOT NULL COMMENT '评价人（买家）用户ID，外键',
  `textbook_id` BIGINT UNSIGNED   NOT NULL COMMENT '被评价教材ID，外键（便于按教材查询，属于受控冗余）',
  `rating`      TINYINT UNSIGNED  NOT NULL COMMENT '评分 1-5 星',
  `content`     VARCHAR(500)      DEFAULT NULL COMMENT '评价内容',
  `created_at`  DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '评价时间',
  PRIMARY KEY (`review_id`),
  UNIQUE KEY `uk_review_order` (`order_id`),
  KEY `idx_review_reviewer` (`reviewer_id`),
  KEY `idx_review_textbook` (`textbook_id`),
  CONSTRAINT `fk_review_order`
    FOREIGN KEY (`order_id`) REFERENCES `trade_order` (`order_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_review_reviewer`
    FOREIGN KEY (`reviewer_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_review_textbook`
    FOREIGN KEY (`textbook_id`) REFERENCES `textbook` (`textbook_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `ck_review_rating` CHECK (`rating` BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='评价表：订单完成后买家对教材/交易进行评价';

-- ------------------------------------------------------------
-- 12. 举报表
-- ------------------------------------------------------------
CREATE TABLE `report` (
  `report_id`    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '举报ID，主键',
  `reporter_id`  BIGINT UNSIGNED NOT NULL COMMENT '举报人用户ID，外键',
  `textbook_id`  BIGINT UNSIGNED NOT NULL COMMENT '被举报教材ID，外键',
  `reason`       VARCHAR(100)    NOT NULL COMMENT '举报原因分类（虚假信息、违禁内容、价格欺诈等）',
  `evidence_url` VARCHAR(255)    DEFAULT NULL COMMENT '证据图片地址',
  `description`  VARCHAR(500)    DEFAULT NULL COMMENT '补充说明',
  `status`       ENUM('PENDING','RESOLVED','REJECTED') NOT NULL DEFAULT 'PENDING' COMMENT '处理状态：待处理/已处理/驳回',
  `handled_by`   BIGINT UNSIGNED DEFAULT NULL COMMENT '处理管理员用户ID，外键',
  `handle_note`  VARCHAR(500)    DEFAULT NULL COMMENT '处理说明',
  `created_at`   DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '举报时间',
  `handled_at`   DATETIME        DEFAULT NULL COMMENT '处理时间',
  PRIMARY KEY (`report_id`),
  KEY `idx_report_reporter` (`reporter_id`),
  KEY `idx_report_textbook` (`textbook_id`),
  KEY `idx_report_status_created` (`status`, `created_at`),
  KEY `idx_report_handler` (`handled_by`),
  CONSTRAINT `fk_report_reporter`
    FOREIGN KEY (`reporter_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_report_textbook`
    FOREIGN KEY (`textbook_id`) REFERENCES `textbook` (`textbook_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_report_handler`
    FOREIGN KEY (`handled_by`) REFERENCES `sys_user` (`user_id`)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='举报表：记录用户对教材的举报与管理员处理结果';

-- ------------------------------------------------------------
-- 13. 教材审核记录表
-- ------------------------------------------------------------
CREATE TABLE `audit_record` (
  `audit_id`      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '审核记录ID，主键',
  `textbook_id`   BIGINT UNSIGNED NOT NULL COMMENT '被审核教材ID，外键',
  `auditor_id`    BIGINT UNSIGNED NOT NULL COMMENT '审核管理员用户ID，外键',
  `action`        ENUM('APPROVE','REJECT','OFF_SHELF','RESTORE') NOT NULL COMMENT '审核动作：通过/驳回/下架/恢复',
  `before_status` VARCHAR(30)     NOT NULL COMMENT '变更前教材状态',
  `after_status`  VARCHAR(30)     NOT NULL COMMENT '变更后教材状态',
  `note`          VARCHAR(500)    DEFAULT NULL COMMENT '审核意见（驳回原因、下架说明等）',
  `created_at`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '审核时间',
  PRIMARY KEY (`audit_id`),
  KEY `idx_audit_textbook_created` (`textbook_id`, `created_at`),
  KEY `idx_audit_auditor` (`auditor_id`),
  CONSTRAINT `fk_audit_textbook`
    FOREIGN KEY (`textbook_id`) REFERENCES `textbook` (`textbook_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_audit_auditor`
    FOREIGN KEY (`auditor_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='教材审核记录表：保留审核/下架的历史轨迹，便于追溯';

-- ------------------------------------------------------------
-- 14. 通知表（事件驱动辅助链路的消息落地）
-- ------------------------------------------------------------
CREATE TABLE `notification` (
  `notification_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '通知ID，主键',
  `user_id`         BIGINT UNSIGNED NOT NULL COMMENT '接收用户ID，外键',
  `type`            ENUM('AUDIT_RESULT','ORDER_STATUS','REPORT_RESULT','SYSTEM') NOT NULL COMMENT '通知类型',
  `title`           VARCHAR(100)    NOT NULL COMMENT '通知标题',
  `content`         VARCHAR(500)    NOT NULL COMMENT '通知正文',
  `related_type`    VARCHAR(30)     DEFAULT NULL COMMENT '关联业务类型：TEXTBOOK/ORDER/REPORT',
  `related_id`      BIGINT UNSIGNED DEFAULT NULL COMMENT '关联业务ID（弱引用，按 related_type 解释）',
  `is_read`         TINYINT(1)      NOT NULL DEFAULT 0 COMMENT '是否已读：1是，0否',
  `created_at`      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `read_at`         DATETIME        DEFAULT NULL COMMENT '阅读时间',
  PRIMARY KEY (`notification_id`),
  KEY `idx_notification_user_read` (`user_id`, `is_read`, `created_at`),
  CONSTRAINT `fk_notification_user`
    FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`user_id`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `ck_notification_read` CHECK (`is_read` IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='通知表：审核结果、订单状态等事件的站内消息';

-- ============================================================
-- 建表结束：共 14 张表（5 张 RBAC 表 + 9 张业务/支撑表）
-- ============================================================
