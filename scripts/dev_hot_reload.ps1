<#
.SYNOPSIS
  在 Android 真机上以热重载方式调试 minusic（保留现有应用数据）。
.DESCRIPTION
  1. 使用 release 同签名（-Pminusic.debugReleaseSigning=true）构建 debug APK，避免与手机上的正式包签名冲突；
  2. 预装一次（仅当版本或签名变化时才真正覆盖，支持 MIUI「继续安装」弹窗自动确认）；
  3. 通过 flutter attach 连接 VM Service，支持 r / R 手动控制、保存 .dart 文件自动热重载，按 d 断开并保留 App、按 q 停止 App。
.PARAMETER DeviceId
  adb 设备序列号；不传时若只有一台设备则自动选择。
.PARAMETER NoWatch
  关闭文件保存自动热重载（仍可手动按 r / R）。
.PARAMETER DebugSigning
  使用默认 debug 签名而非 release 同签名（仅用于手机上未安装 release 版时的独立调试，覆盖 release 会触发卸载丢数据，因此默认不推荐）。
#>
param(
    [string]$DeviceId = '',
    [switch]$NoWatch,
    [switch]$DebugSigning
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$RepoRoot = Split-Path -Parent $PSScriptRoot
$AppDir = Join-Path $RepoRoot 'app'
$LibDir = Join-Path $AppDir 'lib'
$Pubspec = Join-Path $AppDir 'pubspec.yaml'

# 1. Toolchain resolution (project-pinned Flutter 3.50.4 + JDK 21)
$ToolsRoot = 'E:\deepseek-harness\work-workspace\.tools'
$FlutterRoot = if (Test-Path (Join-Path $ToolsRoot 'flutter-3.50.4')) {
    Join-Path $ToolsRoot 'flutter-3.50.4'
} else { Split-Path (Split-Path (Get-Command flutter.bat -ErrorAction Stop).Source -Parent) -Parent }

$Jdk21 = Join-Path $ToolsRoot 'jdk-21'
if (Test-Path $Jdk21) { $env:JAVA_HOME = $Jdk21 }
$env:GRADLE_USER_HOME = if ($env:GRADLE_USER_HOME) { $env:GRADLE_USER_HOME } else { Join-Path $ToolsRoot 'gradle-upgrade-home' }

$Dart = Join-Path $FlutterRoot 'bin\cache\dart-sdk\bin\dart.exe'
$FlutterPkgs = Join-Path $FlutterRoot 'packages\flutter_tools\.dart_tool\package_config.json'
$FlutterSnap = Join-Path $FlutterRoot 'bin\cache\flutter_tools.snapshot'
$FlutterTool = @($Dart, "--packages=$FlutterPkgs", $FlutterSnap)

$AdbCandidates = @(
    (Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'),
    'C:\Users\cried\AppData\Local\Android\Sdk\platform-tools\adb.exe'
)
$Adb = $AdbCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $Adb) { throw '未找到 adb.exe，请检查 Android SDK 路径。' }

# Run native adb without polluting PowerShell's error stream (PS 5.1 NativeCommandError quirk)
function Invoke-Adb {
    param([string[]]$Arguments, [string]$Serial = $DeviceId, [int]$TimeoutSec = 60)
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = $Adb
    $all = @()
    if ($Serial) { $all += @('-s', $Serial) }
    $all += $Arguments
    $psi.Arguments = ($all | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $proc = [System.Diagnostics.Process]::Start($psi)
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
        try { $proc.Kill() } catch {}
        return @{ ExitCode = -1; StdOut = ''; StdErr = 'adb timeout' }
    }
    return @{ ExitCode = $proc.ExitCode; StdOut = $outTask.Result; StdErr = $errTask.Result }
}

# 2. Device selection
$devicesRaw = (Invoke-Adb -Arguments @('devices') -Serial '').StdOut
$online = [regex]::Matches($devicesRaw, '(?m)^(\S+)\s+device\s*$') | ForEach-Object { $_.Groups[1].Value }
if (-not $DeviceId) {
    if ($online.Count -eq 1) { $DeviceId = $online[0] }
    else { throw "当前在线设备：$($online -join ', ')。请用 -DeviceId 指定目标设备。" }
}
Write-Host "[dev] 目标设备: $DeviceId" -ForegroundColor Cyan

# Read package & version from pubspec + build.gradle.kts
$pubText = Get-Content -Raw -Encoding UTF8 $Pubspec
$version = if ($pubText -match '(?m)^version:\s*([^\s#]+)') { $Matches[1] } else { '0.0.0' }
$versionCode = if ($version -match '\+(\d+)$') { $Matches[1] } else { '1' }
$buildGradle = Get-Content -Raw -Encoding UTF8 (Join-Path $AppDir 'android\app\build.gradle.kts')
$packageName = if ($buildGradle -match 'applicationId\s*=\s*"([^"]+)"') { $Matches[1] } else { 'com.lemonsleet.minusic' }

$signArgs = @()
if (-not $DebugSigning) {
    $keyProps = Join-Path $AppDir 'android\key.properties'
    if (-not (Test-Path $keyProps)) { throw "未找到 $keyProps，无法与已安装的 release 包同签名覆盖。请配置 key.properties 或使用 -DebugSigning（注意会卸载重装并清空数据）。" }
    $signArgs = @('-Pminusic.debugReleaseSigning=true')
}

# 3. Build debug APK
Write-Host '[dev] 构建 debug APK（首次约 1–2 分钟）...' -ForegroundColor Cyan
Push-Location $AppDir
try {
    $buildPsi = [System.Diagnostics.ProcessStartInfo]::new()
    $buildPsi.FileName = $FlutterTool[0]
    $buildArgs = @($FlutterTool[1], $FlutterTool[2], 'build', 'apk', '--debug', '--no-pub') + $signArgs
    $buildPsi.Arguments = ($buildArgs | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
    $buildPsi.WorkingDirectory = $AppDir
    $buildPsi.UseShellExecute = $false
    $buildPsi.RedirectStandardOutput = $true
    $buildPsi.RedirectStandardError = $true
    $buildPsi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $buildPsi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $buildPsi.EnvironmentVariables['JAVA_HOME'] = $env:JAVA_HOME
    $buildPsi.EnvironmentVariables['GRADLE_USER_HOME'] = $env:GRADLE_USER_HOME
    $buildProc = [System.Diagnostics.Process]::Start($buildPsi)
    $bOutTask = $buildProc.StandardOutput.ReadToEndAsync()
    $bErrTask = $buildProc.StandardError.ReadToEndAsync()
    $bOutTask.Wait()
    $bErrTask.Wait()
    if ($bOutTask.Result) { Write-Host $bOutTask.Result }
    if ($bErrTask.Result) { Write-Host $bErrTask.Result -ForegroundColor DarkYellow }
    $buildProc.WaitForExit()
    if ($buildProc.ExitCode -ne 0) { throw "flutter build apk --debug 失败 (exit $($buildProc.ExitCode))" }
} finally {
    Pop-Location
}

$Apk = Join-Path $AppDir 'build\app\outputs\flutter-apk\app-debug.apk'
if (-not (Test-Path $Apk)) { throw "未找到构建产物：$Apk" }

# 4. Pre-install helper with MIUI dialog auto-confirm and NO uninstall fallback
function Invoke-AdbInstall {
    param([string]$ApkPath, [string]$Serial)
    $psi = [System.Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = $Adb
    $extra = if ($ApkPath -like '* -d') { '-d ' } else { '' }
    $cleanPath = $ApkPath -replace ' -d$', ''
    $psi.Arguments = "-s $Serial install -r -t ${extra}`"$cleanPath`""
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $proc = [System.Diagnostics.Process]::Start($psi)
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()

    $deadline = (Get-Date).AddMinutes(2)
    $lastTap = [DateTime]::MinValue
    $tapCount = 0
    while (-not $proc.HasExited -and (Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 800
        if ($proc.HasExited) { break }
        if (((Get-Date) - $lastTap).TotalSeconds -lt 6 -or $tapCount -ge 2) { continue }
        try {
            Invoke-Adb -Arguments @('shell', 'uiautomator', 'dump', '/data/local/tmp/minusic_hot_ui.xml') -Serial $Serial | Out-Null
            $xml = (Invoke-Adb -Arguments @('exec-out', 'cat', '/data/local/tmp/minusic_hot_ui.xml') -Serial $Serial).StdOut
            if ($xml -match 'packageinstaller|AdbInstallActivity|USB安装') {
                $m = [regex]::Match($xml, '<node[^>]*(?:text|content-desc)="(?:继续安装|仍然安装)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')
                if (-not $m.Success) {
                    $m = [regex]::Match($xml, '<node[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"[^>]*(?:text|content-desc)="(?:继续安装|仍然安装)"')
                }
                if ($m.Success) {
                    $cx = [int](([int]$m.Groups[1].Value + [int]$m.Groups[3].Value) / 2)
                    $cy = [int](([int]$m.Groups[2].Value + [int]$m.Groups[4].Value) / 2)
                    Invoke-Adb -Arguments @('shell', 'input', 'tap', "$cx", "$cy") -Serial $Serial | Out-Null
                    $lastTap = Get-Date
                    $tapCount++
                    Write-Host "[dev] 已自动点击 MIUI 安装确认「继续安装」($cx, $cy)" -ForegroundColor Yellow
                }
            }
        } catch {
            # Ignore transient uiautomator failures while activity is starting
        }
    }
    if (-not $proc.HasExited) { $proc.WaitForExit(60000) | Out-Null }
    $out = $outTask.Result
    $err = $errTask.Result
    return @{ ExitCode = $proc.ExitCode; Output = "$out`n$err" }
}

# Check currently installed package version & signature vs APK
function Get-ApkCertSha256 {
    param([string]$ApkPath)
    $btRoot = Join-Path $env:LOCALAPPDATA 'Android\Sdk\build-tools'
    if (-not (Test-Path $btRoot)) { $btRoot = 'C:\Users\cried\AppData\Local\Android\Sdk\build-tools' }
    $bt = Get-ChildItem $btRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
    if ($bt) {
        $signer = Join-Path $bt 'apksigner.bat'
        if (Test-Path $signer) {
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            $out = cmd /c "`"$signer`" verify --print-certs `"$ApkPath`"" 2>$null | Out-String
            $ErrorActionPreference = $prevEap
            $m = [regex]::Match($out, 'certificate SHA-256 digest:\s*([0-9A-Fa-f]+)')
            if ($m.Success) { return $m.Groups[1].Value.ToLowerInvariant() }
        }
    }
    $keytool = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
    $out = & $keytool -printcert -jarfile $ApkPath 2>$null | Out-String
    $m = [regex]::Match($out, 'SHA256:\s*([0-9A-Fa-f:]+)')
    if ($m.Success) { return $m.Groups[1].Value.Replace(':', '').ToLowerInvariant() }
    return $null
}

function Get-DeviceCertSha256 {
    param([string]$Serial, [string]$Pkg)
    $paths = ((Invoke-Adb -Arguments @('shell', 'pm', 'path', $Pkg) -Serial $Serial).StdOut -split "`n") | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^package:' }
    if (-not $paths) { return $null }
    $remote = ($paths | Select-Object -First 1).Replace('package:', '').Trim()
    $tmp = Join-Path $env:TEMP 'minusic-device-installed.apk'
    Invoke-Adb -Arguments @('pull', $remote, $tmp) -Serial $Serial | Out-Null
    if (-not (Test-Path $tmp)) { return $null }
    return Get-ApkCertSha256 $tmp
}

$deviceCert = Get-DeviceCertSha256 -Serial $DeviceId -Pkg $packageName
$apkCert = Get-ApkCertSha256 $Apk
$needInstall = $true
if ($deviceCert -and $apkCert -and $deviceCert -eq $apkCert) {
    $dumpsys = (Invoke-Adb -Arguments @('shell', 'dumpsys', 'package', $packageName) -Serial $DeviceId).StdOut
    $installedVersionCode = ([regex]::Match($dumpsys, 'versionCode=\d+')).Value
    if ($installedVersionCode -match "versionCode=$versionCode\b") {
        $needInstall = $false
    }
}

if ($needInstall) {
    if (-not $deviceCert -or $deviceCert -ne $apkCert) {
        Write-Host "[dev] 提示：设备当前包签名与 debug 包不同（或设备未安装），覆盖安装可能需要卸载旧包（会丢失数据）。" -ForegroundColor Yellow
    }
    Write-Host '[dev] 预装 debug APK...' -ForegroundColor Cyan
    $install = Invoke-AdbInstall -ApkPath $Apk -Serial $DeviceId
    if ($install.ExitCode -ne 0 -or $install.Output -match 'Failure') {
        if ($install.Output -match 'VERSION_DOWNGRADE') {
            $install = Invoke-AdbInstall -ApkPath "$Apk -d" -Serial $DeviceId
        }
    }
    if ($install.ExitCode -ne 0 -or $install.Output -match 'Failure') {
        Write-Error "预装失败（未卸载旧应用，数据未丢）：`n$($install.Output)"
        exit 1
    }
    Write-Host '[dev] 预装成功（应用数据已保留）' -ForegroundColor Green
} else {
    Write-Host '[dev] 同签名同版本 debug 包已在设备上，跳过预装' -ForegroundColor Green
}

# 5. flutter attach + file watcher + keyboard loop
# Make sure the debug app process is running so attach can find its VM Service immediately
$pidNow = ((Invoke-Adb -Arguments @('shell', 'pidof', $packageName) -Serial $DeviceId).StdOut).Trim()
if (-not $pidNow) {
    Write-Host '[dev] 启动应用进程...' -ForegroundColor Cyan
    Invoke-Adb -Arguments @('shell', 'am', 'start', '-n', "$packageName/.MainActivity") -Serial $DeviceId | Out-Null
}

Write-Host '[dev] 启动 flutter attach：r=热重载  R=热重启  d=退出调试并保留 App  q=退出并停止 App（也可直接按 Ctrl+C）' -ForegroundColor Cyan
if (-not $NoWatch) {
    Write-Host "[dev] 已开启保存自动热重载：监听 app/lib/**/*.dart（按 .g.dart / .freezed.dart 生成的代码除外）" -ForegroundColor DarkGray
}
$attachArgs = $FlutterTool + @('attach', '-d', $DeviceId, '--app-id', $packageName, '-t', 'lib/main.dart', '--no-dds')
$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = $attachArgs[0]
$psi.Arguments = ($attachArgs[1..($attachArgs.Count - 1)] | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
$psi.WorkingDirectory = $AppDir
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
$psi.EnvironmentVariables['JAVA_HOME'] = $env:JAVA_HOME
$psi.EnvironmentVariables['GRADLE_USER_HOME'] = $env:GRADLE_USER_HOME

$proc = [System.Diagnostics.Process]::Start($psi)
$proc.EnableRaisingEvents = $true
$stdoutQueue = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
$stderrQueue = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
Register-ObjectEvent -InputObject $proc -EventName OutputDataReceived -Action {
    if ($null -ne $EventArgs.Data) {
        $Event.MessageData.Enqueue($EventArgs.Data)
    }
} -MessageData $stdoutQueue | Out-Null
Register-ObjectEvent -InputObject $proc -EventName ErrorDataReceived -Action {
    if ($null -ne $EventArgs.Data) { $Event.MessageData.Enqueue($EventArgs.Data) }
} -MessageData $stderrQueue | Out-Null

$proc.BeginOutputReadLine()
$proc.BeginErrorReadLine()

$watcher = $null
if (-not $NoWatch) {
    $watcher = [System.IO.FileSystemWatcher]::new($LibDir, '*.dart')
    $watcher.IncludeSubdirectories = $true
    $watcher.NotifyFilter = [System.IO.NotifyFilters]::LastWrite
    $watcher.EnableRaisingEvents = $true
}

function Send-HotKey([string]$Key, [string]$Label) {
    try {
        $proc.StandardInput.WriteLine($Key)
        $proc.StandardInput.Flush()
        if ($Label) { Write-Host "[dev] 触发$Label..." -ForegroundColor Cyan }
    } catch {
        Write-Host "[dev] 无法发送按键（进程可能已退出）：$_" -ForegroundColor Red
    }
}

$pendingChange = $false
$attached = $false
$reloadInFlight = $false
$script:reloadStartedAt = [DateTime]::MinValue
$script:lastReloadAt = [DateTime]::MinValue
$exitCode = 0
$script:consoleRaw = $false

# Put host console into raw mode so keystrokes pass straight to Flutter (single-char mode)
if (-not [Console]::IsInputRedirected) {
    try {
        Add-Type -Namespace NativeMethods -Name ConsoleEx -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern System.IntPtr GetStdHandle(int nStdHandle);
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern bool GetConsoleMode(System.IntPtr hConsoleHandle, out uint lpMode);
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern bool SetConsoleMode(System.IntPtr hConsoleHandle, uint dwMode);
'@
        $script:stdInHandle = [NativeMethods.ConsoleEx]::GetStdHandle(-10)
        [uint32]$script:origMode = 0
        if ([NativeMethods.ConsoleEx]::GetConsoleMode($script:stdInHandle, [ref]$script:origMode)) {
            # Disable ENABLE_LINE_INPUT(0x0002) | ENABLE_ECHO_INPUT(0x0004), keep ENABLE_PROCESSED_INPUT(0x0001)
            [uint32]$newMode = $script:origMode -band (-bnot ([uint32]0x0002 -bor [uint32]0x0004))
            [NativeMethods.ConsoleEx]::SetConsoleMode($script:stdInHandle, $newMode) | Out-Null
            $script:consoleRaw = $true
        }
    } catch {}
}

try {
    while (-not $proc.HasExited) {
        $line = $null
        while ($stdoutQueue.TryDequeue([ref]$line)) {
            Write-Host $line
            if ($line -match 'Flutter run key commands|Flutter hot reload') { $attached = $true }
            if ($line -match 'Performing hot reload|Performing hot restart') { $reloadInFlight = $true; $script:reloadStartedAt = Get-Date }
            if ($line -match 'libraries in|Restarted application|Could not find|Error|Exception|reload rejected|Failed to hot reload') {
                if ($reloadInFlight) {
                    $reloadInFlight = $false
                    $script:lastReloadAt = Get-Date
                }
            }
        }
        while ($stderrQueue.TryDequeue([ref]$line)) { Write-Host $line -ForegroundColor DarkGray }

        if (-not [Console]::IsInputRedirected -and [Console]::KeyAvailable) {
            $keyInfo = [Console]::ReadKey($true)
            # Forward key directly to Flutter's own command handler (supports h, r, R, d, q, i, P, c, etc.)
            $ch = [string]$keyInfo.KeyChar
            if ($ch -eq "`r") { continue }
            Send-HotKey $ch ''
            if ($ch -in @('r', 'R')) { $reloadInFlight = $true; $script:reloadStartedAt = Get-Date }
            if ($ch -in @('d', 'D', 'q', 'Q')) {
                # Give Flutter time to detach/exit cleanly
                $proc.WaitForExit(8000) | Out-Null
                break
            }
        }

        if ($null -ne $watcher) {
            $sawChange = $false
            do {
                $change = $watcher.WaitForChanged([System.IO.WatcherChangeTypes]::Changed -bor [System.IO.WatcherChangeTypes]::Created, 100)
                if (-not $change.TimedOut -and $change.Name -like '*.dart' -and $change.Name -notlike '*.g.dart' -and $change.Name -notlike '*.freezed.dart') {
                    $sawChange = $true
                }
            } while (-not $change.TimedOut)
            if ($sawChange -and -not $reloadInFlight) {
                $pendingChange = $true
                $lastChangeAt = Get-Date
            }
        } else {
            Start-Sleep -Milliseconds 150
        }

        $cooldownPassed = ((Get-Date) - $script:lastReloadAt).TotalSeconds -ge 2
        if ($reloadInFlight -and ((Get-Date) - $script:reloadStartedAt).TotalSeconds -ge 30) {
            $reloadInFlight = $false
            $script:lastReloadAt = Get-Date
        }
        if ($pendingChange -and $attached -and -not $reloadInFlight -and $cooldownPassed -and ((Get-Date) - $lastChangeAt).TotalMilliseconds -ge 600) {
            $pendingChange = $false
            $reloadInFlight = $true
            $script:reloadStartedAt = Get-Date
            Send-HotKey 'r' '自动热重载（检测到文件保存）'
        }
    }
    $exitCode = $proc.ExitCode
} finally {
    if ($watcher) { $watcher.Dispose() }
    if ($script:consoleRaw) {
        [NativeMethods.ConsoleEx]::SetConsoleMode($script:stdInHandle, $script:origMode) | Out-Null
    }
    if (-not $proc.HasExited) { $proc.Kill() }
    Get-EventSubscriber | Where-Object { $_.SourceObject -eq $proc } | Unregister-Event
}
exit $exitCode
