# MaaYuan 排错助手

供千问办公等支持 Skill 和本地操作的助手使用，面向如鸢、代号鸢玩家。根据 [MaaYuan 文档](https://github.com/syoius/MaaYuan-docs) 整理，非官方项目。

## 下载与使用

从 [最新发布](https://github.com/niechy/maayuan-troubleshoot/releases/latest) 下载附件 **maayuan-troubleshoot.zip**，保留 SKILL.md 和 scripts 目录的相对位置。在支持本地技能的客户端中导入，将 MaaYuan 安装目录添加到工作区。需要千问办公直接读取本机日志、执行检查和协助修复时，请在信任该技能的前提下选择「全部权限」或「完全访问」。排错结束后可以恢复原权限。也可选择手动排查。开启权限不会自动同意提交案例。

可以直接说「MaaYuan 更新后连不上 MuMu，请检查本机日志和连接设置」或「抄作业十几秒就结束了，帮我排查」。

## MuMu 模拟器排查

Windows MuMu 12 v4.0.0.3179 及以上支持通过 [MuMuManager](https://mumu.163.com/help/20240807/40912_1170006.html) 只读查询启动阶段、实例地址、游戏运行状态和显示设置。多开时先确认目标。缺少管理器或 Python 时可按界面排查。管理器原始输出不会随反馈上传。

## 自动检查版本

排错时先读取安装目录的 interface.json，通过 Mirror酱 公开 API 查询同平台、同渠道最新版本。查版本免费，无需 CDK。脚本仅发送固定工具名、系统、架构和渠道参数。联网失败仍可继续本地诊断。Windows 脚本加 `-Offline` 或 Mac 脚本加 `--offline` 可跳过联网。

## 权限与范围

Windows PowerShell 和 macOS Shell 脚本只读检查本机环境和近期日志关键词。助手可结合本地工具继续定位故障、调整获准修改的设置并复测。涉及安装、提权、结束进程、覆盖文件或对外提交信息时，请先核对操作范围。分享日志前请移除个人信息和连接码。

## MaaYuan 下载与更新

MaaYuan 本身免费，可从[Mirror酱](https://mirrorchyan.com/zh/projects?rid=MaaYuan&source=navtop)（付费分发）、[GitHub Releases](https://github.com/syoius/MaaYuan/releases)（免费）、[官网导航站](https://maayuan.com)（网盘分流，版本可能滞后）获取。软件内的自动更新渠道可选 Mirror酱 或 GitHub。

## 可选的脱敏排错反馈

助手根据真实排查过程自动整理 Markdown，覆盖已解决、部分解决、未解决和待验证四种结果。内容包括环境、触发条件、脱敏的报错片段、判断依据、逐步尝试、修复动作、复测结果和排查建议。无需模拟故障或填表。请在同意前查看完整预览，确认无个人信息。敏感值用 xxx 代替，保留有用的技术上下文。自动检测无法识别所有敏感内容。拒绝或不回复不会发送，不影响排错。

接收地址为 https://47.104.196.213/v2/case ，发送前核对服务器证书的 SHA-256 指纹，再验证 HTTPS 连接。网络连接会暴露来源 IP，接收程序不记录 IP。每份案例单独保存在维护者的服务器，不公开展示。可以拒绝，拒绝不影响排错。上报需要 Python 3.10+，不依赖第三方库。
