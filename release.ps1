<#
.SYNOPSIS
  一键发版：提版本号 -> commit -> push -> tag -> GitHub Release

.EXAMPLE
  .\release.ps1 -Version 1.1.4
  .\release.ps1 -Version 1.1.4 -Notes "修复 xxx 问题"
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Version,

    [string]$Notes = ""
)

$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)

$Repo   = "Live2000/ha-mostly-default-config"
$Manifest = "custom_components/mostly_default_config/manifest.json"
$GitName  = "Live2000"
$GitEmail = "103973973+Live2000@users.noreply.github.com"

if (-not (Test-Path $Manifest)) { throw "找不到 $Manifest" }
if (git tag -l "v$Version") { throw "tag v$Version 已存在" }

# 1) 版本号
$raw = Get-Content $Manifest -Raw
$raw = $raw -replace '"version":\s*"[^"]+"', "`"version`": `"$Version`""
Set-Content $Manifest -Value $raw -Encoding utf8 -NoNewline
Write-Host "[1/6] manifest 版本 -> $Version"

# 2) 提交
git add -A
git -c "user.name=$GitName" -c "user.email=$GitEmail" commit -m "release: v$Version"
if ($LASTEXITCODE -ne 0) { throw "没有可提交的改动" }
Write-Host "[2/6] 已提交"

# 3) 推送（网络抖动重试）
$ok = $false
for ($i = 1; $i -le 5; $i++) {
    git push
    if ($LASTEXITCODE -eq 0) { $ok = $true; break }
    Write-Host "  推送失败，5 秒后重试 ($i/5)"
    Start-Sleep -Seconds 5
}
if (-not $ok) { throw "推送 main 失败" }
Write-Host "[3/6] main 已推送"

# 4) 打 tag
git -c "user.name=$GitName" -c "user.email=$GitEmail" tag -a "v$Version" -m "v$Version"
Write-Host "[4/6] tag v$Version 已创建"

# 5) 推送 tag
$ok = $false
for ($i = 1; $i -le 5; $i++) {
    git push origin "v$Version"
    if ($LASTEXITCODE -eq 0) { $ok = $true; break }
    Write-Host "  推送 tag 失败，5 秒后重试 ($i/5)"
    Start-Sleep -Seconds 5
}
if (-not $ok) { throw "推送 tag 失败" }
Write-Host "[5/6] tag 已推送"

# 6) 创建 Release
$cred  = "protocol=https`nhost=github.com`n`n" | git credential fill 2>$null
$token = ($cred | Where-Object { $_ -like "password=*" }) -replace "^password=", ""
if (-not $token) { throw "取不到 GitHub 凭据，请先手动 git push 一次完成登录" }

$payload = @{
    tag_name    = "v$Version"
    name        = "v$Version"
    make_latest = "true"
    draft       = $false
    prerelease  = $false
    body        = if ($Notes) { $Notes } else { "版本 $Version" }
} | ConvertTo-Json -Depth 5

Invoke-RestMethod -Method Post `
    -Uri "https://api.github.com/repos/$Repo/releases" `
    -Headers @{
        Authorization = "Bearer $token"
        Accept        = "application/vnd.github+json"
        "User-Agent"  = "release-script"
    } `
    -ContentType "application/json" `
    -Body $payload | Out-Null

Write-Host "[6/6] Release v$Version 已创建"
Write-Host ""
Write-Host "完成：https://github.com/$Repo/releases/tag/v$Version"
Write-Host "下一步：HACS 里等待更新提示（可点重新加载数据），更新后重启 HA。"
