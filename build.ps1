# 一键构建 NetSight Desktop 单文件 exe
#
# 只依赖 Windows 自带的 .NET Framework 4.8 编译器（csc.exe），不需要安装
# .NET SDK / Python / Node，也不需要联网。
#
#   pwsh -File .\build.ps1
#
param(
    [string]$OutDir = (Join-Path $PSScriptRoot 'dist'),
    [switch]$Cli,         # 额外产出一个控制台版（用于 --selftest 看输出）
    [switch]$Sign        # 构建后用本机自签名证书签名（避免 SmartScreen 拦未签名 exe）
)

$ErrorActionPreference = 'Stop'

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) {
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path $csc)) {
    throw '找不到 csc.exe（需要 Windows 自带的 .NET Framework 4.x）'
}

$src     = Join-Path $PSScriptRoot 'src'
$sources = @(
    (Join-Path $src 'AssemblyInfo.cs'),
    (Join-Path $src 'Core.cs'),
    (Join-Path $src 'Extras.cs'),
    (Join-Path $src 'Extras2.cs'),
    (Join-Path $src 'SelfTest.cs'),
    (Join-Path $src 'Program.cs'),
    (Join-Path $src 'ProgramPages.cs'),
    (Join-Path $src 'ProgramPages2.cs'),
    (Join-Path $src 'UiKit.cs'),
    (Join-Path $src 'Protocol.cs'),
    (Join-Path $src 'Cli.cs')
)
foreach ($f in $sources) {
    if (-not (Test-Path $f)) { throw "缺少源文件: $f" }
}

$refs = @(
    '/r:System.dll',
    '/r:System.Core.dll',
    '/r:System.Web.Extensions.dll',
    '/r:System.Net.Http.dll',
    '/r:System.Windows.Forms.dll',
    '/r:System.Drawing.dll'
)

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$common = @(
    '/nologo', '/platform:anycpu', '/optimize+',
    "/win32manifest:$(Join-Path $src 'app.manifest')",
    "/win32icon:$(Join-Path $src 'icon.ico')"
)

Write-Host '==> 编译 NetSight.exe (WinForms)' -ForegroundColor Cyan
$out = Join-Path $OutDir 'NetSight.exe'
& $csc @common '/target:winexe' "/out:$out" @refs @sources
if ($LASTEXITCODE -ne 0) { throw "编译失败 (exit $LASTEXITCODE)" }

Get-Process NetSight -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
$size = [math]::Round((Get-Item $out).Length / 1KB, 1)
Write-Host "    产物: $out ($size KB)" -ForegroundColor Green

if ($Cli) {
    Write-Host '==> 编译 NetSight-cli.exe (控制台诊断版)' -ForegroundColor Cyan
    $cliOut = Join-Path $OutDir 'NetSight-cli.exe'
    & $csc @common '/target:exe' "/out:$cliOut" @refs @sources
    if ($LASTEXITCODE -ne 0) { throw "编译失败 (exit $LASTEXITCODE)" }
    Write-Host "    产物: $cliOut" -ForegroundColor Green
}

if ($Sign) {
    Write-Host '==> 代码签名（本机自签名证书）' -ForegroundColor Cyan
    $targets = @($out)
    if ($Cli) { $targets += $cliOut }
    & (Join-Path $PSScriptRoot 'tools\sign.ps1') -Path $targets
    if ($LASTEXITCODE -ne 0) { Write-Warning '签名未完全成功，exe 仍可用（SmartScreen 可能提示一次）' }
}

Write-Host ''
Write-Host '完成。运行方式：' -ForegroundColor Cyan
Write-Host "  双击启动               $out"
Write-Host "  无界面自检             $out --selftest   (报告写到 exe 同目录 selftest-report.txt)"
