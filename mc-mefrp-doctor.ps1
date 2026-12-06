<#
.SYNOPSIS
    Minecraft Java 版联机报错 getsockopt / Connection timed out 一键只读体检脚本
.DESCRIPTION
    纯本地只读诊断，不修改任何系统设置，也不上传任何本机数据。
    自动扫描 Java 监听端口、server.properties、127.0.0.1 回环连通性及 Windows 防火墙放行状态，
    并生成可直接填入 ME Frp V5（幻缘映射）的 TCP 隧道参数。
#>
param(
    [int]$Port = 0,
    [string]$ServerDir = ".",
    [switch]$Demo
)

$ErrorActionPreference = "SilentlyContinue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Write-Tag {
    param([string]$Level, [string]$Msg, [ConsoleColor]$Color = [ConsoleColor]::Gray)
    Write-Host ("  [{0}] " -f $Level) -NoNewline -ForegroundColor $Color
    Write-Host $Msg
}

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  MC Java x ME Frp V5 联机排错一键体检 (mc-mefrp-doctor)" -ForegroundColor Green
Write-Host "  纯只读诊断 · 零修改系统 · 专治 getsockopt / timed out" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

if ($Demo) {
    Write-Tag "1/4" "发现 Java 进程 (javaw.exe) 正在监听本地端口: 54321" Cyan
    Write-Tag "PASS" "本机回环连接 127.0.0.1:54321 成功 (延迟 2 ms)" Green
    Write-Tag "PASS" "Windows 防火墙已放行 javaw.exe 入站规则" Green
    Write-Tag "4/4" "正在生成 ME Frp V5 TCP 隧道推荐配置..." Cyan
    Write-Host ""
    Write-Host "+------------------ ME Frp V5 隧道填入参数 ------------------+" -ForegroundColor Green
    Write-Host "|  协议类型 : TCP（Minecraft Java 版必选，别选 UDP/HTTP）    |" -ForegroundColor White
    Write-Host "|  本地 IP  : 127.0.0.1                                      |" -ForegroundColor White
    Write-Host "|  本地端口 : 54321  (每次重开局域网存档后需重跑核对)        |" -ForegroundColor Yellow
    Write-Host "|  朋友填写 : 面板分配的远程域名:远程端口 (勿填 127.0.0.1)   |" -ForegroundColor Cyan
    Write-Host "+------------------------------------------------------------+" -ForegroundColor Green
    Write-Host ""
    exit 0
}

# 1. Scan active Java listening ports + server.properties
$detectedPorts = New-Object System.Collections.Generic.List[int]
$javaProcs = Get-Process | Where-Object { $_.ProcessName -match "^java" }
if ($javaProcs) {
    $javaPids = $javaProcs.Id
    $listeners = Get-NetTCPConnection -State Listen | Where-Object {
        $javaPids -contains $_.OwningProcess -and $_.LocalPort -ge 1024 -and $_.LocalPort -ne 8080
    } | Sort-Object LocalPort -Unique
    foreach ($l in $listeners) {
        if (-not $detectedPorts.Contains([int]$l.LocalPort)) {
            $detectedPorts.Add([int]$l.LocalPort)
        }
    }
}

$propPort = 0
$onlineMode = "未知"
$whiteList = "未知"
$propFile = Join-Path $ServerDir "server.properties"
if (Test-Path $propFile) {
    $lines = Get-Content -Path $propFile -Encoding UTF8
    foreach ($ln in $lines) {
        if ($ln -match "^\s*server-port\s*=\s*(\d+)") { $propPort = [int]$Matches[1] }
        elseif ($ln -match "^\s*online-mode\s*=\s*(\S+)") { $onlineMode = $Matches[1] }
        elseif ($ln -match "^\s*white-list\s*=\s*(\S+)") { $whiteList = $Matches[1] }
    }
}

if ($Port -gt 0) {
    $targetPort = $Port
    Write-Tag "1/4" "使用指定检测端口: $targetPort" Cyan
} elseif ($detectedPorts.Count -gt 0) {
    if ($detectedPorts.Contains(25565)) { $targetPort = 25565 }
    else { $targetPort = $detectedPorts[0] }
    $portList = ($detectedPorts -join ", ")
    Write-Tag "PASS" "检测到 Java 监听端口: $portList (优先采用 $targetPort)" Green
} elseif ($propPort -gt 0) {
    $targetPort = $propPort
    Write-Tag "WARN" "未检测到活跃 Java 进程，但同目录 server.properties 配有端口 $targetPort（请先启动开服端）" Yellow
} else {
    $targetPort = 25565
    Write-Tag "WARN" "未检测到 Java 监听端口！请先在游戏中点「对局域网开放」或启动独立开服端（将按默认 25565 继续体检）" Yellow
}

if (Test-Path $propFile) {
    Write-Tag "INFO" "server.properties 配置: server-port=$propPort | online-mode=$onlineMode | white-list=$whiteList" DarkCyan
}

# 2. Local loopback TCP check
$tcpOk = $false
try {
    $client = New-Object System.Net.Sockets.TcpClient
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $iar = $client.BeginConnect("127.0.0.1", $targetPort, $null, $null)
    $connected = $iar.AsyncWaitHandle.WaitOne(1000, $false)
    if ($connected -and $client.Connected) {
        $client.EndConnect($iar)
        $sw.Stop()
        $tcpOk = $true
        Write-Tag "PASS" "本机回环连接 127.0.0.1:$targetPort 成功 (耗时 $($sw.ElapsedMilliseconds) ms)" Green
    }
    $client.Close()
} catch {
    $tcpOk = $false
}

if (-not $tcpOk) {
    Write-Tag "FAIL" "127.0.0.1:$targetPort 当前无服务响应 — 若此时隧道已开，朋友必报 Connection refused: getsockopt" Red
}

# 3. Read-only Windows Defender Firewall check
$fwStatus = "unknown"
try {
    $javaRules = Get-NetFirewallApplicationFilter | Where-Object { $_.Program -match "java(w)?\.exe" }
    $allowCount = 0
    foreach ($app in $javaRules) {
        $rule = Get-NetFirewallRule -AssociatedNetFirewallApplicationFilter $app | Where-Object {
            $_.Enabled -eq "True" -and $_.Direction -eq "Inbound" -and $_.Action -eq "Allow"
        }
        if ($rule) { $allowCount += @($rule).Count }
    }
    if ($allowCount -gt 0) {
        $fwStatus = "ok"
        Write-Tag "PASS" "Windows 防火墙已存在 $allowCount 条放行 Java 入站规则" Green
    } else {
        $fwStatus = "warn"
        Write-Tag "WARN" "未发现已启用的 Java 入站放行规则；若隧道在线仍报 timed out，请在防火墙放行 javaw.exe 或端口 $targetPort" Yellow
    }
} catch {
    Write-Tag "INFO" "当前权限无法读取防火墙规则列表（不影响本地端口检测）" DarkCyan
}

# 4. Summary & ME Frp V5 configuration box
Write-Host ""
Write-Host "+------------------ ME Frp V5 隧道填入参数 ------------------+" -ForegroundColor Green
Write-Host ("|  协议类型 : TCP（Minecraft Java 版必选，别选 UDP/HTTP）    |") -ForegroundColor White
Write-Host ("|  本地 IP  : 127.0.0.1                                      |") -ForegroundColor White
Write-Host ("|  本地端口 : {0,-46}|" -f "$targetPort  (局域网开放重开存档会变)") -ForegroundColor Yellow
Write-Host ("|  朋友填写 : 面板分配的远程地址:远程端口 (勿填 127.0.0.1)   |") -ForegroundColor Cyan
Write-Host "+------------------------------------------------------------+" -ForegroundColor Green
Write-Host ""

if (-not $tcpOk) {
    Write-Tag "NEXT" "请先启动游戏并点「对局域网开放」或开启服务端，再重新运行本工具确认 [PASS]。" Yellow
} elseif ($fwStatus -eq "warn") {
    Write-Tag "NEXT" "本地服务正常！去 ME Frp 面板填好上述参数并启动客户端；若仍超时再放行防火墙即可。" Cyan
} else {
    Write-Tag "NEXT" "本机体检全绿！去 ME Frp 面板确认隧道在线，将面板「远程地址:端口」发给朋友即可进服。" Green
}
Write-Host "  文档参考: https://www.mefrp.com/ | https://docs.mefrp.com/docs/app/minecraft" -ForegroundColor DarkGray
Write-Host ""
