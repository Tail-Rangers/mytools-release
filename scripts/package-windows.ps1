# 用 Inno Setup 把编译好的可执行文件打成 Windows 安装包。
#
# 安装到当前用户目录（`%LOCALAPPDATA%\Programs\MyTools`），不需要管理员权限。
param(
    [Parameter(Mandatory = $true)][string]$Exe,
    [Parameter(Mandatory = $true)][string]$Version,
    [Parameter(Mandatory = $true)][string]$NumericVersion,
    # `x86` 或 `x64`，既用于文件名，也决定安装程序允许的架构。
    [Parameter(Mandatory = $true)][string]$Arch,
    [Parameter(Mandatory = $true)][string]$Icon,
    [string]$OutDir = 'dist'
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot

function Find-InnoSetup {
    $candidates = @(
        'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
        'C:\Program Files\Inno Setup 6\ISCC.exe'
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) { return $candidate }
    }

    # 运行镜像里没有预装时补一个，免得只有这一台机器上失败。
    Write-Host '没有找到 Inno Setup，尝试用 choco 安装…'
    choco install innosetup -y --no-progress | Out-Host
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) { return $candidate }
    }
    throw '找不到 Inno Setup（ISCC.exe）。'
}

$exePath = (Resolve-Path $Exe).Path
$iconPath = (Resolve-Path $Icon).Path

# 核对 PE 头里的架构：32 位（x86）与 64 位（x64）安装包放错可执行文件是很隐蔽的错误。
$peBytes = [System.IO.File]::ReadAllBytes($exePath)
$peOffset = [BitConverter]::ToInt32($peBytes, 0x3C)
$machine = [BitConverter]::ToUInt16($peBytes, $peOffset + 4)
$expectedMachine = if ($Arch -eq 'x64') { 0x8664 } else { 0x014C }
if ($machine -ne $expectedMachine) {
    throw "可执行文件的架构 0x$('{0:X4}' -f $machine) 与预期的 $Arch 不一致。"
}
Write-Host "可执行文件架构：0x$('{0:X4}' -f $machine)"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$outPath = (Resolve-Path $OutDir).Path

$iscc = Find-InnoSetup

$defines = @(
    "/DMyAppVersion=$Version",
    "/DMyAppNumericVersion=$NumericVersion",
    "/DMyArch=$Arch",
    "/DSourceExe=$exePath",
    "/DIconFile=$iconPath",
    "/DOutputDir=$outPath"
)
if ($Arch -eq 'x64') {
    # 让 .iss 里据此只允许 64 位系统安装，32 位安装包则不限。
    $defines += '/DIs64Bit'
}

Write-Host "开始编译安装包：$($defines -join ' ')"
& $iscc @defines "$root\packaging\mytools.iss"
if ($LASTEXITCODE -ne 0) {
    throw "ISCC 退出码 $LASTEXITCODE"
}

Get-ChildItem -Path $OutDir -Filter '*.exe' | ForEach-Object {
    Write-Host "已生成：$($_.FullName)（$([math]::Round($_.Length / 1MB, 1)) MB）"
}
