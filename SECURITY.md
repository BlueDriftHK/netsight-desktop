# Security Policy

NetSight Desktop 是一个**在本机运行的网络诊断工具**：它主动发起连接、读取证书、执行系统 `ping`/`tracert` 并保存本地历史。因此它的安全问题与普通桌面应用不完全相同——**能连到任意主机的工具，本身就是一个攻击面**。

本文档说明：支持哪些版本、怎么报告漏洞、我们会修什么、什么属于"设计如此"、以及你该如何验证下载到的二进制。

---

## 支持版本

| 版本 | 状态 |
|---|---|
| **1.4.x** | ✅ 接收安全修复 |
| 1.3.x 及更早 | ❌ 不再维护，请升级后复测 |

程序不联网检查更新，升级需手动替换 exe（设置与历史在 `%APPDATA%` 不受影响）。

---

## 报告漏洞

**首选：GitHub 私密漏洞报告**

仓库 → **Security** → **Report a vulnerability**（GitHub Private Vulnerability Reporting）。
内容不会公开，只有维护者可见。

**如果该入口不可用**：开一个**不含任何技术细节**的 issue，只写"需要私下报告安全问题，请提供联系渠道"，维护者会回复私密通道。

**请包含**

- 受影响版本（设置页「显示环境信息」可复制）
- 复现步骤或最小 PoC（脚本、构造的服务器响应、域名等）
- 影响评估：能读文件？能执行代码？能伪造结果？
- 是否已在最新版复现

**请不要**：在公开 issue、讨论区或社交平台披露未修复的漏洞细节；不要拿真实的第三方站点做验证。

**我们的响应**

- 7 天内确认收到（尽力而为，项目为个人维护）
- 严重问题优先出补丁版本；修复后会在 Release Notes 里以"安全修复"条目说明，并在你同意的前提下致谢
- 默认 **90 天**披露窗口；若修复复杂会提前沟通

---

## 我们视为安全问题的范围

| 类别 | 具体例子 |
|---|---|
| **命令/参数注入** | 构造的主机名、URL、重定向目标被拼进 `ping.exe` / `tracert.exe` 的命令行，导致执行额外命令或附加危险开关 |
| **任意代码执行 / 提权** | 解析畸形 TLS 证书、HTTP 响应头、DoH JSON、STUN 属性、HTML 时触发内存破坏或加载任意代码 |
| **路径穿越 / 任意写** | 通过目标站点返回的内容影响导出文件名或写入路径，覆盖预期之外的文件 |
| **拒绝服务（本地）** | 单次响应即可让进程崩溃、卡死或耗尽内存（如正则灾难性回溯、无上限读取） |
| **敏感信息泄露** | 除设计说明外，把本机信息写到非预期位置、发往非预期主机，或在报告中夹带用户未意识到会外泄的内容 |
| **签名与分发** | 发布产物被替换、签名脚本可被滥用为你机器上的任意程序签名、CI 工作流可被外部注入 |
| **依赖与构建链** | 构建脚本执行不受控的外部代码、产物可被中间人替换 |

如果问题需要**攻击者已经能在你的机器上以你的权限运行代码**才能触发，一般不算漏洞（此时对方已无需提权）。

---

## 设计边界（不是漏洞）

以下行为是刻意的设计取舍，已在 README「已知限制」中说明，正常情况不作为漏洞处理；但如果你发现它们能被**升级**成上表中的问题，仍然请报告。

| 设计 | 原因 |
|---|---|
| **自签名证书在别人机器上显示"签名无效"** | 没有商业代码签名证书；自签名只在本机受信任。这属于分发问题，用启动器或以"未签名"方式分发 |
| **未签名 exe 触发 SmartScreen** | 同上；打包内提供 `启动 NetSight.cmd` 绕过 |
| **证书吊销状态未校验**（`RevocationMode.NoCheck`） | 避免每次诊断都等 OCSP/CRL 超时；需要严格吊销检查请用专用工具 |
| **HTTP 探测使用 HTTP/1.1** | .NET Framework 的 HttpClient 只支持 1.1；真实协议在部分 Windows 上取不到，界面会明确标注"未获知真实协议" |
| **本地数据明文存储** | `settings.json` / `history.jsonl` 是明文，内含你测过的主机名、IP、耗时。这是本地工具，不做加密；共享前请自行检查 |
| **不防本机其他进程** | 以普通用户权限运行，不做沙箱、不防同用户下的恶意进程读取 `%APPDATA%` |
| **工具可用于扫描主机** | 见下方「可接受使用」；是否获得授权由使用者负责 |

---

## 威胁模型：它到底碰了什么

了解这些有助于判断某个行为是否越界。

### 进程

| 启动什么 | 何时 | 参数来源 |
|---|---|---|
| `%SystemRoot%\System32\ping.exe` | ICMP 探测失败后的兜底 | `-n 1 -w <数字> <主机>`；主机经 `Host.ForProcess()` 净化 |
| `%SystemRoot%\System32\tracert.exe` | 提路由追踪 | `-d -h <数字> -w <数字> <主机>`；同样净化 |
| `explorer.exe` | 设置页「打开历史目录」 | 仅 `%APPDATA%\NetSight` 路径 |
| `notepad.exe` | 设置页「打开设置文件」 | 仅 `settings.json` 路径 |

全部使用 `UseShellExecute = false`（不经 shell 解释），且 `ping.exe` / `tracert.exe` 都用 `%SystemRoot%\System32` 的**绝对路径**启动，不做 PATH 搜索。路径来自程序自身常量。**主机名净化规则**：先做 IDN 转换成 ASCII（中文域名 → `xn--`），再只保留 `[A-Za-z0-9.\-:]`，其余字符一律丢弃。

### 文件与注册表

| 位置 | 用途 |
|---|---|
| `%APPDATA%\NetSight\history.jsonl` | 历史记录（追加写入） |
| `%APPDATA%\NetSight\settings.json` | 设置 |
| `%APPDATA%\NetSight\error.log` | 异常堆栈（仅出错时） |
| **用户选择的路径** | `Ctrl+S` 导出的 HTML 报告（另存为对话框，默认名 `netsight-report-<时间戳>.html`，不自动写到桌面） |
| **用户选择的路径** | 输出区「另存为文本 / PNG」 |
| `%USERPROFILE%\Desktop\NetSight Desktop.lnk` | 仅点击「创建桌面快捷方式」时生成；通过 COM `WScript.Shell` 写入，目标固定为当前 exe |
| `HKCU\...\CurrentVersion\Run\NetSightDesktop` | 仅在勾选「开机自启」并保存时写入，取消勾选即删除 |

不写 `HKLM`、不装服务、不装驱动、不装浏览器扩展、不修改系统代理。唯一的 COM 调用是 `WScript.Shell`，仅用于创建桌面快捷方式（.lnk）。

### 网络

- **没有监听端口**，不接受入站连接
- 出站仅在点击按钮时发生；目标见 README「安全与隐私」的清单
- 会主动向目标站点发起 TCP 连接与 HTTP 请求（这正是它的功能）

### 边界之外的

- 不做自动更新（不存在更新服务器这条攻击链）
- 不上报遥测
- 不读取浏览器数据、不抓包、不注入其他进程

---

## 验证你下载的二进制

发布产物是未签名（或本机自签名）exe，因此**请务必核对完整性**：

```powershell
# 1. 哈希与 Release 页面/Release Notes 中公布的 SHA-256 比对
Get-FileHash .\NetSight.exe -Algorithm SHA256

# 2. 看签名情况（自签名会显示 Valid + 自签名主体；未签名显示 NotSigned）
Get-AuthenticodeSignature .\NetSight.exe | Format-List Status, SignerCertificate

# 3. 自检（38 项，验证程序能正常工作；不验证安全性，但能发现文件损坏/被替换为不相关程序）
.\NetSight.exe --selftest
```

**最稳妥的方式是自己构建**：仓库只依赖 Windows 自带的 `csc.exe`，`pwsh -File .\build.ps1` 即可产出 exe，可与你下载的版本对比行为。构建不完全可重现（编译时间戳、PE 头差异会导致哈希不同），所以对比应以**行为与源码**为准，而不是逐字节。

---

## 可接受使用

本工具用于诊断**你自有或已获授权**的网络与站点：

- 端口探测、`tracert`、DoH 查询、TLS 握手都会在目标侧留下日志
- 未经授权的扫描或探测在很多司法辖区属于违法行为
- 请勿把本工具指向他人的基础设施，也不要用它绕过任何访问控制

安全问题与滥用问题是两件事：报告漏洞请走私密渠道；发现有人滥用本工具，请直接向对应平台举报。

---

## 维护者清单（仓库设置）

文档里写的报告入口依赖仓库侧配置，**新仓库初始化时请逐项确认**：

| 项 | 位置 | 说明 |
|---|---|---|
| ✅ **启用私密漏洞报告** | Settings → Code security → **Private vulnerability reporting** | 默认关闭。不开启时「Report a vulnerability」按钮不出现，报告人只能开公开 issue |
| ✅ 安全政策可见 | 仓库首页侧栏 **Security** 标签 | 有 `SECURITY.md` 即自动显示；确认渲染正常 |
| ✅ 发布页附哈希 | 每次 Release 的说明里贴 `SHA256` | 供用户用 `Get-FileHash` 比对（本文件「验证你下载的二进制」一节依赖它） |
| ✅ 不提交私钥 | 仓库根 | 只允许提交 `.cer` 公钥；`.pfx` / 导出私钥永不入库（`.gitignore` 已含 `*.pfx` 的同类规则请自行确认） |
| ✅ 证书泄露处置 | — | 自签名证书与私钥仅用于本机；若私钥外泄，重建证书并重新签名，公告旧证书作废 |
| ✅ 支持版本表保持最新 | 本文件顶部 | 发布新版时同步更新，避免用户拿旧版本报告 |
| ✅ 响应时限 | — | 7 天内确认；做不到时至少在 issue 里说明"已收到，处理中" |

### 严重度与处置节奏（供参考）

| 级别 | 例子 | 目标 |
|---|---|---|
| **高** | 任意代码执行、参数注入可执行命令、发布产物被替换 | 尽快（数天内）出补丁版本 |
| **中** | 特定响应导致崩溃/卡死、信息写到非预期位置 | 下一个小版本内修复 |
| **低** | 加固建议、理论上可被利用但需极端前提 | 排期或文档说明 |

修复后会在 Release Notes 里以「安全修复」条目说明；在你同意的前提下致谢。

---

## English summary

- **Supported**: 1.4.x only.
- **Reporting**: use GitHub **Private Vulnerability Reporting** (Security tab). If unavailable, open a minimal issue asking for a private channel — do **not** post details publicly.
- **In scope**: command/argument injection into `ping.exe`/`tracert.exe`, RCE or memory corruption while parsing untrusted network data (TLS certs, HTTP headers, DoH JSON, STUN attributes, HTML), arbitrary file write / path traversal, local DoS from a single response, information disclosure, release/signing/CI tampering.
- **By design, not vulnerabilities**: self-signed certificate showing as invalid on other machines, SmartScreen warnings for unsigned builds, `RevocationMode.NoCheck`, HTTP/1.1-only probing, plaintext local storage in `%APPDATA%`, the tool being usable for scanning.
- **Footprint**: spawns `ping.exe`/`tracert.exe` with sanitised host arguments (`UseShellExecute=false`), opens `explorer.exe`/`notepad.exe` on fixed app paths, writes only under `%APPDATA%\NetSight`, an optional `HKCU\...\Run` entry, and a report on the Desktop. No listening ports, no service, no driver, no auto-update, no telemetry.
- **Verify downloads**: compare `Get-FileHash` with the release notes, inspect `Get-AuthenticodeSignature`, or build from source (`pwsh -File .\build.ps1`) — the toolchain is just the bundled `csc.exe`.
- **Disclosure**: 90-day window by default; credit given with your consent.
