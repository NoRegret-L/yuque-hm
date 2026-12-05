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

1. 校验工程配置、DOM 诊断脚本和首页菜单脚本语法，并确认签名配置为空。
2. 使用 Node.js 内置 VM 对菜单选择器和 HTTPS 来源保护执行行为冒烟测试。
3. 使用带版本缓存的 HarmonyOS Command Line Tools。
4. 校验工具链压缩包 SHA-256。
5. 执行 Release 模式 ArkTS/HAP 编译。
6. 验证 HAP ZIP 完整性、`-unsigned.hap` 文件名及无签名元数据。
7. 将唯一的未签名 HAP 上传到 GitHub Release。

工具链版本固定为 26.0.0.851；缓存命中后不重复下载约 2.3 GB 的工具包。CI 不需要开发者证书、私钥或 GitHub Secrets 中的签名材料。脚本检查在工具链下载之前执行，不增加 npm 依赖。

## 首页原生菜单适配

真机 DOM 报告确认首页存在以下结构：

- `#ReactApp .m-wrapper > #header.m-header`
- `.navi-left > .btn-burger`
- `.m-header-logo`
- `.navi-right > .navi-new`
- `.m-content`
- `[data-testid="dashboard-index"]`

当前版本在 ArkUI 顶部工具栏增加“菜单”按钮。用户主动点击时，ArkTS 通过 ArkWeb `runJavaScript()` 检查当前 HTTPS 来源，并且只在菜单选择器唯一、可见时调用原网页 `.btn-burger` 的 `click()`。

这一步复用语雀自己的 React 菜单事件，不重新实现抽屉，不修改 DOM/CSS，不读取正文、链接目标或登录凭据。网页原菜单暂时保留，作为真机验证期间的回退入口。确认原生按钮能稳定打开同一个菜单后，再在后续版本隐藏重复的网页入口。

## 页面结构诊断

在 HM 顶部点击“结构”，可采集当前语雀页面的 DOM 结构摘要，并复制诊断报告。

诊断报告仅包含：
- 页面主机名、路由深度、布局尺寸和页面状态。
- 常见语义节点、按钮、链接、输入框和编辑器类型的数量。
- `#ReactApp` 下限深度、限节点数的广度优先 DOM 结构。
- `#ReactApp`、`.m-wrapper`、`.m-header`、`.m-content`、Dashboard 和页脚等关键节点的匹配数量及结构摘要。

结构树最多遍历 120 个节点、5 层深度，每个节点最多展开 12 个直接子节点。广度优先遍历优先覆盖同级区域，避免深层大分支耗尽预算。

诊断报告不会读取页面正文、输入框内容、完整 URL、链接目标、Cookie 或浏览器存储，也不会修改 DOM。采集仅在用户主动点击时执行，并且只允许 HTTPS 的 `yuque.com` 页面。报告使用主机名而非完整 Origin，避免复制到 Markdown 时被自动转换为链接。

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

P1.2：首页原生菜单交互验证。

- ArkUI 原生工具栏提供“菜单”入口。
- 点击时通过受 HTTPS Yuque 来源保护的 ArkWeb `runJavaScript()` 触发网页原有菜单。
- 网页原菜单保留，作为验证阶段的回退入口。
- 不重写抽屉、不修改网页 DOM/CSS、不影响语雀登录、会员或编辑器。
- 下一阶段根据真机验证结果决定隐藏重复网页入口，并继续适配 Dashboard。

## 非目标

- 不调用语雀官方 OpenAPI。
- 不提取或上传 Cookie / Token。
- 不绕过语雀账号本身的会员权限。
- 不在未验证 DOM 结构前批量隐藏或重排网页节点。
