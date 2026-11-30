# Enterprise IM（企业即时通讯系统）

Enterprise IM 是一个前后端分离的企业级即时通讯系统，包含完整的 Go 实时消息后端与 Vue 3 Web 客户端，全部业务均接入真实的 MySQL 8.0、Redis 7 与 WebSocket 服务。

系统支持多端登录与会话管理、好友体系、单聊与群聊（含文本/图片/文件/语音/撤回）、基于 Snowflake 与会话 `seq` 的四阶段消息可靠性状态机（发送中 → 已发送 → 已送达 → 已读）、断线自动重连与离线增量补偿，以及平台管理后台（实时运行监控、用户与设备会话管控、群组监管、不可变消息审计）。

---

## 核心能力

- **账号与多端认证**：支持注册、登录、多端设备会话管理（`web` / `desktop` / `mobile`）、Access/Refresh JWT 双令牌轮换、Token 黑名单校验，以及单端/全端退出与改密踢下线。
- **好友与联系人**：支持按用户名/昵称精确或前缀搜索用户、发送与处理好友申请（同意/拒绝/取消）、双向好友关系与独立备注维护、好友实时上下线状态推送。
- **单聊与群聊**：支持文本、图片（自动生成缩略图）、文件、语音（解析时长）及消息撤回（可配置时间窗）与系统通知；支持创建群聊、群成员与角色管理（群主/管理员/成员）、群公告、转让与解散。
- **消息可靠性与离线补偿**：
  - 客户端幂等标识 `client_msg_id` + 服务端全局 Snowflake `msg_id` + 会话内单调递增 `seq`。
  - 四阶段回执流转（`sending` → `sent` → `delivered` → `read`），基于 `seq` 游标分页与断线重连后按 `last_seq` 增量拉取。
  - 64 分片并发安全 WebSocket Hub + Redis Streams（`im:stream:messages` / `im:stream:events`）异步投递、Pending 认领与死信保护。
- **管理控制台（Admin）**：面向 `admin` 角色提供系统运行监控（在线用户数、WS 连接数、Streams 积压、Go Runtime 与 MySQL/Redis 健康探活）、用户禁用与强制踢下线、群组强制解散与消息审计查询。

---

## 技术栈

| 层级 | 技术选型 | 说明 |
| --- | --- | --- |
| **后端服务** | Go + Gin | RESTful API（`/api/v1`）、健康探活（`/healthz`）、WebSocket 接入（`/ws`） |
| **持久层** | GORM + MySQL 8.0 | 核心业务与 12 张 InnoDB 表（含用户、会话、消息、回执、上传资产与审计日志） |
| **缓存与消息队列** | Redis 7（go-redis） | 在线租约与路由、会话 `seq` 分配、幂等去重、JTI 黑名单、Redis Streams 消费组 |
| **实时通信** | `gorilla/websocket` | 64 分片 Hub、独立 `readPump` / `writePump`、有界发送队列与心跳保活 |
| **前端框架** | Vue 3 + TypeScript | `<script setup>` Composition API、Pinia 状态管理、Vue Router、Axios（单飞刷新 Token） |
| **前端 UI 与工程** | Element Plus + Vite | iOS 风格分组卡片与三栏自适应布局，独立 `WSClient` 模块管理建连与指数退避重连 |

---

## 界面预览

以下截图均截取自当前仓库在本地真实运行的前端（`http://127.0.0.1:5173/`）与后端服务（桌面端 1280×800，移动端 390×844）。

### 1. 登录认证

采用居中卡片与浅灰背景设计，桌面端与移动端自适应居中展示，未登录访问受保护路由时自动跳转至 `/login`。

| 桌面端（`/login`） | 移动端（`/login`） |
| :---: | :---: |
| ![登录页桌面端](docs/screenshots/login-desktop.png) | ![登录页移动端](docs/screenshots/login-mobile.png) |

### 2. 消息工作区

桌面端采用「左侧导航栏 + 中间会话列表 + 右侧聊天区」三栏布局，顶部显示实时 WebSocket 连接状态；聊天区支持多类型消息输入（文本、图片、文件、语音录制/音频上传）及消息状态展示，移动端自动切换为「会话列表 → 聊天详情」单栏导航。

![消息页桌面端](docs/screenshots/chat-desktop.png)

移动端会话列表底部提供导航栏，点击会话可进入全屏聊天窗口：

<img src="docs/screenshots/chat-mobile.png" alt="消息页移动端" width="320" />

### 3. 联系人与好友申请

支持站内用户检索、发起好友申请、按「收到的申请 / 发出的申请」与处理状态筛选，并可直接从好友列表发起单聊会话。

| 桌面端（`/contacts`） | 移动端（`/contacts`） |
| :---: | :---: |
| ![联系人桌面端](docs/screenshots/contacts-desktop.png) | ![联系人移动端](docs/screenshots/contacts-mobile.png) |

### 4. 群聊管理

支持按「全部 / 正常 / 已解散」分段筛选群聊、弹出新建群聊面板、查看群成员角色与在线状态、管理群资料与一键进入群聊窗口。

| 桌面端（`/groups`） | 移动端（`/groups`） |
| :---: | :---: |
| ![群聊管理桌面端](docs/screenshots/groups-desktop.png) | ![群聊管理移动端](docs/screenshots/groups-mobile.png) |

### 5. 管理控制台（Admin）

平台管理员账号（`role = admin`）可通过左侧导航进入 `/admin` 控制台，包含运行监控、用户管理、群组监管与消息审计四个子视图；窄屏下数据表格自动切换为卡片列表展示。

- **系统运行监控（`/admin/overview`）**：实时展示在线用户数、WebSocket 连接数、消息吞吐、Redis Streams 消费组与 Pending 积压、Go Runtime 指标及 MySQL/Redis 健康探活延迟。

| 桌面端（`/admin/overview`） | 移动端（`/admin/overview`） |
| :---: | :---: |
| ![管理后台运行监控桌面端](docs/screenshots/admin-overview-desktop.png) | ![管理后台运行监控移动端](docs/screenshots/admin-overview-mobile.png) |

- **用户管理（`/admin/users`）**：支持按用户名/昵称/ID 与状态、角色检索账号，查看设备会话详情、执行禁用/启用与单端/全端强制踢下线。

![管理后台用户管理](docs/screenshots/admin-users-desktop.png)

- **群组监管（`/admin/groups`）**：检索全平台群聊、查看成员与会话末序号、跳转对应消息审计或执行合规强制解散。

![管理后台群组监管](docs/screenshots/admin-groups-desktop.png)

- **消息审计查询（`/admin/audit`）**：按会话 ID、发送者 ID、关键词与 UTC 时间范围组合检索不可变消息记录。

![管理后台消息审计](docs/screenshots/admin-audit-desktop.png)

---

## 快速启动（Docker Compose 一键冷启动，推荐）

项目已内置完整的 Docker Compose 编排（[docker-compose.yml](docker-compose.yml)），一键拉起 `mysql`、`redis`、`backend`、`frontend`（Nginx 反代）四个服务：

### 1. 一键启动

```bash
docker compose up -d --build
# 或使用 Makefile 快捷命令
make docker-up
```

等待 4 个容器均变为 `healthy` 后即可访问：

- **Web 入口（唯一对外暴露端口）**：`http://127.0.0.1/`（默认宿主机端口 `FRONTEND_PORT=80`）
- **后端健康探活（经 Nginx 反代）**：`curl -s http://127.0.0.1/healthz`（返回 HTTP 200 及 `"status":"ok","mysql":"ok","redis":"ok"`）

> 若宿主机 80 端口已被占用，可通过环境变量改绑端口，例如：
> `FRONTEND_PORT=8080 CORS_ALLOWED_ORIGINS="http://127.0.0.1:8080,http://localhost:8080" docker compose up -d --build`
> （注意避免与本机旧后端预览进程端口冲突）。

### 2. 服务拓扑与端口策略

| 服务 | 构建 / 镜像 | 容器内职责 | 宿主机端口 |
| --- | --- | --- | --- |
| `mysql` | `mysql:8.0` | 自动导入 [deploy/mysql/init.sql](deploy/mysql/init.sql) 建库建表（12 张表与本地管理员种子），持久化至 `mysql_data` 卷 | 不对宿主机暴露（仅 compose 内网） |
| `redis` | `redis:7` | 开启 `--appendonly yes` AOF 持久化与 `--requirepass` 鉴权，持久化至 `redis_data` 卷 | 不对宿主机暴露（仅 compose 内网） |
| `backend` | [backend/Dockerfile](backend/Dockerfile)（Go 1.26 多阶段构建） | 等待 `mysql` & `redis` 均 `healthy` 后启动，监听 `:8080`，上传目录 `/app/uploads` 挂载 `uploads_data` 卷 | 不对宿主机暴露（仅 compose 内网） |
| `frontend` | [frontend/Dockerfile](frontend/Dockerfile)（Node 22 构建 + Nginx 1.27 Alpine） | 托管 Vue 3 静态产物，并通过 [deploy/nginx/default.conf](deploy/nginx/default.conf) 统一同源反代 `/api/`、`/uploads`、`/ws`（含 WebSocket `Upgrade`/`Connection` 头与 120s 读超时）及 `/healthz` | `80`（可通过 `FRONTEND_PORT` 覆盖） |

### 3. 环境变量、上传卷与默认账号

- **默认本地演示配置**：直接执行 `docker compose up -d --build` 时，`docker-compose.yml` 会为本地演示自动提供可用的默认环境变量，无需手动复制 `.env`。
- **自定义配置与生产注意事项**：可参考 [.env.example](.env.example) 执行 `cp .env.example .env` 后按需修改：
  - `docker-compose.yml` 会固定容器内依赖地址（`MYSQL_HOST=mysql`、`REDIS_ADDR=redis:6379`、`UPLOAD_DIR=/app/uploads`），避免被宿主机本地开发的 `127.0.0.1` 变量覆盖。
  - **生产环境部署前（`APP_ENV=production`）务必修改**：将 `MYSQL_PASSWORD`、`REDIS_PASSWORD` 替换为高强度随机口令，将 `JWT_SECRET` 替换为 32 字节以上的强随机密钥（`APP_ENV=production` 会拒绝含 `replace-with` / `change-me` 等占位符的密钥），并将 `CORS_ALLOWED_ORIGINS` 收敛为实际对外访问域名。**严禁将 `.env` 或真实密钥提交到仓库。**
- **上传文件持久化**：上传的图片、缩略图、普通文件、语音与头像均存储在命名卷 `uploads_data`（容器内 `/app/uploads`），重建容器不会丢失。
- **默认本地开发管理员**：用户名为 `admin`，密码与前端 E2E 默认配置相同，详见 [frontend/e2e/helpers/env.ts](frontend/e2e/helpers/env.ts) 中的 `getAdminCredentials()`。生产环境部署后请立即修改管理员密码。

### 4. 查看状态、重建与关闭

```bash
make docker-ps      # 查看四个容器健康状态（docker compose ps）
make docker-logs    # 查看最近日志（docker compose logs -f --tail=100）
make docker-build   # 仅重新构建前后端镜像（docker compose build）
make docker-down    # 停止并移除容器，保留 mysql_data / redis_data / uploads_data 数据卷
docker compose down -v  # 停止容器并清空全部持久化数据卷（谨慎执行）
```

---

## 本地开发启动（Go + Vite）

如需在宿主机直接运行源码进行前后端热更新开发，前端通过 Vite 开发代理连接本地 Go 后端，需同时启动 **MySQL 8.0**、**Redis 7**、**Go 后端** 与 **Vue 前端**。

### 1. 环境准备

- **Go**：1.22+（仓库 `backend/go.mod` 当前声明 `go 1.26.0`）
- **Node.js & npm**：建议 Node.js 20+ / 22+
- **MySQL 8.0** 与 **Redis 7**（可使用本机安装或 Docker 容器）

若使用 Docker 启动基础依赖，可参考如下方式拉起 MySQL 8.0 与 Redis 7（请自行替换口令占位符）：

```bash
docker run -d --name enterprise-im-mysql \
  -p 3306:3306 \
  -e MYSQL_ROOT_PASSWORD=<your_mysql_password> \
  -e MYSQL_DATABASE=enterprise_im \
  mysql:8.0

docker run -d --name enterprise-im-redis \
  -p 6379:6379 \
  redis:7 redis-server --requirepass <your_redis_password> --appendonly yes
```

### 2. 初始化数据库

将建表与默认种子脚本导入 MySQL 8.0（脚本会自动创建 `enterprise_im` 库及 12 张业务表，并写入本地开发管理员账号 `admin`）：

```bash
mysql -h 127.0.0.1 -P 3306 -u root -p < deploy/mysql/init.sql
```

> 默认本地开发管理员用户名为 `admin`，密码与前端 E2E 默认配置相同，详见 [frontend/e2e/helpers/env.ts](frontend/e2e/helpers/env.ts) 中的 `getAdminCredentials()`。请勿在生产环境使用默认测试口令。

### 3. 配置环境变量

后端默认读取 [backend/configs/config.yaml](backend/configs/config.yaml)，并支持通过环境变量覆盖敏感配置与运行参数。完整变量列表与默认值见 [.env.example](.env.example)。

运行前请在当前 Shell 中导出必要的敏感环境变量（切勿将真实密码或密钥提交到代码库）：

```bash
export MYSQL_HOST=127.0.0.1
export MYSQL_PORT=3306
export MYSQL_USER=root
export MYSQL_PASSWORD=<your_mysql_password>
export MYSQL_DATABASE=enterprise_im

export REDIS_ADDR=127.0.0.1:6379
export REDIS_PASSWORD=<your_redis_password>
export REDIS_DB=0

# 生产模式（APP_ENV=production）必须设置非占位符的 32 字节以上密钥
export JWT_SECRET=<replace-with-strong-random-secret>
```

### 4. 启动后端服务

```bash
# 方式一：使用 Makefile（默认监听 :8080）
make run

# 方式二：直接进入 backend 目录运行或构建
cd backend
go run ./cmd/server
# 或先编译：go build -o bin/enterprise-im-server ./cmd/server && ./bin/enterprise-im-server
```

验证后端与 MySQL/Redis 连通性：

```bash
curl -s http://127.0.0.1:8080/healthz
```

正常响应返回 HTTP 200 及 `"status":"ok","mysql":"ok","redis":"ok"`。

### 5. 启动前端应用

```bash
cd frontend
npm install
npm run dev
```

启动后在浏览器访问 `http://127.0.0.1:5173/`。Vite 默认通过 `frontend/vite.config.ts` 将 `/api`、`/uploads` 与 `/ws` 代理至 `IM_BACKEND_ORIGIN`（默认 `http://127.0.0.1:8080`）。

> 若需在隔离端口（如 `:8084` / `:5177`）快速拉起一套前后端联调栈，可参考并执行 [scripts/stage9-stack.sh](scripts/stage9-stack.sh)。

---

## 常用测试与校验命令

```bash
# Docker Compose 部署快捷命令
make docker-up
make docker-ps
make docker-logs
make docker-down

# 后端构建、单元测试与竞态检测（依赖 live MySQL/Redis 的用例需先导出 MYSQL_PASSWORD / REDIS_PASSWORD）
make build
make test
make test-race

# 前端类型检查与 Vitest 单元测试
cd frontend
npm run typecheck
npm test

# 前端 Playwright 端到端测试（可指向 Docker Compose 入口 http://127.0.0.1 或本地 Vite）
PLAYWRIGHT_BASE_URL=http://127.0.0.1 IM_BACKEND_ORIGIN=http://127.0.0.1 npm run test:e2e
```

---

## 目录结构

```text
.
├── .env.example                  # 环境变量模板（无真实密钥）
├── Makefile                      # 后端构建/测试与 Docker Compose 快捷命令
├── PROGRESS.md                   # 阶段开发进度与自检记录
├── PROJECT_GOALS.md              # 项目目标与一期技术基线规范
├── docker-compose.yml            # 一键启动 4 服务编排（mysql/redis/backend/frontend）
├── backend/                      # Go + Gin 后端服务源码与测试
│   ├── Dockerfile                # Go 1.26 多阶段构建镜像
│   ├── cmd/
│   │   ├── server/               # 服务入口与优雅停机编排
│   │   └── loadtest/             # 1000+ WS 客户端并发压测工具
│   ├── configs/                  # 默认 YAML 配置
│   ├── internal/                 # api / controller / service / repository / model / ws / mq / pkg
│   └── tests/                    # 集成测试
├── deploy/
│   ├── mysql/init.sql            # MySQL 8.0 初始化建表脚本（12 张表与本地管理员种子）
│   └── nginx/default.conf        # Nginx 静态托管与 /api、/uploads、/ws、/healthz 反代配置
├── docs/                         # 架构、API、ER 图、压测报告、联调记录与界面截图
├── frontend/                     # Vue 3 + TypeScript + Element Plus 客户端
│   ├── Dockerfile                # Node 22 构建 + Nginx 1.27 Alpine 多阶段镜像
│   ├── e2e/                      # Playwright E2E 测试套件
│   ├── src/                      # 页面视图、组件、Pinia Stores、Router 与 WSClient
│   └── tests/                    # Vitest 单元测试
└── scripts/                      # 联调启动脚本（stage9-stack.sh）
```

---

## 更多文档

- [系统架构与消息可靠性设计](docs/architecture.md)
- [REST API 与 WebSocket 协议文档](docs/api.md)
- [数据库设计与 ER 图](docs/er-diagram.md)
- [测试与千级并发压测报告](docs/test-report.md)
- [项目目标与技术方案基线](PROJECT_GOALS.md)
- [开发进度与阶段自检记录](PROGRESS.md)
- 第九阶段全链路联调记录：[社交与好友](docs/stage9/social.md) · [聊天与群组](docs/stage9/chat.md) · [断线重连补偿](docs/stage9/reconnect.md) · [管理后台与监管](docs/stage9/admin.md)
