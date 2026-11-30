# DevSphere 认证与 RBAC 设计（定稿）

> 本文件是 MISSION 005—008 的唯一接口契约来源。此前任何草图、清单与本文件冲突处，以本文件为准。
> 定稿日期：2026-11-30

## 1. 全局约定

- context-path 为 `/api`，所有业务接口统一带版本前缀 **`/v1`**，完整形如 `POST /api/v1/auth/login`；
- 响应统一使用 `Result<T>` 包装，业务错误码见 `ErrorCode` 枚举；
- 除 `/v1/auth/register`、`/v1/auth/login`、`/v1/auth/refresh` 外，所有接口必须携带 `Authorization: Bearer <accessToken>`。

## 2. 认证接口（AuthController，`/v1/auth`）

| Method | Endpoint | 功能 | 说明 |
|---|---|---|---|
| POST | /v1/auth/register | 用户注册 | BCrypt 哈希，用户名/邮箱唯一 |
| POST | /v1/auth/login | 登录 | 签发 Access + Refresh 双 Token，写会话记录 |
| POST | /v1/auth/refresh | 刷新 | Refresh Token **单次轮换**：旧 token 换新 token，旧 token 立即作废；检测到已作废 token 重放 → 吊销整个会话族 |
| POST | /v1/auth/logout | 登出当前会话 | 按 sessionId 吊销 |
| DELETE | /v1/auth/sessions | 登出所有设备 | 按 userId 批量吊销（补上的接口） |
| GET | /v1/auth/me | 当前用户信息 | **合并原 /users/me/permissions**：返回用户资料 + 当前租户 + 权限码列表，一次喂饱前端菜单渲染 |
| GET | /v1/auth/tenants | 我加入的租户列表 | 数据来自 sys_tenant_member |
| POST | /v1/auth/switch-tenant | 切换当前租户 | 必须校验本人是该租户有效成员，签发新 token 或更新会话 tenant_id |

## 3. 管理接口（后续 Mission 实现）

| 域 | 前缀 | 关键约束 |
|---|---|---|
| 用户管理 | /v1/users | 仅平台管理员；分页查询、详情、禁用/启用、逻辑删除 |
| 角色管理 | /v1/roles | 租户内资源：所有操作先校验角色属于当前租户 |
| 权限管理 | /v1/permissions | `sys_permission` 是全局表：**仅平台管理员可增删改**；租户只能查询与绑定 |
| 成员角色分配 | /v1/members/{memberId}/roles | memberId 必须属于当前租户，roleIds 必须同租户，**禁止只校验 ID 存在** |

## 4. 认证链路（与代码对应）

```
请求 → JwtAuthenticationFilter（验签/过期/吊销检查）
     → 有效：写入 SecurityContext（userId, tenantId, 权限码）
     → 无效：401（不进入 Controller）
     → Spring Security Authorization（@PreAuthorize 权限码判断）
     → 无权限：403
     → Controller → Service → MyBatis-Plus（TenantLineInnerInterceptor 自动拼 tenant_id）→ MySQL
```

## 5. 双 Token 机制

| Token | 载体 | 有效期 | 存储 |
|---|---|---|---|
| Access Token | JWT（HMAC-SHA256 签名） | 15 min | 不存储，客户端内存 |
| Refresh Token | 随机 256bit 串（**不是 JWT**） | 7 d | 仅存 SHA-256 哈希 → sys_user_session.refresh_token_hash |

签名算法决策：单体阶段用 **HMAC-SHA256**（性能好、密钥管理简单）；`JwtProperties` 预留 `algorithm` 配置项，拆分微服务、多服务验签时切换 RSA，切换成本被配置吸收。面试讲清这个演进路径即可。

## 6. 租户上下文铁律

1. 前端传什么 `X-Tenant-Id` 都不作数；
2. 服务端从会话/JWT claim 取 tenantId，并回查 `sys_tenant_member` 确认成员关系仍有效（status=1）；
3. 校验通过才建立 ThreadLocal 租户上下文，供 MyBatis 拦截器与业务层使用；
4. 请求结束必须清理 ThreadLocal（防线程池串租户）。

## 7. 安全风险对照表（修订版）

| 风险 | 方案 | 落地 Mission |
|---|---|---|
| 密码泄露 | BCrypt（cost 10）| 005 |
| JWT 伪造 | HMAC-SHA256 签名，密钥走环境变量 | 006 |
| Token 被盗 | Access 15min + 会话吊销 | 006 |
| Refresh 重放 | 单次轮换 + 重放即吊销会话族 | 006 |
| 暴力破解 | Redis 计数限流（登录失败 5 次锁 15 min） | 011（依赖 Redis，暂以 TODO 标注） |
| 越权访问 | @PreAuthorize 权限码 + 资源归属校验 | 007 |
| 租户数据泄露 | 服务端租户上下文 + TenantLineInnerInterceptor | 008 |
| XSS / CSRF | 前端 CSP；纯 Bearer Token 方案下 CSRF 面收敛 | 016 |
