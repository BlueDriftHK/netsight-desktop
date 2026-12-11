# NetSight Desktop

**Windows 上单文件、零依赖的网络诊断工具。** 一个 270 KB 的 exe，双击就能测延迟、查 DNS、读证书、拆 HTTP 分段、做站点体检，全部在你本机完成——不装运行时、不嵌浏览器、不上传任何数据。

[![version](https://img.shields.io/badge/version-1.4.0-2f6feb)](#)
[![platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D4)](#)
[![runtime](https://img.shields.io/badge/runtime-.NET%20Framework%204.8%20(built--in)-6e7781)](#)
[![deps](https://img.shields.io/badge/dependencies-0-brightgreen)](#)
[![license](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![build](https://github.com/BlueDriftHK/netsight-desktop/actions/workflows/build.yml/badge.svg)](https://github.com/BlueDriftHK/netsight-desktop/actions/workflows/build.yml)

![界面 · 深色](docs/screenshot-dark.png)

<details>
<summary>浅色主题</summary>

![界面 · 浅色](docs/screenshot-light.png)

</details>

---

## 为什么有桌面版

[NetSight Pro](https://github.com/BlueDriftHK/CF-workers-netdiag) 是跑在 Cloudflare Worker 上的网页版，诊断逻辑几乎全在浏览器里。桌面版不是"把网页塞进壳里"，而是用 C# / WinForms 重写——**浏览器拿不到的东西，桌面进程能直接读**：

| 能力 | 网页版 | 桌面版 |
|---|---|---|
| 证书链、SAN、签发者、剩余天数 | 只能看浏览器给的有限信息 | 原生 `SslStream` 直读整条链 |
| ICMP ping | 浏览器不允许发 ICMP | `iphlpapi!IcmpSendEcho`，**不需要管理员** |
| DNS 解析器对比 | 受 CORS 限制 | 任意 DoH 端点并发 |
| HTTP 分段计时 | Performance API 精度有限 | 自己发 socket，DNS/TCP/TLS/首字节/传输逐段测 |
| WebRTC 泄漏 | 只能看到浏览器候选 | 手写 STUN Binding 解析 `XOR-MAPPED-ADDRESS` |
| 逐跳路由 / 端口探测 | 做不到 | `tracert` + 22 端口并发探测 |
| 关掉浏览器后继续监控 | — | 托盘常驻 + 定时巡检 + 分数下降通知 |

---

## 功能

14 个页面，覆盖从链路到应用层的常用排障动作。

| 页面 | 内容 |
|---|---|
| **概览** | 主机名/系统/网卡（IPv4·IPv6·DNS·速率·MAC）/默认网关 ICMP/系统 DNS/出口 IP + ASN 归属 |
| **延迟与丢包** | TCP 443 · TCP 80 · ICMP · TLS 握手 四种探测，多轮采样给 p50/p95/抖动/丢包与评级 |
| **DNS 对比** | 8 个 DoH 解析器并发（Cloudflare/Google/AliDNS/腾讯/360/DNS.SB/Quad9/AdGuard），显示耗时、DNSSEC `AD` 位、多数派一致性；域名体检（SPF/DMARC/DKIM/DNSSEC/CAA/MTA-STS 共 10 项 + A~F）；DNSBL 黑名单反查 |
| **TLS 证书** | 协议、握手耗时、主题/签发者、有效期与剩余天数、签名算法、密钥长度、SAN、指纹、链校验层级、是否覆盖主机 |
| **HTTP 计时** | 原始 socket 发 GET，逐段测量 DNS → TCP → TLS → 首字节 → 传输，并给出占比条；**资源瀑布**：抓 HTML → 解析外链 → 并发实测每个资源 |
| **站点体检** | 最多 6 跳重定向逐跳记录 + 12 项安全审计（HSTS/CSP/点击劫持/nosniff/Referrer-Policy/Permissions-Policy/COOP/Server 泄露/协议/证书链），100 分制 A~F |
| **一键体检** | 六项加权评分（连通性/延迟/DNS/HTTP/证书/安全头），输出失分明细与建议；**常用目标下拉** + **批量体检**（逗号分隔多目标，出对比表） |
| **质量监控** | 长时采样 RTT，p50/p95/p99、最大、抖动、丢包与卡顿时间线（`·` 正常 `+` 偏慢 `!` 卡顿 `x` 失败），可中途停止 |
| **带宽测速** | 下载（实时瞬时速率）/ 上传吞吐 |
| **进阶工具** | WebSocket 握手 + Echo 往返、缓冲区膨胀（空闲 vs 饱和 RTT + A~F）、多流并发、CPU 基准（自校准 ops/ms）、出口一致性（4 个 IP 源交叉验证） |
| **泄漏与节点** | WebRTC 泄漏（STUN srflx vs HTTP 出口，带自动重试）；多节点对比（并发请求 `/node-ping`，表格 + 延迟条形图） |
| **端口与路由** | 22 个常见端口并发探测（开放/关闭/过滤）+ `tracert` 逐跳 |
| **本地历史** | JSONL 记录、最近 300 条浏览、CSV 导出、GDI+ 自绘趋势图、全页 HTML 报告导出、对比最近两条记录、清空 |
| **设置** | 主题（深色/浅色/**跟随系统**）、输出字号、开机自启、托盘行为、页面默认值、DNS 优先级、常用目标、定时体检、数据位置、保存/恢复默认 |

---

## 快速开始

### 直接用

1. 到 [Releases](../../releases) 下载 `NetSight-x.y.z-portable.zip`
2. 解压，双击 **`启动 NetSight.cmd`**
3. 完事 —— 不需要安装任何东西（Win10/11 自带 .NET Framework 4.8）

> 为什么不直接双击 exe？因为它没有商业代码签名证书，会触发 SmartScreen 的"未知发行者"提示。启动器走 `cmd.exe` 的 `CreateProcess`，不经过该检查。见 [常见问题](#常见问题)。

### 命令行

```powershell
# 单目标体检
NetSight.exe --check example.com

# 多目标 + JSON（适合脚本 / CI / 巡检）
NetSight.exe --check a.com,b.com --json --quiet

# 其他参数
NetSight.exe --tray          # 静默启动到托盘
NetSight.exe --selftest      # 38 项无界面自检，报告写同目录
NetSight.exe --page 13       # 直接打开设置页
NetSight.exe --light         # 强制浅色（--dark 强制深色）
```

`--check` 的退出码：`0` 全通过 · `1` 有目标存在问题 · `2` 参数错误。

JSON 字段：`score / grade / latency_ms / ttfb_ms / http_status / protocol / tls{days_left,issuer,chain_ok,matches_host} / checks[] / advice[]`

```powershell
# 例：巡检脚本
$r = & .\NetSight.exe --check a.com,b.com --json | ConvertFrom-Json
$r.results | Where-Object { $_.score -lt 70 } | ForEach-Object { "警告: $($_.target) 只有 $($_.score) 分" }
if ($LASTEXITCODE -ne 0) { exit 1 }
```

### 快捷键

| 键 | 作用 |
|---|---|
| `F5` | 重跑当前页主按钮 |
| `F1` | 一键体检 |
| `Ctrl+K` | 命令面板：`dns bing.com` / `ssl a.com` / `http https://x` / `ping 1.1.1.1` / `check https://x` |
| `Ctrl+F` | 在当前输出里查找 |
| `Ctrl+S` | 当前页导出 HTML 报告 |
| `Ctrl+T` | 切换深/浅主题 |
| `Ctrl+L` | 清空当前页输出 |

输出区右键菜单还有：复制全部 / 复制选中 / 复制最近一节 / 另存为文本 / 另存为 PNG。

---

## 构建

只需要 Windows 自带的 .NET Framework 4.8 编译器，**不需要** .NET SDK / Node / Python / 联网：

```powershell
pwsh -File .\build.ps1              # 产出 dist\NetSight.exe
pwsh -File .\build.ps1 -Cli         # 附带控制台版（方便跑 --selftest）
pwsh -File .\build.ps1 -Sign        # 构建后用本机自签名证书签名
```

验证：

```powershell
.\dist\NetSight-cli.exe --selftest     # 38 项诊断断言
.\dist\NetSight.exe --uitest           # 自动点遍全部页面按钮（开发者用）
```

### 目录结构

```
src/Core.cs          内核：ICMP(P/Invoke) / TCP / DoH / TLS / HTTP 分段 / 站点体检 / 带宽 / 端口 / 历史
src/Extras.cs        一键体检 / 质量监控 / WebSocket / 缓冲区膨胀 / 多流 / CPU / 出口一致性 / 设置 / 开机自启
src/Extras2.cs       STUN·WebRTC / 多节点 / 资源瀑布 / DNSBL / HTML 报告
src/Protocol.cs      WinHTTP 协议探测
src/Cli.cs           命令行 --check（文本 / JSON）
src/SelfTest.cs      无界面自检（看门狗 + 实时日志）
src/Program.cs       主窗：侧栏、DPI 缩放、托盘、快捷键、主题、9 个基础页面
src/ProgramPages.cs  一键体检 / 质量监控 / 进阶工具
src/ProgramPages2.cs 泄漏与节点 / 趋势图 / 设置页 / 报告导出 / 历史对比
src/UiKit.cs         自绘控件：侧栏项、圆角按钮、分组标题、输入框对话框
src/app.manifest     supportedOS / dpiAware / asInvoker（普通用户权限）
tools/sign.ps1       本机代码签名脚本
tools/make-icon.py   图标生成（产物已提交为 src/icon.ico）
```

### 发布

```powershell
git tag v1.4.0 && git push origin v1.4.0
```

`.github/workflows/release.yml` 会在 GitHub 上重新构建、打包便携版并创建 Release。
日常 push 由 `build.yml` 编译并跑自检。

---

## 安全与隐私

- **零遥测**：没有分析、广告、埋点，不向维护者回传任何数据
- **数据留在本机**：历史与设置写在 `%APPDATA%\NetSight\`（不可写时退到 exe 同级 `history\`）
- **出站只在点击时**：DoH 解析器、目标站点、`speed.cloudflare.com`、IP 归属接口、STUN 服务器
- **不需要管理员权限**：manifest 声明 `asInvoker`
- 异常会写 `%APPDATA%\NetSight\error.log`，方便排查

---

## 常见问题

**Q：双击 exe 弹出「Windows 已保护你的电脑」**
A：exe 没有商业代码签名证书。三种处理：① 双击同目录的 `启动 NetSight.cmd`（不经过 SmartScreen）；② 点「更多信息 → 仍要运行」；③ 自己跑 `build.ps1 -Sign` 用本机证书签名，之后双击不再提示。

**Q：`--check` 显示延迟很高、安全头扣分**
A：那是真实结果。分数低不代表工具坏了——`延迟` 项在 P50 > 150 ms 时就会记问题，`安全响应头` 项按站点实际缺失的头扣分。

**Q：DNS 对比里有几个解析器显示「失败 / 超时」**
A：很常见。Cloudflare / Google / Quad9 在国内线路上经常不可达。域名体检与一键体检会自动切到当前可用的解析器（设置页可切换「国内优先 / 国际优先」），对比页则如实标注超时并不计入一致性判断。

**Q：为什么协议总显示 HTTP/1.1？**
A：本工具的 HTTP 计时是自己发 HTTP/1.1 请求拿精确分段。真实 `h2` 协商需要 WinHTTP 的 h2 开关，在部分系统上会被拒绝（错误 12018），此时界面会如实标注「HTTP/1.1 探测 · 未获知真实协议」，若响应带 `Alt-Svc` 还会标出「服务器声明支持 h3」。

**Q：ICMP 显示「被系统或安全软件拦截」**
A：Windows 防火墙按「程序」放行 ICMP，未签名程序常被拒。工具会自动退回系统 `ping.exe`；两者都失败时建议用 TCP 方式测量（结论一样有效）。

**Q：能放在服务器上跑吗？**
A：这是 Windows 桌面 GUI 程序，不适合无头服务器。需要自动化请用 `--check`（命令行模式），它不弹窗口。

---

## 已知限制

1. 仅 Windows 10/11（依赖系统自带的 .NET Framework 4.8）
2. 未签名版本在别人机器上会有 SmartScreen 提示；自签名证书只在本机受信任
3. HTTP 协议版本无法在所有系统上取到真实值（见上）
4. 证书吊销状态未强制校验（避免每次等 OCSP 超时）
5. 资源瀑布不执行 JavaScript，只看 HTML 里声明的外链
6. 输出区不支持折叠（RichTextBox 原生限制），用 Ctrl+F 与「复制最近一节」缓解

---

## 许可与免责

MIT License，见 [LICENSE](LICENSE)。

本工具仅用于诊断**你自有或已获授权**的网络与站点。请勿用于扫描、探测或攻击他人资产，使用者自行承担合规责任。

设计思路与 [NetSight Pro](https://github.com/BlueDriftHK/CF-workers-netdiag)（Worker 版）一致，本实现为独立的 C# 代码。
