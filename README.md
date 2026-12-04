# Yuque MH

HarmonyOS 7 原生外壳 + ArkWeb 网页前端深度改造项目。

## 当前路线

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
- ArkWeb 系统默认 M144 内核

## 当前里程碑

P0：工程骨架与 ArkWeb 入口。

- 原生标题栏、返回和刷新。
- 加载语雀 Web 首页。
- 开启 JavaScript、DOM Storage 和图片访问。
- 仅对 `www.yuque.com` 注入轻量路由钩子。
- 暂不修改语雀 DOM 结构，待真机检查页面结构后再建立稳定的选择器适配层。

## 构建

使用 DevEco Studio 26.0.0 打开仓库根目录，完成本机签名配置后构建 `entry` 模块。

当前仓库不提交签名证书、私钥或个人开发者配置。

## 非目标

- 不调用语雀官方 OpenAPI。
- 不提取或上传 Cookie / Token。
- 不绕过语雀账号本身的会员权限。
- 不在未验证 DOM 结构前批量隐藏或重排网页节点。

## 兼容性

当前目标和最低兼容版本均设为 API 26.0.0（HarmonyOS 7）。如果后续需要覆盖 HarmonyOS 6，需要单独下调 compatibleSdkVersion 并验证所有新 API 的降级路径。
