# Contributing to NetSight Desktop

感谢你愿意改进这个工具。这份文档说明**怎么构建、怎么验证、写代码要遵守什么约束**，以及我们不接受哪些改动——先看完能省掉一轮返工。

参与即表示你同意遵守 [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)；安全问题请按 [SECURITY.md](SECURITY.md) 私下报告，不要开公开 issue 贴细节。

---

## 一、硬性约束（不接受改变的前提）

这个项目的全部价值建立在"**零依赖、单文件、可自行编译**"上。以下属于项目定义，不是讨论项：

| 不接受 | 原因 |
|---|---|
| 引入 NuGet 包 / 第三方 DLL | 会破坏单文件与离线构建 |
| 引入 .NET SDK / MSBuild 工程 / 任何新构建步骤 | 构建只需 Windows 自带的 `csc.exe` |
| 升级到新 C# 语法（插值、`?.`、表达式成员…） | 受 `csc.exe` 的 C# 5 限制 |
| 改用 WPF / WinUI / WebView | 分别需要 SDK、或拖入浏览器内核 |
| 安装包 / 自动更新机制 | 工具迭代快，单文件 + Release 足够 |
| 遥测、崩溃上报、联网检查更新 | 零遥测是产品承诺 |

如果你的改动需要上述任何一项，请先开 issue 讨论——大概率会被建议换一种实现方式。

---

## 二、环境与构建

**需要**：Windows 10/11（64 位）+ 系统自带的 .NET Framework 4.8。
**不需要**：.NET SDK、Node、Python、Visual Studio、网络。

```powershell
git clone https://github.com/BlueDriftHK/netsight-desktop.git
cd netsight-desktop

pwsh -File .\build.ps1              # dist\NetSight.exe
pwsh -File .\build.ps1 -Cli         # 附带控制台版（跑 --selftest 更方便）
pwsh -File .\build.ps1 -Sign        # 本机自签名（可选）
```

产物在 `dist\`，已被 `.gitignore` 排除，**不要提交**。

## 三、提交前必须做的验证

```powershell
.\dist\NetSight-cli.exe --selftest      # 38 项断言：必须 FAIL 0（网络受限时个别项记为 INFO）
.\dist\NetSight.exe --uitest            # 点遍全部页面按钮，确认没有崩溃/卡死
```

改动涉及界面时，再补两项肉眼检查：

```powershell
.\dist\NetSight.exe --page 12           # 打开改动过的页面
.\dist\NetSight.exe --geom              # 200% 缩放下确认窗口没有超出屏幕
.\dist\NetSight.exe --light --demo 2 example.com   # 浅色主题下截图确认配色
```

> `--uitest` 会自动跳过会弹对话框或启动外部程序的按钮（导出、打开目录、清空历史等）。如果你的新按钮也会弹窗，请在 `Program.cs` 的跳过列表里加一条。

---

## 四、代码地图

| 文件 | 放什么 |
|---|---|
| `src/Core.cs` | 网络原语：ICMP / TCP / DoH / TLS / HTTP 分段 / 站点体检 / 带宽 / 端口 / 历史 / 工具函数 |
| `src/Extras.cs` | 组合型功能：一键体检 / 质量监控 / WebSocket / 膨胀 / 多流 / CPU / 出口一致性 / 设置 / 开机自启 |
| `src/Extras2.cs` | STUN·WebRTC / 多节点 / 资源瀑布 / DNSBL / HTML 报告 |
| `src/Protocol.cs` | WinHTTP 协议探测（P/Invoke） |
| `src/Cli.cs` | 命令行 `--check` 的文本与 JSON 输出 |
| `src/SelfTest.cs` | 无界面自检 |
| `src/Program.cs` | 主窗：侧栏、DPI 缩放、托盘、快捷键、主题、基础页面 |
| `src/ProgramPages.cs` | 一键体检 / 质量监控 / 进阶工具页面 |
| `src/ProgramPages2.cs` | 泄漏与节点 / 趋势图 / 设置页 / 报告导出 / 历史对比 |
| `src/UiKit.cs` | 自绘控件与输入框对话框 |

新功能优先放到对应层次的现有文件里；只有当某个文件明显过大时才考虑新增文件（新增文件记得同步 `build.ps1` 的编译列表）。

---

## 五、编码约定

### 1. C# 5 语法

```csharp
// ✗ 不允许
string s = $"耗时 {ms} ms";        // 字符串插值
var x = obj?.Value;                 // null 条件运算符
public int W => 100;                // 表达式成员
if (dict.TryGetValue(k, out var v)) // out var

// ✓ 正确写法
string s = "耗时 " + Util.Ms(ms) + " ms";
var x = obj == null ? null : obj.Value;
public int W { get { return 100; } }
object v;
if (dict.TryGetValue(k, out v)) { ... }
```

### 2. 网络调用必须带硬超时

.NET Framework 的 `SslStream` 握手、`Stream.ReadAsync`、`HttpWebRequest` 的异步路径**都不保证**遵守 `Timeout` 属性。任何可能挂起的地方都要包一层：

```csharp
var task = DoSomethingAsync(url);
var result = await Timeouts.Guard(task, 8000, delegate { return (MyResult)null; });
if (result == null) { p.Warn("  超时"); return; }
```

自检有 180 秒看门狗：一个没有超时的调用会让整个 `--selftest` 挂死。

### 3. 不要在 `catch` 里 `await`

C# 5 不允许（`CS1985`）。重试逻辑用标志位放到 catch 外面：

```csharp
bool needRetry = false;
try { ... } catch (Exception) { needRetry = true; }
if (needRetry) { await RetryAsync(); }
```

### 4. 界面尺寸一律走 `Ui.S()`

```csharp
label.Location = new Point(Ui.S(14), Ui.S(38));   // ✓
label.Location = new Point(14, 38);               // ✗ 200% 缩放下会错位
```

### 5. 颜色只用调色板

```csharp
p.Log("正常");      // Ui.Text
p.Ok("  通过");     // Ui.Good
p.Warn("  注意");   // Ui.Warn
lbl.ForeColor = Ui.Dim;   // ✓
lbl.ForeColor = Color.Gray; // ✗ 切主题时不会被重映射，浅色下看不清
```

主题切换靠"按颜色映射整棵控件树"实现，所以新控件**必须**使用 `Ui.*` 里的颜色，否则切换主题会留下错色。

### 6. 输出格式

- 一次操作 = 一个"块"：`p.Hr()` 开头，`p.Title("结果")` 给标题
- 长文本用 `Util.WrapByWidth(text, 68)` 折行，不要让它把输出区撑出横向滚动条
- 键值对用 `p.Kv("键", "值")`（内部按 66 宽度折行）
- 结果写完调 `History.Add(...)`：`(工具, 目标, 摘要)` 或 `(工具, 目标, 摘要, 数值)`；**只有带数值的记录才进趋势图**

### 7. 线程与交互

- 耗时操作一律放进 `RunWork(p, "任务名", delegate { ... })`，它负责忙碌闸门、状态栏计时与异常兜底
- 不要在 UI 线程上 `.Result` / `.Wait()`（会卡死窗口）
- 同一时刻只允许一个任务在跑，这是刻意设计

### 8. 主机名与外部进程

传给 `ping.exe` / `tracert.exe` 的主机名必须经过 `Host.ForProcess()`（IDN 转换 + 字符白名单）。用户输入先经 `Host.Normalize()` 去掉协议/路径/端口。新增外部进程调用时，同样用 `%SystemRoot%\System32\` 的**绝对路径** + `UseShellExecute = false`。

### 9. 自检要一起加

任何新增的检查项/解析逻辑，请在 `src/SelfTest.cs` 里补一条断言（照抄相邻项的写法）。CI 只跑自检，没有断言就等于没有回归覆盖。

---

## 六、新增一个检查页的完整流程

```csharp
// 1) ProgramPages.cs 里加构建方法
void BuildMyCheck(Page p)
{
    var host = p.Txt("主机", Settings.LatencyHost, 320);

    p.Btn("开始检查", delegate
    {
        string h = Host.Normalize(host.Text);
        if (h.Length == 0) { p.Warn("  请先填写主机"); return; }

        RunWork(p, "我的检查", delegate
        {
            p.Hr();
            p.Title("结果");

            var r = MyCheck.Run(h);              // 内部自带超时
            if (r == null) { p.Warn("  超时或无响应"); return; }

            p.Kv("耗时", Util.Ms(r.Ms));
            if (r.Ok) p.Ok("  通过"); else p.Warn("  失败：" + r.Error);
            History.Add("我的检查", h, r.Ok ? "通过" : "失败", r.Ms);
        });
    }, 132);

    p.Dim("  提示：……");
}

// 2) 在 BuildAll / 页面注册处挂上：侧栏项 + AddPage(...)

// 3) SelfTest.cs 加断言

// 4) 跑 --selftest 与 --uitest
```

命名与文案请用中文，与现有页面保持一致（"检查中…"、"失败："、"提示："这类前缀风格统一）。

---

## 七、提交与 PR

### 分支与提交信息

```
feat: 端口探测支持自定义端口列表
fix: 修复 200% 缩放下设置页换行失效
docs: 补充 CLI JSON 字段说明
refactor: 抽取 Host.ForProcess 净化函数
test: 为 DNSBL 增加自检断言
chore: 升级自签名证书有效期
```

一个 PR 只做一件事；格式化/重命名这类纯噪音改动请单独提交。

### PR 描述请包含

- 改了什么、为什么（贴 issue 号）
- 验证方式：贴 `--selftest` 结果行；界面改动请附深浅两张截图
- 是否引入新依赖（正常情况应回答"没有"）
- 已知限制或未覆盖的情况

### 我们会看什么

1. 是否触碰第一节的硬性约束
2. 是否有硬超时、是否可能卡住 UI
3. 200% DPI 与浅色主题下是否正常
4. 自检是否补了断言
5. 是否符合既有代码风格（不追求完美，但别引入第二种风格）

---

## 八、响应时间

这是个人维护的项目，不承诺 SLA。一般情况：

- issue：几天内回复
- PR：一周内 review；涉及网络协议改动的会久一些
- 安全报告：按 [SECURITY.md](SECURITY.md) 的承诺（7 天内确认）

如果 PR 长时间没有回应，欢迎在 PR 里 @ 维护者催一次——不会被认为失礼。

---

## 九、文档贡献

文档同样是代码的一部分：

- `README.md`：快速概览，改动请保持"够用即可"
- `wiki/Home.md` / `wiki/Home.en.md`：**单页完整文档**（中英各一份），合并自多页版本；`wiki/multipage/` 只是归档
- 改文档后请检查内部锚点（`#s1`…`#s9`）与目录是否一致

---

## 十、English summary

- **Hard constraints**: no NuGet/DLL dependencies, no .NET SDK or MSBuild, no C# 6+ syntax (`csc.exe` is C# 5), no WPF/WinUI/WebView, no installer, no auto-update, no telemetry.
- **Build**: `pwsh -File .\build.ps1` (add `-Cli` for the console build). Only the bundled .NET Framework 4.8 compiler is used.
- **Verify before pushing**: `NetSight-cli.exe --selftest` must report PASS with 0 failures; `NetSight.exe --uitest` must not crash or hang. For UI changes also check `--geom` at 200% scaling and take a light-theme screenshot.
- **Conventions**: C# 5 syntax only; every network call needs a hard timeout via `Timeouts.Guard`; never `await` inside `catch`; scale with `Ui.S()` instead of pixel literals; use `Ui.*` palette colours so runtime theme remapping works; wrap long output with `Util.WrapByWidth(..., 68)`; run work through `RunWork`; sanitise hostnames with `Host.ForProcess` before spawning `ping.exe`/`tracert.exe`; add a `SelfTest.cs` assertion for every new check.
- **Commits**: `feat:` / `fix:` / `docs:` / `refactor:` / `test:` / `chore:`, one concern per PR.
- **Code of conduct**: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). **Security issues**: [SECURITY.md](SECURITY.md), privately.
