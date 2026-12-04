# Yuque MH

HarmonyOS 7 原生外壳 + ArkWeb 网页前端深度改造项目。

## 开发规则

- 只在 `main` 分支直接开发；不创建功能分支，不使用 PR。
- 每次推送到 `main` 都执行 CI；检查通过后自动生成 GitHub Release。
- CI 失败时不发布。
- 每次发布使用唯一构建标签：`v<versionName>-build.<run_number>`。

## 当前技术路线

本项目不是重新实现语雀业务，也不使用语雀官方 OpenAPI。

- ArkUI：承载原生导航、系统交互和应用设置。
- ArkWeb：加载语雀官方 Web，复用用户自己的网页登录态与会员权限。
- Web Adapter：在受限的语雀页面来源内注入路由钩子、CSS 和交互适配。
- Native Bridge：仅在确有原生能力需求时开放最小化、来源受限的接口。

Cookie 由 ArkWeb 的 Web 会话管理；应用不读取、不导出、不记录 Cookie 或登录凭据。

## 开发基线

- HarmonyOS 7
- API 26.0.0
- DevEco Studio 26.0.0
- ArkTS / ArkUI / ArkWeb
- Stage 模型

## 当前里程碑

P0：工程骨架与 ArkWeb 入口。

- 原生标题栏、返回和刷新。
- 加载语雀 Web 首页。
- 开启 JavaScript、DOM Storage 和图片访问。
- 仅对 `www.yuque.com` 注入轻量路由钩子。
- 暂不修改语雀 DOM 结构，待真机检查页面结构后再建立稳定的选择器适配层。

## CI 与发布说明

当前 CI 已自动执行配置校验，并在通过后发布源代码快照 ZIP。

**当前还不会发布可安装 HAP。** HarmonyOS 7 的 HAP 构建需要匹配版本的 Command Line Tools / SDK、Hvigor、JDK 21，以及可用的签名材料。官方流水线要求 Linux 至少 8 GB 内存（推荐 16 GB）和约 100 GB 磁盘空间。完成专用构建环境和签名密钥配置后，再把 HAP 构建与签名接入同一发布工作流；签名材料只放 GitHub Secrets 或受控 Runner，不提交仓库。

## 本地构建

使用 DevEco Studio 26.0.0 打开仓库根目录，完成本机签名配置后构建 `entry` 模块。

当前仓库不提交签名证书、私钥或个人开发者配置。

## 非目标

- 不调用语雀官方 OpenAPI。
- 不提取或上传 Cookie / Token。
- 不绕过语雀账号本身的会员权限。
- 不在未验证 DOM 结构前批量隐藏或重排网页节点。
