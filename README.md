# Yuque HM

HarmonyOS 7 原生外壳 + ArkWeb 网页前端深度改造项目。

- Application ID：`com.noregret.yuquehm`。
- 新包名与旧版 `com.noregret.yuquemh` 属于不同应用身份，旧版应用数据不会自动迁移。

## 开发规则

- 只在 `main` 分支直接开发；不创建功能分支，不使用 PR。
- 每次推送到 `main` 都执行 ArkTS 编译；编译和校验通过后自动发布 GitHub Release。
- GitHub Release 的自定义二进制附件只发布未签名 `.hap`，不发布源码 ZIP。
- CI 失败时不发布。
- 每次发布使用唯一构建标签：`v<versionName>-build.<run_number>`。

## 技术路线

本项目不是重新实现语雀业务，也不使用语雀官方 OpenAPI。

- ArkUI：承载原生导航、系统交互和应用设置。
- ArkWeb：加载语雀官方 Web，复用用户自己的网页登录态与会员权限。
- Web Adapter：在受限的语雀页面来源内注入路由钩子、CSS 和交互适配。
- Native Bridge：仅在确有原生能力需求时开放最小化、来源受限的接口。

Cookie 由 ArkWeb 的 Web 会话管理；应用不读取、不导出、不记录 Cookie 或登录凭据。

## 开发基线

- HarmonyOS 7 / API 26.0.0
- Command Line Tools 26.0.0.851
- Hvigor 6.26.8
- JDK 21
- Node.js 24.14.1
- ArkTS / ArkUI / ArkWeb / Stage 模型

## CI 构建与发布

GitHub Actions 在每次 `main` 推送后执行：

1. 校验工程配置、DOM 诊断脚本语法，并确认签名配置为空。
2. 使用带版本缓存的 HarmonyOS Command Line Tools。
3. 校验工具链压缩包 SHA-256。
4. 执行 Release 模式 ArkTS/HAP 编译。
5. 验证 HAP ZIP 完整性、`-unsigned.hap` 文件名及无签名元数据。
6. 将唯一的未签名 HAP 上传到 GitHub Release。

工具链版本固定为 26.0.0.851；缓存命中后不重复下载约 2.3 GB 的工具包。CI 不需要开发者证书、私钥或 GitHub Secrets 中的签名材料。

## 页面结构诊断

在 HM 顶部点击“结构”，可采集当前语雀页面的 DOM 结构摘要，并复制诊断报告。

诊断报告仅包含：
- 页面主机名、路由深度、布局尺寸和页面状态。
- 常见语义节点、按钮、链接、输入框和编辑器类型的数量。
- `#ReactApp` 下限深度、限节点数的广度优先 DOM 结构。
- `#ReactApp`、`.m-wrapper`、`.m-header`、`.m-content`、Dashboard 和页脚等关键节点的匹配数量及结构摘要。

结构树最多遍历 120 个节点、5 层深度，每个节点最多展开 12 个直接子节点。广度优先遍历优先覆盖同级区域，避免深层大分支耗尽预算。

诊断报告不会读取页面正文、输入框内容、完整 URL、链接目标、Cookie 或浏览器存储，也不会修改 DOM。采集仅在用户主动点击时执行，并且只允许 HTTPS 的 `yuque.com` 页面。报告使用主机名而非完整 Origin，避免复制到 Markdown 时被自动转换为链接。

CI 在下载 HarmonyOS 工具链之前，先用 Node.js 内置 JavaScript 解析器检查注入脚本语法及隐私约束，不新增 npm 依赖。

## 发布产物说明

Release 附件格式：

`yuque-hm-v<versionName>-build.<run_number>-unsigned.hap`

HAP 为 Release 构建，但不包含开发者签名证书或 Profile。**未签名 HAP 不能直接作为普通真机安装包使用**；安装前需要使用自己的授权证书和 Profile 完成签名。

本仓库不会保存或发布任何 `.p12`、`.cer`、`.p7b` 或签名密码。

## 本地构建

使用 DevEco Studio 26.0.0 打开仓库根目录，或配置兼容 API 26 的 Command Line Tools，然后执行：

```bash
hvigorw assembleHap --mode module -p product=default -p module=entry@default -p buildMode=release --no-daemon
```

未签名 HAP 默认位于：

`entry/build/default/outputs/default/entry-default-unsigned.hap`

## 当前里程碑

P1：语雀页面结构诊断与适配准备。

- ArkUI 原生标题栏、返回和刷新。
- 加载语雀 Web 首页。
- 开启 JavaScript、DOM Storage 和图片访问。
- 仅对 `www.yuque.com` 注入轻量路由钩子。
- 用户主动触发限额 DOM 结构诊断，报告不包含正文、输入值、完整 URL 或登录凭据。
- 依据真机报告建立稳定的选择器适配层；在确认具体页面节点前，不批量隐藏或重排网页结构。

## 非目标

- 不调用语雀官方 OpenAPI。
- 不提取或上传 Cookie / Token。
- 不绕过语雀账号本身的会员权限。
- 不在未验证 DOM 结构前批量隐藏或重排网页节点。
