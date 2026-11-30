-- ============================================================================
-- V2: 认证与 RBAC 权限体系（多租户）
-- ----------------------------------------------------------------------------
-- 表清单：
--   sys_user             用户表：全局用户账号信息
--   sys_tenant           租户表：租户 / 组织信息
--   sys_tenant_member    租户成员表：用户与租户的多对多关系
--   sys_role             角色表：租户维度隔离的角色定义
--   sys_permission       权限表：全局权限定义（菜单 / 按钮 / 接口）
--   sys_user_role        成员-角色关联表
--   sys_role_permission  角色-权限关联表
--   sys_user_session     用户会话表：保存刷新令牌，支撑登录态续期与注销
-- ----------------------------------------------------------------------------
-- 通用约定：
--   status = 1 表示启用 / 正常，0 表示禁用；
--   逻辑删除、会话吊销等标记位统一使用 0 / 1；
--   时间字段统一使用 DATETIME，创建时间默认 CURRENT_TIMESTAMP。
-- ============================================================================

-- ---------------------------- 1. 用户表 ----------------------------
CREATE TABLE sys_user (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '用户ID，主键',
    username VARCHAR(50) NOT NULL COMMENT '登录账号，全局唯一',
    password VARCHAR(255) NOT NULL COMMENT '登录密码，存放 BCrypt 加密后的哈希值',
    nickname VARCHAR(50) COMMENT '昵称，用于界面展示',
    email VARCHAR(100) COMMENT '邮箱，全局唯一',
    avatar VARCHAR(500) COMMENT '头像图片访问地址',
    status TINYINT NOT NULL DEFAULT 1 COMMENT '账号状态：1-正常，0-禁用',
    create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间，记录变更时自动刷新',
    is_deleted TINYINT NOT NULL DEFAULT 0 COMMENT '逻辑删除标记：0-未删除，1-已删除',
    UNIQUE KEY uk_username (username),  -- 用户名唯一索引
    UNIQUE KEY uk_email (email)         -- 邮箱唯一索引
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- ---------------------------- 2. 租户表 ----------------------------
CREATE TABLE sys_tenant (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '租户ID，主键',
    tenant_name VARCHAR(100) NOT NULL COMMENT '租户名称，用于展示',
    tenant_code VARCHAR(50) NOT NULL COMMENT '租户编码，全局唯一，用于标识租户',
    status TINYINT NOT NULL DEFAULT 1 COMMENT '租户状态：1-启用，0-禁用',
    create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    UNIQUE KEY uk_tenant_code (tenant_code)  -- 租户编码唯一索引
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='租户表';

-- ------------------------- 3. 租户成员表 -------------------------
CREATE TABLE sys_tenant_member (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '成员ID，主键，也是角色分配的对象',
    tenant_id BIGINT NOT NULL COMMENT '所属租户ID，关联 sys_tenant.id',
    user_id BIGINT NOT NULL COMMENT '用户ID，关联 sys_user.id',
    status TINYINT NOT NULL DEFAULT 1 COMMENT '成员状态：1-正常，0-已退出或禁用',
    join_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '加入租户时间',
    UNIQUE KEY uk_tenant_user (tenant_id, user_id),  -- 同一用户在同一租户下只保留一条记录
    KEY idx_member_user (user_id)                    -- 按用户反查其所属租户
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='租户成员表';

-- ---------------------------- 4. 角色表 ----------------------------
CREATE TABLE sys_role (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '角色ID，主键',
    tenant_id BIGINT NOT NULL COMMENT '所属租户ID，关联 sys_tenant.id，实现角色租户隔离',
    role_name VARCHAR(50) NOT NULL COMMENT '角色名称，用于展示',
    role_code VARCHAR(50) NOT NULL COMMENT '角色编码，用于鉴权判断，租户内唯一',
    description VARCHAR(255) COMMENT '角色描述',
    status TINYINT NOT NULL DEFAULT 1 COMMENT '角色状态：1-启用，0-禁用',
    create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    UNIQUE KEY uk_tenant_role (tenant_id, role_code)  -- 角色编码在租户内唯一
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色表';

-- ---------------------------- 5. 权限表 ----------------------------
CREATE TABLE sys_permission (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '权限ID，主键',
    parent_id BIGINT DEFAULT 0 COMMENT '父权限ID，0 表示顶级节点，用于构建权限树',
    permission_name VARCHAR(100) NOT NULL COMMENT '权限名称，用于展示',
    permission_code VARCHAR(100) NOT NULL COMMENT '权限编码，全局唯一，如 user:create',
    permission_type VARCHAR(20) NOT NULL COMMENT '权限类型：menu-菜单，button-按钮，api-接口',
    resource_path VARCHAR(255) COMMENT '资源路径，菜单对应路由、接口对应 URL',
    http_method VARCHAR(10) COMMENT 'HTTP 请求方法，仅 api 类型使用，如 GET / POST',
    status TINYINT NOT NULL DEFAULT 1 COMMENT '权限状态：1-启用，0-禁用',
    sort_order INT DEFAULT 0 COMMENT '排序号，值越小越靠前',
    UNIQUE KEY uk_permission_code (permission_code)  -- 权限编码唯一索引
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='权限表';

-- ------------------------ 6. 成员-角色关联表 ------------------------
CREATE TABLE sys_user_role (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '主键ID',
    member_id BIGINT NOT NULL COMMENT '租户成员ID，关联 sys_tenant_member.id',
    role_id BIGINT NOT NULL COMMENT '角色ID，关联 sys_role.id',
    UNIQUE KEY uk_member_role (member_id, role_id),  -- 同一成员不可重复绑定同一角色
    KEY idx_user_role (role_id)                      -- 按角色反查其下成员
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='成员-角色关联表';

-- ------------------------ 7. 角色-权限关联表 ------------------------
CREATE TABLE sys_role_permission (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '主键ID',
    role_id BIGINT NOT NULL COMMENT '角色ID，关联 sys_role.id',
    permission_id BIGINT NOT NULL COMMENT '权限ID，关联 sys_permission.id',
    UNIQUE KEY uk_role_permission (role_id, permission_id),  -- 同一角色不可重复授予同一权限
    KEY idx_permission_role (permission_id)                  -- 按权限反查拥有它的角色
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色-权限关联表';

-- ---------------------------- 8. 会话表 ----------------------------
CREATE TABLE sys_user_session (
    id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT '会话ID，主键',
    user_id BIGINT NOT NULL COMMENT '用户ID，关联 sys_user.id',
    tenant_id BIGINT DEFAULT NULL COMMENT '当前会话所属租户ID，为空表示未选择租户',
    session_id VARCHAR(64) NOT NULL COMMENT '会话标识，全局唯一，随令牌下发',
    refresh_token_hash VARCHAR(255) NOT NULL COMMENT '刷新令牌的哈希值，不存储明文令牌',
    expires_time DATETIME NOT NULL COMMENT '会话过期时间',
    revoked TINYINT NOT NULL DEFAULT 0 COMMENT '吊销标记：0-有效，1-已吊销（登出或强制下线）',
    create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（登录时间）',
    UNIQUE KEY uk_session_id (session_id),  -- 会话标识唯一索引
    KEY idx_session_user (user_id)          -- 按用户反查其所有会话
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户会话表';
