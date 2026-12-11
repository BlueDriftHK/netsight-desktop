# NetSight Desktop

**Windows 上单文件、零依赖的网络诊断工具。** 一个 **270 KB** 的 exe：测延迟丢包、并发对比 8 家 DoH、直读 TLS 证书链、拆 HTTP 五段耗时、审计站点安全头。不装运行时、不嵌浏览器、不上传数据。

[![version](https://img.shields.io/badge/version-1.4.0-2f6feb)](#)
[![platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D4)](#)
[![runtime](https://img.shields.io/badge/runtime-.NET%204.8%20(built--in)-6e7781)](#)
[![deps](https://img.shields.io/badge/dependencies-0-brightgreen)](#)
[![license](https://img.shields.io/badge/license-AGPL--3.0-blue)](LICENSE)

![界面](docs/screenshot-dark.png)

---

## 三十秒了解它

| | |
|---|---|
| **体积** | 270 KB，单个 exe，无 DLL、无安装包 |
| **依赖** | 0 —— 只用系统自带的 .NET Framework 4.8 与 `csc.exe` 编译 |
| **界面** | 14 个页面，深色 / 浅色 / 跟随系统，200% DPI 自适应 |
| **自检** | 38 项断言 + 全按钮 UI 回归，CI 里都跑 |
| **出站** | 只在你点按钮时发生；零遥测、零广告、零埋点 |
| **权限** | 普通用户（`asInvoker`），不装服务、不开端口、不改系统代理 |

## 为什么不做成网页

浏览器有硬限制，桌面进程没有：

| 能力 | 浏览器 | 桌面 |
|---|---|---|
| 证书链 / SAN / 剩余天数 | 只有"有效/无效" | 原生直读整条链 |
| ICMP ping | 不允许 | `iphlpapi`，免管理员 |
| DoH 端点对比 | 受 CORS 限制 | 8 家并发 |
| 逐跳路由 / 端口探测 | 做不到 | `tracert` + 22 端口并发 |
| 关掉窗口继续监控 | — | 托盘常驻 + 定时体检 |
| 脚本调用 | 需自建客户端 | `--check --json` + 退出码 |

> 同源的 Web 版：[NetSight Pro](https://github.com/BlueDriftHK/CF-workers-netdiag)（Cloudflare Worker）。

## 功能一览

**诊断**：概览（网卡/网关/出口 IP 归属）· 延迟与丢包（TCP/ICMP/TLS，P95+抖动+丢包）· DNS 对比（8 家 DoH + DNSSEC AD + 一致性 + 域名体检 + DNSBL）· TLS 证书（链/签发者/剩余天数/SAN/主机匹配）· HTTP 计时（DNS→TCP→TLS→首字节→传输 五段占比 + 资源瀑布）

**体检与监控**：站点体检（6 跳重定向 + 12 项安全头，A~F）· 一键体检（六项加权 + 建议 + 批量对比）· 质量监控（P50/P95/P99 + 卡顿时间线）

**工具**：带宽测速 · 进阶工具（WebSocket / 缓冲区膨胀 / 多流 / CPU 基准 / 出口一致性）· 泄漏与节点（WebRTC srflx vs HTTP 出口、多节点对比）· 端口与路由

**记录与系统**：本地历史（JSONL + 趋势图 + CSV/HTML 报告 + 对比最近两条）· 设置（主题/字号/开机自启/页面默认值/定时体检）

> 每个页面测什么、阈值怎么判、结果怎么读 —— 见 [完整文档](https://github.com/BlueDriftHK/netsight-desktop/wiki)。

## 快速开始

1. 到 [Releases](https://github.com/BlueDriftHK/netsight-desktop/releases) 下载 `NetSight-x.y.z-portable.zip`（约 250 KB）
2. 解压，双击 **`启动 NetSight.cmd`**（绕开未签名程序的 SmartScreen 提示）
3. 按 **`F1`** 跑一键体检

Windows 10/11 自带 .NET Framework 4.8，**不需要安装任何东西**。

## 命令行

```powershell
NetSight.exe --check example.com              # 单目标体检，人读
NetSight.exe --check a.com,b.com --json       # 多目标，机器读
NetSight.exe --tray                           # 静默启动到托盘
NetSight.exe --selftest                       # 38 项自检
```

退出码：`0` 全通过 / `1` 有问题 / `2` 参数错误。

```powershell
# 巡检：分数低于 70 报警
$r = & .\NetSight.exe --check a.com,b.com --json --quiet | ConvertFrom-Json
$r.results | Where-Object { $_.score -lt 70 } | ForEach-Object { "警告: $($_.target) $($_.score) 分" }
if ($LASTEXITCODE -ne 0) { exit 1 }
```

## 快捷键

`F5` 重跑当前页 · `F1` 一键体检 · `Ctrl+K` 命令面板（`dns bing.com`）· `Ctrl+F` 查找 · `Ctrl+S` 导出 HTML 报告 · `Ctrl+T` 切换主题 · `Ctrl+L` 清屏

## 构建

只需要 Windows 自带的编译器，**不需要** .NET SDK / Node / NuGet / 联网：

```powershell
pwsh -File .\build.ps1              # dist\NetSight.exe
pwsh -File .\build.ps1 -Cli         # 附带控制台版
pwsh -File .\build.ps1 -Sign        # 本机自签名
.\dist\NetSight-cli.exe --selftest  # 38 项回归
```

## 文档

| 文档 | 内容 |
|---|---|
| [Wiki（中文，单页）](https://github.com/BlueDriftHK/netsight-desktop/wiki) | 完整手册：快速开始 / 14 页详解 / 命令行 / 设置 / 故障排查 / 常见问题 / 构建与签名 / 更新日志 |
| [Wiki (English)](https://github.com/BlueDriftHK/netsight-desktop/wiki/Home.en) | 同一份英文版 |
| [项目主页](docs/index.html) | GitHub Pages 落地页（`docs/` 目录） |
| [SECURITY.md](SECURITY.md) | 漏洞报告流程、威胁模型、设计边界 |
| [CONTRIBUTING.md](CONTRIBUTING.md) | 代码约束、验证流程、PR 检查项 |
| [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) | 行为准则（含扫描结果的脱敏红线） |
| [docs/README-full.md](docs/README-full.md) | 带算法口径、架构说明、完整 FAQ 的长版 README |

## 仓库结构

```
src/            C# 源码（约 5000 行，C# 5 语法，WinForms 自绘）
  Core.cs       网络原语：ICMP / TCP / DoH / TLS / HTTP / 站点体检 / 端口 / 历史
  Extras*.cs    一键体检 / 质量监控 / WebRTC / 瀑布 / 报告
  Program*.cs   主窗、页面构建、DPI、主题、托盘
  Cli.cs        命令行 --check（文本 / JSON）
  SelfTest.cs   38 项自检
docs/           主页 index.html + 截图 + 长版 README
wiki/           Wiki 源文件（中英单页 + 多页归档）
tools/          签名、图标生成、Wiki 批量发布
.github/        CI（构建 + 自检）与发版工作流
```

## 已知限制（诚实版）

1. **HTTP 协议版本**：工具用 HTTP/1.1 探测；真实 h2 协商在部分 Windows 上被 WinHTTP 拒绝（错误 12018），界面会标注「未获知真实协议」而不是编一个数。
2. **ICMP** 可能被安全软件按程序拦截，会自动退回 TCP 测量。
3. **自签名证书**只在本机受信任，发给别人会显示「签名无效」——请用启动器分发。
4. **证书吊销状态**不做实时校验（避免每次等 OCSP 超时）。
5. **资源瀑布**不执行 JavaScript，只看 HTML 里声明的外链。

## 许可

[GNU AGPL-3.0](LICENSE)（与同源的 [NetSight Pro](https://github.com/BlueDriftHK/CF-workers-netdiag) 一致）。

- 可以自由使用、修改、再分发，但**分发修改版时必须一并提供完整源码**（本仓库即源码）
- 本工具是本地桌面程序，不与用户做远程网络交互，因此不触发 AGPL 第 13 条（网络服务条款）；若你把它改造成对外提供服务的形态，则该条款生效
- 许可证正文以 [LICENSE](LICENSE) 为准

仅用于诊断**你自有或已获授权**的网络与站点；未经授权的扫描或探测可能违法。
