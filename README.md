# NetSight Desktop

**Windows 上单文件、零依赖的网络诊断工具。** 一个 270 KB 的 exe，双击就能测延迟、查 DNS、读证书、拆 HTTP 分段、做站点体检，全部在你本机完成——不装运行时、不嵌浏览器、不上传任何数据。

[![version](https://img.shields.io/badge/version-1.4.0-2f6feb)](#)
[![platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D4)](#)
[![runtime](https://img.shields.io/badge/runtime-.NET%20Framework%204.8%20(built--in)-6e7781)](#)
[![deps](https://img.shields.io/badge/dependencies-0-brightgreen)](#)
[![license](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![build](https://github.com/BlueDriftHK/netsight-desktop/actions/workflows/build.yml/badge.svg)](https://github.com/BlueDriftHK/netsight-desktop/actions/workflows/build.yml)

**中文** ｜ [English (Wiki)](https://github.com/BlueDriftHK/netsight-desktop/wiki/Home.en)

![界面 · 深色](docs/screenshot-dark.png)

<details>
<summary>浅色主题（点击展开）</summary>

![界面 · 浅色](docs/screenshot-light.png)

</details>

---

## 目录

- [1. 这是什么](#1-这是什么)
- [2. 功能总览](#2-功能总览)
- [3. 快速开始](#3-快速开始)
- [4. 命令行与自动化](#4-命令行与自动化)
- [5. 快捷键与操作](#5-快捷键与操作)
- [6. 设置](#6-设置)
- [7. 工作原理](#7-工作原理)
- [8. 构建与发布](#8-构建与发布)
- [9. 安全与隐私](#9-安全与隐私)
- [10. 已知限制](#10-已知限制)
- [11. 常见问题](#11-常见问题)
- [12. 路线图](#12-路线图)
- [13. 贡献](#13-贡献)
- [14. 致谢与许可](#14-致谢与许可)
- [完整文档（Wiki）](#完整文档wiki)

---

## 1. 这是什么

一个跑在 Windows 上的**原生**网络诊断工具。和"把网页塞进 WebView"的做法不同，它用 C# / WinForms 从零实现，网络探测全部在进程内完成——因此能拿到浏览器拿不到的数据。

它有一个同源的 Web 版本 [NetSight Pro](https://github.com/BlueDriftHK/CF-workers-netdiag)（Cloudflare Worker 单文件，诊断逻辑跑在浏览器里）。两者的诊断思路一致，代码是各自独立的实现：

| 能力 | Web 版（Worker） | 桌面版 |
|---|---|---|
| 证书链、SAN、签发者、剩余天数 | 只能看浏览器暴露的有限信息 | 原生 `SslStream` 直读整条链与验证结果 |
| ICMP ping | 浏览器不允许发 ICMP | `iphlpapi!IcmpSendEcho`，**不需要管理员** |
| DNS 解析器对比 | 受 CORS 限制，端点受限 | 任意 DoH 端点并发，8 家同屏 |
| HTTP 分段计时 | Performance API 精度与可见性有限 | 自己发 socket，DNS/TCP/TLS/首字节/传输逐段测 |
| WebRTC 泄漏 | 只能读浏览器收集到的候选 | 手写 STUN Binding 解析 `XOR-MAPPED-ADDRESS` |
| 逐跳路由 / 端口探测 | 做不到 | `tracert` + 22 端口并发探测 |
| 关闭页面后继续监控 | — | 托盘常驻 + 定时巡检 + 分数下降通知 |
| 脚本调用 | 需自建 HTTP 客户端 | `--check --json`，退出码可直接判断 |

**技术栈一览**

| 项 | 值 |
|---|---|
| 语言 | C# 5（受 Windows 自带 `csc.exe` 限制，不用 C# 6+ 语法） |
| UI | WinForms + GDI+ 自绘（无第三方组件、无 XAML、无 WebView） |
| 构建 | `csc.exe`（.NET Framework 4.8 自带）+ `build.ps1`，无 SDK / 无 NuGet / 不联网 |
| 运行时 | .NET Framework 4.8（Win10 1809+ / Win11 内置） |
| 体积 | 单文件约 270 KB |
| 权限 | `asInvoker`（普通用户，不需要管理员） |
| 出站 | 仅在你点按钮时访问外部服务 |

---

## 2. 功能总览

14 个页面，覆盖从链路层到应用层的常用排障动作。

### 2.1 页面清单

| 页面 | 主要能力 |
|---|---|
| **概览** | 主机名/系统/网卡（IPv4·IPv6·DNS·速率·MAC）/默认网关 ICMP/系统 DNS/出口 IP + ASN 归属 |
| **延迟与丢包** | TCP 443 · TCP 80 · ICMP · TLS 握手 四种探测，多轮采样给 p50/p95/抖动/丢包与评级 |
| **DNS 对比** | 8 个 DoH 解析器并发对比、DNSSEC `AD` 位、多数派一致性；域名安全体检；DNSBL 黑名单反查 |
| **TLS 证书** | 协议/握手耗时/主题/签发者/有效期与剩余天数/签名算法/密钥长度/SAN/指纹/链校验/是否覆盖主机 |
| **HTTP 计时** | 原生 socket 逐段计时（DNS → TCP → TLS → 首字节 → 传输）+ 占比条；资源瀑布 |
| **站点体检** | 最多 6 跳重定向逐跳记录 + 12 项安全审计，100 分制 A~F |
| **一键体检** | 六项加权评分 + 失分明细 + 可执行建议；常用目标下拉；批量体检 |
| **质量监控** | 长时采样 p50/p95/p99、抖动、丢包、卡顿时间线与稳定性评级 |
| **带宽测速** | 下载（实时瞬时速率）/ 上传吞吐 |
| **进阶工具** | WebSocket、缓冲区膨胀、多流并发、CPU 基准、出口一致性 |
| **泄漏与节点** | WebRTC 泄漏（STUN srflx vs HTTP 出口）、多节点 `/node-ping` 对比 |
| **端口与路由** | 22 个常见端口并发探测 + `tracert` 逐跳 |
| **本地历史** | JSONL 记录、趋势图、CSV/HTML 导出、对比最近两条 |
| **设置** | 主题、字号、启动与托盘、页面默认值、DNS 优先级、常用目标、定时体检、数据位置 |

### 2.2 几个核心算法

写清楚判分口径，看到分数时才能自己解释。

**一键体检（100 分）** 六项加权，问题项全扣、注意项减半：

| 项 | 权重 | 触发扣分的条件 |
|---|---|---|
| 连通性 | 18 | TCP 5 次全失败 |
| 延迟 | 12 | P50 ≥ 150 ms 记问题；≥ 60 ms 或任意丢包记注意 |
| DNS | 10 | 系统与 DoH 双双解析失败 |
| HTTP | 15 | 请求失败 / 4xx / 5xx；首字节 > 1.5 s 记注意 |
| TLS 证书 | 20 | 非 HTTPS、取不到证书、链不可信、不覆盖主机、剩余 < 15 天；< 45 天记注意 |
| 安全响应头 | 25 | 站点体检 < 65 分记问题；65–84 记注意 |

等级：**A ≥ 90 · B ≥ 78 · C ≥ 62 · D ≥ 45 · F**。

**站点体检（100 分）** 12 项检查，问题 −12、注意 −5，等级同上。
**域名体检（100 分）** 10 项（A 记录/DNSSEC/NS/MX/SPF/DMARC/DKIM/CAA/MTA-STS/SOA），问题 −14、注意 −6。

**延迟评级** 丢包 > 5% → 较差；有丢包 → 「有丢包」；否则按 P95：< 40 ms 优秀 / < 100 良好 / < 200 一般 / 其余较差。

**质量监控评级** P95 < 60 ms 且抖动 < 15 → 优秀；P95 < 150 → 良好；P99 > 300 或丢包 > 5% → 较差。
时间线每个字符代表一次采样：`·` 正常（≤1.5×P50）、`+` 偏慢（1.5–3×）、`!` 卡顿（>3×）、`x` 失败。

**缓冲区膨胀** 空闲测 5 次取中位 → 起并发下载 → 饱和状态再测 → 增量：< 30 ms = A，< 100 = B，< 200 = C，< 400 = D，否则 F。

**WebRTC 泄漏** 自己构造 STUN Binding Request 打 UDP 3478，解析 `XOR-MAPPED-ADDRESS` 得到 UDP 出口（srflx），与 HTTP 出口 IP 比对：一致 → 未发现泄漏；不一致 → 疑似泄漏（代理通常只接管 TCP）；STUN 无响应 → 无法判定（自动重试一次）。

**资源瀑布** 抓 HTML（上限 512 KB）→ 正则提取 `<script src>` / `<link href>` / `<img src>` → 绝对化去重 → 并发实测前 10 个，输出每个资源的 DNS/连接/TLS/首字节/总耗时。不执行 JavaScript。

---

## 3. 快速开始

### 3.1 下载与启动

到 [Releases](https://github.com/BlueDriftHK/netsight-desktop/releases) 下载 `NetSight-x.y.z-portable.zip`（约 250 KB），解压后：

| 方式 | 操作 | 说明 |
|---|---|---|
| **推荐** | 双击 `启动 NetSight.cmd` | 走 `cmd.exe` 的 `CreateProcess`，不经过 SmartScreen |
| 手动放行 | 双击 `NetSight.exe` →「更多信息」→「仍要运行」 | 每个新版本会再问一次 |
| 本机信任 | `signed-mode/1-安装证书并运行.cmd` | 装一次自签名证书，之后双击无提示 |

> 为什么没有直接双击的绿色通道？因为 exe 没有商业代码签名证书，SmartScreen 会拦"未知发行者"。详见 [8.3 签名与 SmartScreen](#83-签名与-smartscreen)。

### 3.2 第一次打开建议做什么

1. **概览 → 刷新**：确认网卡、默认网关 ICMP、系统 DNS、出口 IP 与归属
2. **一键体检**（或按 `F1`）：一次跑完六项，拿到总分与建议
3. 分数偏低时看「建议」点名的那一项，再跳到对应页面深挖

> `Ctrl+K` 打开命令面板，输入 `dns bing.com` / `ssl example.com` / `check https://x.com` 直接跳页执行。

### 3.3 运行环境

| 项 | 要求 |
|---|---|
| 系统 | Windows 10 / 11（64 位） |
| 运行时 | .NET Framework 4.8（系统自带，无需下载） |
| 权限 | 普通用户 |
| 磁盘 | 单文件 270 KB + 本地数据（几 KB 起） |

不支持：无头服务器、Linux/macOS、Windows 7 及以下。

### 3.4 数据与卸载

| 内容 | 位置 |
|---|---|
| 历史记录 | `%APPDATA%\NetSight\history.jsonl` |
| 设置 | `%APPDATA%\NetSight\settings.json` |
| 异常日志 | `%APPDATA%\NetSight\error.log`（仅出错时产生） |

`%APPDATA%` 不可写时自动退到 exe 同级 `history\`。**完全卸载**：删程序目录 + 删 `%APPDATA%\NetSight\`（若开过开机自启，在设置页取消勾选以清除 `HKCU\...\Run` 项）。

---

## 4. 命令行与自动化

GUI 之外还有一套无窗口模式，可接脚本、CI、监控。

### 4.1 参数

| 参数 | 作用 |
|---|---|
| `--check <目标[,目标...]>` | 对目标做一键体检并输出结果 |
| `--json` | 与 `--check` 搭配，输出 JSON |
| `--quiet` | 只输出一行一目标，适合 grep |
| `--tray` | 静默启动到托盘（开机自启用的就是它） |
| `--page <N>` | 启动后直接打开第 N+1 个页面（`--page 13` = 设置页） |
| `--selftest` | 无界面自检 38 项，报告写 exe 同目录 |
| `--uitest` | 自动点遍全部页面按钮（开发者回归），结果写 `uitest-report.txt` |
| `--light` / `--dark` | 强制本次以浅色/深色启动（不改保存的设置） |
| `--geom` | 输出 DPI / 屏幕 / 窗口几何 |
| `--demo <N> [值]` | 打开第 N+1 页并自动跑一次（演示/截图用） |

### 4.2 退出码

| 码 | 含义 |
|---|---|
| `0` | 全部目标通过 |
| `1` | 至少一个目标存在问题，或检查失败 |
| `2` | 参数错误 |

### 4.3 输出

```powershell
NetSight.exe --check example.com
```

```
检查 example.com …
  example.com  →  63 / 100  C   延迟 198 ms   首字节 205 ms   HTTP 200
  协议 HTTP/1.1（HTTP/1.1 探测 · 服务器声明支持 h3（Alt-Svc））
  [  ok  ] 连通性      TCP 成功 5/5，中位 198 ms
  [ FAIL ] 延迟        中位 198 ms 过高
  [  ok  ] DNS         系统 ... · 2 条 A 记录 19 ms
  [  ok  ] HTTP        HTTP/1.1 · HTTP/1.1 200 OK · 首字节 205 ms · 总计 1448 ms
  [  ok  ] TLS 证书    Tls12 · 剩余 73 天 · 链 4 级
  [ FAIL ] 安全响应头  体检 63 分（C），问题 1 · 注意 5
  建议:
    · 延迟过高：建议检查是否走了代理、是否被限速。
```

JSON 结构（`--json`）：

```json
{
  "app": "NetSight Desktop", "version": "1.4.0", "time": "...", "machine": "MY-PC",
  "results": [{
    "target": "a.com", "status": "fair", "ok": true,
    "score": 74, "grade": "C", "error": "",
    "elapsed_ms": 6120.4, "latency_ms": 198.3, "ttfb_ms": 205.1,
    "http_status": 200, "protocol": "HTTP/1.1",
    "protocol_note": "HTTP/1.1 探测 · 未获知服务器真实协议",
    "tls": { "protocol": "Tls12", "days_left": 73, "not_after": "2027-02-23",
             "issuer": "...", "subject": "CN=a.com", "chain_ok": true, "matches_host": true },
    "checks": [ { "name": "延迟", "level": "fail", "weight": 12, "detail": "..." } ],
    "advice": ["延迟过高：建议检查是否走了代理、是否被限速。"]
  }]
}
```

### 4.4 脚本示例

```powershell
# 巡检：分数低于 70 报警，有问题退出码置 1
$r = & .\NetSight.exe --check a.com,b.com --json --quiet | ConvertFrom-Json
$r.results | Where-Object { $_.score -lt 70 } | ForEach-Object { "警告: $($_.target) $($_.score) 分" }
if ($LASTEXITCODE -ne 0) { exit 1 }
```

```powershell
# 证书到期预警
$r = & .\NetSight.exe --check a.com --json --quiet | ConvertFrom-Json
if ($r.results[0].tls.days_left -lt 21) { "证书只剩 $($r.results[0].tls.days_left) 天" }
```

> ⚠️ 不要用管道吞掉退出码：`NetSight.exe --check x | Select-Object -First 3` 之后 `$LASTEXITCODE` 拿到的是管道的。要么先重定向到文件。

---

## 5. 快捷键与操作

| 键 | 作用 |
|---|---|
| `F5` | 重跑当前页主按钮 |
| `F1` | 一键体检 |
| `Ctrl+K` | 命令面板 |
| `Ctrl+F` | 在当前输出里查找（再按一次找下一处，到末尾回绕） |
| `Ctrl+S` | 当前页导出 HTML 报告 |
| `Ctrl+T` | 切换深浅主题 |
| `Ctrl+L` | 清空当前页输出 |
| `Ctrl+C` | 复制选中输出 |

**命令面板** 支持 `dns` / `ssl`(`tls`) / `http` / `ping`(`lat`) / `port` / `check`(`health`) 前缀。

**输出区右键**：复制全部 / 复制选中 / 复制最近一节 / 清空 / 另存为文本 / 另存为 PNG。

**托盘右键**：显示主窗口 / 立即一键体检 / 暂停·恢复定时体检 / 打开设置 / 退出。

**其他行为**：窗口大小、位置、上次页面会记住；同一时刻只跑一个任务（侧栏显示 `运行中 · 任务名 · 已耗时`）；任务卡住超过 180 秒会自动解锁。

---

## 6. 设置

集中在侧栏「系统 → 设置」，按组排列：

| 组 | 项 |
|---|---|
| 外观 | 主题（深色/浅色/跟随系统）、输出字号（9–14） |
| 启动与托盘 | 开机自启、关闭时最小化到托盘、启动时直接最小化 |
| 页面默认值 | 延迟目标、DNS 域名、体检 URL、DNS 优先（国内/国际） |
| 常用目标 | 每行一个，出现在一键体检页的下拉里 |
| 定时体检 | 开关、间隔分钟（分数下降 5 分以上弹托盘通知） |
| 数据 | 打开历史目录、打开设置文件、清空历史、显示环境信息 |
| 应用 | 保存设置、恢复默认 |

完整说明见 Wiki：[设置项说明](https://github.com/BlueDriftHK/netsight-desktop/wiki/设置项说明)。

---

## 7. 工作原理

### 7.1 没有浏览器

界面是 WinForms，全部控件代码构建（无 XAML），侧栏项、圆角按钮、卡片强调线都是 GDI+ 自绘。没有 WebView2、没有 CEF、没有内嵌 HTML——所以启动是毫秒级，内存占用十几 MB。

### 7.2 网络层

| 能力 | 实现 |
|---|---|
| TCP 计时 | `TcpClient.ConnectAsync` + `Stopwatch`，先解析 IPv4 再连（避免 IPv6 无路由时干等超时） |
| ICMP | P/Invoke `iphlpapi!IcmpSendEcho`（普通用户可用），失败退回系统 `ping.exe` |
| TLS | `SslStream` + `AuthenticateAsClientAsync`，`SslProtocols.None`（失败退回 TLS 1.2） |
| DNS | DoH JSON API（`application/dns-json`），8 家并发；单家不可达时自动切换 |
| HTTP 计时 | 手写 `GET` + 自读响应头，逐段 `Stopwatch` |
| 证书 | `X509Certificate2` + `X509Chain`（`RevocationMode.NoCheck`） |
| 协议探测 | P/Invoke `winhttp.dll`（`WINHTTP_OPTION_ENABLE_HTTP_PROTOCOL`） |
| STUN | 手写 RFC 5389 Binding Request + 属性解析 |
| 标题栏 | P/Invoke `dwmapi!DwmSetWindowAttribute`（深色标题栏） |

### 7.3 为什么零依赖

构建直接调 Windows 自带的 `csc.exe`，不经过 MSBuild / NuGet。代价是只能用 C# 5 语法（无 `$"..."`、无 `?.`、无表达式成员），并且所有超时必须手写：.NET Framework 的 `SslStream` 握手、`Stream.ReadAsync`、`HttpWebRequest` 的异步路径**都不保证**遵守 `Timeout` 属性，所以每个可能挂起的地方都包了一层 `Task.WhenAny` 硬超时。

### 7.4 线程与响应性

每个按钮的活儿都丢到线程池跑，UI 线程只负责渲染；全局一个 `_busy` 闸门保证同一时刻只有一个任务，跑完/异常都会释放。长任务在侧栏显示已耗时，卡死 180 秒后自动解锁。

### 7.5 高 DPI

不在 WinForms 的自动缩放上赌运气：启动时读真实 DPI，算一个缩放系数 `K`，构建完控件树后**按 K 递归缩放位置与尺寸**，字体用磅值由系统缩放。自绘控件内部也统一走 `Ui.S()` 换算，不写死像素。

### 7.6 可验证性

- `--selftest`：38 项断言，覆盖延迟/DoH/TLS/HTTP/站点体检/域名体检/WebRTC/瀑布/DNSBL/多节点/导出/历史
- `--uitest`：自动点遍全部页面按钮（跳过会弹对话框或启动外部程序的），验证"点击 → 后台任务 → 渲染"整条链路

两者都在 CI 里跑。

---

## 8. 构建与发布

### 8.1 构建

只需要 Windows 自带的 .NET Framework 4.8 编译器，**不需要** .NET SDK / Node / Python / 联网。

```powershell
pwsh -File .\build.ps1              # dist\NetSight.exe
pwsh -File .\build.ps1 -Cli         # 附带控制台版 dist\NetSight-cli.exe
pwsh -File .\build.ps1 -Sign        # 构建后用本机自签名证书签名
pwsh -File .\build.ps1 -OutDir .\out\portable
```

验证：

```powershell
.\dist\NetSight-cli.exe --selftest
.\dist\NetSight.exe --uitest
```

### 8.2 目录结构

```
src/Core.cs          内核：ICMP(P/Invoke) / TCP / DoH / TLS / HTTP 分段 / 站点体检 / 带宽 / 端口 / 历史
src/Extras.cs        一键体检 / 质量监控 / WebSocket / 缓冲区膨胀 / 多流 / CPU / 出口一致性 / 设置 / 开机自启
src/Extras2.cs       STUN·WebRTC / 多节点 / 资源瀑布 / DNSBL / HTML 报告
src/Protocol.cs      WinHTTP 协议探测
src/Cli.cs           命令行 --check（文本 / JSON）
src/SelfTest.cs      无界面自检（180 秒看门狗 + 实时日志）
src/Program.cs       主窗：侧栏、DPI 缩放、托盘、快捷键、主题、基础页面
src/ProgramPages.cs  一键体检 / 质量监控 / 进阶工具
src/ProgramPages2.cs 泄漏与节点 / 趋势图 / 设置页 / 报告导出 / 历史对比
src/UiKit.cs         自绘控件：侧栏项、圆角按钮、分组标题、输入框对话框
src/app.manifest     supportedOS / dpiAware / asInvoker
src/AssemblyInfo.cs  版本信息
tools/sign.ps1       本机代码签名
tools/make-icon.py   图标生成（产物已提交为 src/icon.ico）
wiki/                Wiki 源文件（中文 + 英文）
```

### 8.3 签名与 SmartScreen

未签名 exe 在别人机器上会触发「未知发行者」。四条分发路线：

| 路线 | 对方体验 | 成本 |
|---|---|---|
| **不签名 + 启动器** | 双击 `启动 NetSight.cmd`，无提示 | 零 |
| **带证书让对方信任** | 跑一次脚本点"是"，之后无提示 | 零，但对方要信任你的证书 |
| **买 OV / EV 证书** | 完全不弹（EV 立即有信誉） | OV ¥1–2 千/年；EV ¥3–5 千/年 |
| **提交微软白名单** | 该哈希放行，换版本要重交 | 零 |

本机自签名：

```powershell
pwsh -File .\tools\sign.ps1 -Path .\dist\NetSight.exe
Get-AuthenticodeSignature .\dist\NetSight.exe     # => Valid
```

> 直接把"本机签名版"发给别人是**最差选择**：对方没有你的证书，会显示「签名无效」，比未签名更吓人。

### 8.4 CI 与发版

| 工作流 | 触发 | 动作 |
|---|---|---|
| `build.yml` | push / PR | 编译 + 跑 38 项自检 + 上传产物 |
| `release.yml` | 推送 `v*` tag | 重新构建 → 打包便携版 → 创建 Release 并附 exe |

```powershell
git tag v1.4.0 && git push origin v1.4.0
```

---

## 9. 安全与隐私

- **零遥测**：没有分析、埋点、广告，不向维护者回传任何数据
- **数据不出本机**：历史与设置只写 `%APPDATA%\NetSight\`
- **出站可预期**：只有你点按钮时才访问下表中的服务

| 页面 | 访问的服务 |
|---|---|
| 概览 / 定时体检 | `api.ipify.org`、`ipv4.icanhazip.com`、`api64.ipify.org`（取出口 IP）；`ipapi.co`、`ipinfo.io`、`ip-api.com`（归属，三级兜底） |
| DNS 对比 / 域名体检 | Cloudflare / Google / AliDNS / 腾讯 / 360 / DNS.SB / Quad9 / AdGuard 的 DoH 端点 |
| HTTP 计时 / 站点体检 / 一键体检 | 你输入的目标站点 |
| 带宽测速 / 多流 / 缓冲区膨胀 | `speed.cloudflare.com`（可自定义） |
| WebSocket | 默认 `wss://ws.ifelse.io`（可自定义） |
| 泄漏与节点 | 默认 `stun.cloudflare.com:3478`；多节点为你填写的地址 |

- **不需要管理员权限**：manifest 声明 `asInvoker`
- **异常落盘**：未处理异常与 UI 线程异常写 `%APPDATA%\NetSight\error.log`
- **不做什么**：不读浏览器数据、不装服务、不开端口监听、不做 DNS 劫持、不改系统代理设置

---

## 10. 已知限制

写在这里的都是真实存在的限制，不是"待修 bug"的托词。

1. **HTTP 协议版本无法在所有系统上取到真实值**
   本工具的 HTTP 计时是自己发 HTTP/1.1 请求。真实 h2 协商需要 WinHTTP 的 `WINHTTP_OPTION_ENABLE_HTTP_PROTOCOL`，在部分系统上会被拒绝（错误 12018）。此时界面标注「HTTP/1.1 探测 · 未获知真实协议」，若响应带 `Alt-Svc` 还会标注「服务器声明支持 h3」。

2. **ICMP 可能被安全软件按程序拦截**
   Windows 防火墙按"程序"放行 ICMP，未签名程序常被拒。程序会退回系统 `ping.exe`，两者都失败时提示改用 TCP 方式。

3. **自签名证书只在本机受信任**
   换机器要重新 `-Sign`；发给别人则显示「签名无效」。

4. **证书吊销状态未强制校验**
   链校验用 `RevocationMode.NoCheck`，避免每次等 OCSP 超时。

5. **资源瀑布不执行 JavaScript**
   只看 HTML 里声明的外链，JS 动态插入的资源看不到。

6. **输出区不支持折叠**
   RichTextBox 原生不支持块级折叠，用 `Ctrl+F` 查找与「复制最近一节」缓解。

7. **DNS 对比可能大量超时**
   Cloudflare / Google / Quad9 在国内线路常被封锁；对比页如实显示超时且不计入一致性判断，体检类流程会自动切换可用解析器。

8. **仅 Windows**
   依赖 .NET Framework 4.8 与 Win32 API（`iphlpapi`、`winhttp`、`dwmapi`）。

---

## 11. 常见问题

**Q：需要装 .NET 吗？**
不需要，Win10/11 自带 .NET Framework 4.8。

**Q：一键体检只有 60 多分，是网络有问题吗？**
不一定。判分用硬阈值：延迟 P50 > 150 ms 就记问题，安全头缺 3 项就掉分；跨境线路与未配 HSTS 的正规站点都会低分。看「建议」点名的那项更实际。

**Q：DNS 对比结果不一致，是被污染了吗？**
不一定。GeoDNS、CDN 就近、运营商缓存都会造成差异。真正的污染特征是"某一两家稳定给出完全不同的答案"。

**Q：为什么不能直接双击 exe？**
可以，只是会弹 SmartScreen。用 `启动 NetSight.cmd` 更省事。

**Q：数据会上传吗？**
不会。没有遥测，只有你点按钮时才访问外部服务。

更多问答见 Wiki：[常见问题](https://github.com/BlueDriftHK/netsight-desktop/wiki/常见问题)。

---

## 12. 路线图

**计划中**

- 英文界面（i18n 重构，不只是翻译 chrome）
- 常驻探针模式：`--watch` 按间隔巡检 + 异常退出码，便于当监控用
- 配置与历史的导入导出（换机迁移）

**明确不做**

- 安装包 / 自动更新：工具还在快速迭代，单文件 + Release 已经够用
- PDF 导出：HTML 报告够用，引库会破坏零依赖
- Linux / macOS 移植：与 Win32 API 的深度绑定不划算

---

## 13. 贡献

```powershell
pwsh -File .\build.ps1 -Cli            # 编译
.\dist\NetSight-cli.exe --selftest     # 38 项回归
.\dist\NetSight.exe --uitest           # UI 全链路回归
```

约定：

1. **保持单文件可构建**：不引入 MSBuild 工程、NuGet 包或构建步骤
2. **C# 5 语法约束**：不能用字符串插值、`?.`、表达式成员
3. **所有网络调用必须带硬超时**：Framework 的异步 API 不保证遵守 `Timeout`
4. **自绘控件用 `Ui.S()` 缩放**：写死像素在 200% DPI 下会错位
5. **新增检查项要同步更新 `SelfTest.cs`**

---

## 14. 致谢与许可

- 运行平台：[.NET Framework](https://dotnet.microsoft.com/)；DoH 使用 Cloudflare / Google / Quad9 / AdGuard / DNS.SB / AliDNS / 腾讯 / 360 的公开端点
- 同源项目：[NetSight Pro](https://github.com/BlueDriftHK/CF-workers-netdiag)（Cloudflare Worker 版）

**License**：[MIT](LICENSE)。

**免责声明**：本工具仅用于诊断你自有或已获授权的网络与站点。请勿用于扫描、探测或攻击他人资产，使用者自行承担合规责任。

---

## 完整文档（Wiki）

README 只覆盖"够用"的信息，细节都在 Wiki：

| 中文 | English |
|---|---|
| [Home](https://github.com/BlueDriftHK/netsight-desktop/wiki) | [Home (EN)](https://github.com/BlueDriftHK/netsight-desktop/wiki/Home.en) |
| [快速开始](https://github.com/BlueDriftHK/netsight-desktop/wiki/快速开始) | [Getting Started](https://github.com/BlueDriftHK/netsight-desktop/wiki/Getting-Started.en) |
| [页面详解](https://github.com/BlueDriftHK/netsight-desktop/wiki/页面详解) | [Pages in Detail](https://github.com/BlueDriftHK/netsight-desktop/wiki/Pages.en) |
| [命令行与自动化](https://github.com/BlueDriftHK/netsight-desktop/wiki/命令行与自动化) | [CLI & Automation](https://github.com/BlueDriftHK/netsight-desktop/wiki/CLI.en) |
| [设置项说明](https://github.com/BlueDriftHK/netsight-desktop/wiki/设置项说明) | [Settings](https://github.com/BlueDriftHK/netsight-desktop/wiki/Settings.en) |
| [快捷键与操作](https://github.com/BlueDriftHK/netsight-desktop/wiki/快捷键与操作) | [Shortcuts](https://github.com/BlueDriftHK/netsight-desktop/wiki/Shortcuts.en) |
| [故障排查](https://github.com/BlueDriftHK/netsight-desktop/wiki/故障排查) | [Troubleshooting](https://github.com/BlueDriftHK/netsight-desktop/wiki/Troubleshooting.en) |
| [常见问题](https://github.com/BlueDriftHK/netsight-desktop/wiki/常见问题) | [FAQ](https://github.com/BlueDriftHK/netsight-desktop/wiki/FAQ.en) |
| [构建与签名](https://github.com/BlueDriftHK/netsight-desktop/wiki/构建与签名) | [Build & Signing](https://github.com/BlueDriftHK/netsight-desktop/wiki/Build-and-Signing.en) |
| [更新日志](https://github.com/BlueDriftHK/netsight-desktop/wiki/更新日志) | [Changelog](https://github.com/BlueDriftHK/netsight-desktop/wiki/Changelog.en) |
