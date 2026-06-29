# Grape Server

- Rails API project powered by Grape, PostgreSQL, JWT, Jbuilder and Pagy,缓存（Solid Cache）,队列（Solid Queue）,Action Cable,Active Storage,测试框架
- 直接从路由和参数声明产出 OpenAPI 文档,代码就是文档,不用单独去写API文档
- 得益于grape项目结构的一致性,本项目增加了 **单表 CRUD 代码生成器** (Rails 项目本身就有很多脚手架,但很多时候我们并不清晰知道api的参数,所以使用了grape,具体参见README.md  **单表 CRUD 代码生成器**)
- Grape 的价值在于2012年起就把"声明式 API + 自动文档"做得很完善，是这个范式的优秀实践之一,并且代码和Rails 一样很简短,从下图就可见一斑.

<img width="2848" height="1932" alt="图片" src="https://github.com/user-attachments/assets/63bc14c9-962f-408b-9851-cae830986d76" />
<img width="1521" height="1022" alt="图片" src="https://github.com/user-attachments/assets/5d0b793d-7aa7-438a-8611-3a013c0396e7" />


## Stack

- Ruby 4.0.1
- Rails 8.1.3 (API-only)
- PostgreSQL
- Grape + grape-swagger (REST-like API + 自动 Swagger 文档)
- JWT (无状态鉴权)
- bcrypt (`has_secure_password`)
- discard (软删除)
- pagy (分页)
- Jbuilder (JSON 视图)

## 为什么选择 Rails + Grape 写 API

### Rails 提供的底座

- **Active Record**：宇宙第一的 ORM，迁移、关联、枚举、回调、校验开箱即用，单表/多表 CRUD 几乎零样板。
- **生态完备**：缓存（Solid Cache）、队列（Solid Queue）、Action Cable、Active Storage、测试框架、安全审计（brakeman/bundler-audit）一应俱全，无需拼装第三方。
- **约定胜配置**：目录结构、自动加载、环境分离、数据库管理、资产编译都有标准答案，团队上手成本极低。
- **性能与稳定性**：Puma 多线程、Bootsnap 加速启动、Thruster 静态加速，生产可用。
- **长期维护**：Rails 8 持续演进，社区庞大，重大安全补丁及时。

### Grape 在 API 层的增益

Rails 自带的 `ActionController::API` 足以写 API，但当接口数量增长、需要严格契约时，Grape 的价值就凸显出来：

- **声明式路由与参数**：`requires`/`optional` + 类型 + 取值范围，参数校验由框架完成，业务代码只需处理合法输入。相比手写 strong parameters + `before_action`，样板代码大幅减少。
- **版本化与命名空间内建**：`version "v1", using: :path` + `prefix :admin`，多端（admin / miniapp）、多版本并存零冲突，路由树清晰。
- **统一的错误处理**：`rescue_from` + `error!` 把校验错误、鉴权失败、业务异常统一成一致的 JSON 结构，前端无需猜格式。
- **Swagger 自动生成**：`grape-swagger` 直接从路由和参数声明产出 OpenAPI 文档，`grape-swagger-rails` 提供 Try-it-out UI，接口即文档，告别手写文档与代码脱节。
- **Helper 复用**：鉴权、分页等横切逻辑以模块形式注入，跨接口复用且可测试。
- **与 Rails 无缝集成**：复用 Active Record 模型、Jbuilder 视图、中间件栈，不引入第二套运行时。

简言之：**Rails 管数据与基础设施，Grape 管接口契约与版本治理**。两者互补，在中小型到中大型 API 项目中能显著降低样板代码、保证接口一致性，并让文档与代码同源。

## API layout

Grape APIs live under `app/grape`.

```text
app/grape
├── api.rb                          # 顶层挂载 + 全局 Swagger
├── jbuilder_formatter.rb           # Grape <-> Jbuilder 桥接
├── swagger_documentation.rb
├── admin
│   └── v1
│       ├── base.rb                 # admin v1 基类，注入鉴权/分页 helper
│       ├── auth.rb                 # POST /auth/login 签发 JWT
│       ├── health.rb
│       ├── users.rb                # admin 用户 CRUD（软删除 + 分页）
│       └── helpers
│           ├── authentication.rb   # JWT 解码 / Bearer 校验
│           └── pagination.rb       # pagy 分页封装
└── miniapp
    └── v1
        ├── base.rb
        └── health.rb
```

Mounted routes:

- `GET  /api/admin/v1/health`
- `POST /api/admin/v1/auth/login`
- `GET  /api/admin/v1/profile/me`     (需 Bearer token)
- `GET  /api/admin/v1/users`          (需 Bearer token，支持 `page` / `per_page`)
- `GET  /api/swagger_doc`
- `GET  /api/admin/v1/swagger_doc`

## Setup

```bash
bundle install
bin/rails db:create
bin/rails db:migrate
bin/rails db:seed
bin/rails server
```

Create an initial admin user (development 默认密码见 `db/seeds.rb`，生产环境必须设置):

```bash
ADMIN_PASSWORD=your_password bin/rails db:seed
```

If your local PostgreSQL user is not the same as your system user, set:

```bash
export POSTGRES_USER=your_user
export POSTGRES_PASSWORD=your_password
export POSTGRES_HOST=localhost
export POSTGRES_PORT=5432
```

Run tests:

```bash
bin/rails test
```

## 分页

列表接口基于 [pagy](https://ddnexus.github.io/pagy/) 实现，统一返回结构：

```json
{
  "code": 200,
  "message": "操作成功!",
  "data": [ /* 记录数组 */ ],
  "page": {
    "current_page": 1,
    "per_page": 20,
    "total_count": 100,
    "total_pages": 5,
    "next_page": 2,
    "prev_page": null
  }
}
```

查询参数：`?page=1&per_page=20`（`per_page` 上限 100，越界页返回空数组而非报错）。

在接口中复用：

```ruby
pagy, records = paginate(Model.kept.order(id: :desc), page: params[:page], limit: params[:per_page])
{ records: records, page: pagy_metadata(pagy) }
```

## 单表 CRUD 代码生成器

新建表后，可一键生成该表的单表 CRUD（模型、Grape API、Jbuilder 视图），并自动挂载到对应命名空间的 `base.rb`。

### 用法

```bash
# 1. 先建表（常规 Rails 流程）
bin/rails g model Product name:string sku:string price:decimal available:boolean
bin/rails db:migrate

# 2. 生成 CRUD（默认 admin/v1 命名空间）
bin/rails "grape:crud[Product]"

# 指定命名空间和版本
bin/rails "grape:crud[Order,admin,v1]"

# 仅预览，不写文件
DRY_RUN=1 bin/rails "grape:crud[Product]"

# 覆盖已存在的生成文件
FORCE=1 bin/rails "grape:crud[Product]"
```

### 生成内容

- `app/models/<name>.rb`（若已存在则跳过，除非 `FORCE=1`）
- `app/grape/admin/v1/<names>.rb`（Grape CRUD API：list / create / show / update / delete）
- `app/views/admin/v1/<names>/_<name>.json.jbuilder`（字段局部模板）
- `app/views/admin/v1/<names>/index.json.jbuilder`（列表，含分页）
- `app/views/admin/v1/<names>/show.json.jbuilder`（单条）
- 自动在 `base.rb` 追加 `mount <Names>`

### 自动识别的表约定

| 表特征 | 生成行为 |
|--------|----------|
| `discarded_at` 列 | 模型 `include Discard::Model`；查询用 `.kept`；删除用 `discard!`（软删除） |
| 无 `discarded_at` | 删除用 `destroy!`（硬删除） |
| `password_digest` 列 | 模型 `has_secure_password`；参数加 `password`/`password_confirmation`；输出排除 digest |
| 整数列且模型已定义 enum | 参数生成 `values: Model.<col>s.keys`，类型 String |
| `id` / `created_at` / `updated_at` | 不进参数，自动进输出 |

类型映射：`string/text/uuid → String`、`integer/bigint → Integer`、`boolean → Boolean`、`decimal → BigDecimal`、`datetime → DateTime`、`date → Date`、`float → Float`。

生成的代码风格与现有 `users.rb` 完全一致，复用 `paginate` / `pagy_metadata` 以及 `common/_page`、`common/_response_status` 模板。
