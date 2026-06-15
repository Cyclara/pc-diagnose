@echo off
chcp 65001 >nul 2>&1

:: ============================================
::   电脑诊断工具
::   双击运行，无需任何额外操作
:: ============================================

set "TMP_PS1=%TEMP%\_pc_diagnose_%RANDOM%.ps1"
set "BATPATH=%~f0"
set "TMPPS1=%TMP_PS1%"

:: 用 EncodedCommand 提取内嵌脚本并执行
powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand "JABiAGEAdAA9AFsASQBPAC4ARgBpAGwAZQBdADoAOgBSAGUAYQBkAEEAbABsAFQAZQB4AHQAKAAkAGUAbgB2ADoAQgBBAFQAUABBAFQASAAsAFsAVABlAHgAdAAuAEUAbgBjAG8AZABpAG4AZwBdADoAOgBVAFQARgA4ACkAOwAkAGkAPQAkAGIAYQB0AC4ASQBuAGQAZQB4AE8AZgAoACIAUABTADEAQwBPAEQARQBTAFQAQQBSAFQAIgApADsAJABqAD0AJABiAGEAdAAuAEkAbgBkAGUAeABPAGYAKAAiAFAAUwAxAEMATwBEAEUARQBOAEQAIgApADsAJABwAHMAPQAkAGIAYQB0AC4AUwB1AGIAcwB0AHIAaQBuAGcAKAAkAGkAKwAxADIALAAkAGoALQAkAGkALQAxADIAKQAuAFQAcgBpAG0AKAApADsAWwBJAE8ALgBGAGkAbABlAF0AOgA6AFcAcgBpAHQAZQBBAGwAbABUAGUAeAB0ACgAJABlAG4AdgA6AFQATQBQAFAAUwAxACwAJABwAHMALABbAFQAZQB4AHQALgBFAG4AYwBvAGQAaQBuAGcAXQA6ADoAVQBUAEYAOAApADsAJABnAGwAbwBiAGEAbAA6AF8AcwBlAGwAZgBFAHgAdAByAGEAYwB0AGUAZAA9ACQAdAByAHUAZQA7ACAAJABnAGwAbwBiAGEAbAA6AF8AdABtAHAAUABTADEAPQAkAGUAbgB2ADoAVABNAFAAUABTADEAOwAgACYAIAAkAGUAbgB2ADoAVABNAFAAUABTADEA"

:: 后备清理
if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
exit /b

PS1CODESTART
[Console]::OutputEncoding = [Text.Encoding]::GetEncoding(936)
$OutputEncoding = [Text.Encoding]::GetEncoding(936)

$Report = "$env:USERPROFILE\Desktop\电脑诊断报告.txt"

Write-Host "============================================" -ForegroundColor Green
Write-Host "        电脑诊断工具 - 正在收集信息" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "请不要关闭此窗口，大约需要 3-5 分钟..." -ForegroundColor Yellow
Write-Host ""

function Add-Section($num, $title) {
    Write-Host "[$num/25] $title..." -ForegroundColor Cyan
    $header = "`r`n============================================`r`n $num. $title`r`n============================================`r`n"
    Add-Content -Path $Report -Value $header -Encoding UTF8
}

# 原生命令：用 cmd /c 捕获，输出 GBK，转 UTF-8 写入报告
function Run-Native($cmdString) {
    $tmpFile = [System.IO.Path]::GetTempFileName()
    try {
        cmd /c "$cmdString > `"$tmpFile`" 2>&1" | Out-Null
        $gbk = [System.Text.Encoding]::GetEncoding(936)
        $text = [System.IO.File]::ReadAllText($tmpFile, $gbk)
    } catch {
        $text = $_.Exception.Message
    }
    Remove-Item $tmpFile -ErrorAction SilentlyContinue
    Add-Content -Path $Report -Value $text -Encoding UTF8
    Add-Content -Path $Report -Value "" -Encoding UTF8
}

# PowerShell 命令：用 Out-String 捕获
function Run-PS($scriptBlock) {
    try {
        $output = & $scriptBlock 2>&1 | Out-String
    } catch {
        $output = $_.Exception.Message
    }
    Add-Content -Path $Report -Value $output -Encoding UTF8
    Add-Content -Path $Report -Value "" -Encoding UTF8
}

# 初始化报告
@"
============================================
         电 脑 诊 断 报 告
============================================
生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')

"@ | Set-Content -Path $Report -Encoding UTF8

# ===== 原生命令（GBK 编码，用 cmd /c 捕获） =====

Add-Section 1 "系统基本信息"
Run-Native "systeminfo"

Add-Section 2 "Windows 激活状态"
Run-Native "cscript //nologo `"%systemroot%\system32\slmgr.vbs`" /dli"

Add-Section 7 "网络信息"
Run-Native "ipconfig && echo. && echo --- 网络连接测试 --- && ping -n 2 www.baidu.com"

Add-Section 21 "计划任务（非微软的任务，可能含流氓软件）"
Run-Native "schtasks /query /fo TABLE"

Add-Section 22 "代理 / DNS 劫持检测"
Run-Native "reg query `"HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings`" /v ProxyEnable && reg query `"HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings`" /v ProxyServer && echo. && echo --- Hosts 文件 --- && type `"%systemroot%\System32\drivers\etc\hosts`""

Add-Section 24 "Windows 组件存储健康（快速检查）"
Run-Native "Dism /Online /Cleanup-Image /CheckHealth"

# ===== PowerShell 命令（UTF-8 编码，用 Out-String 捕获） =====

Add-Section 3 "CPU 信息"
Run-PS { Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed | Format-List }

Add-Section 4 "内存信息"
Run-PS {
    $memTypes = @{20='DDR4';21='DDR5';24='DDR3'}
    Get-CimInstance Win32_PhysicalMemory | Select-Object Manufacturer,@{N='SizeGB';E={[math]::Round($_.Capacity/1GB,0)}},Speed,@{N='MemoryType';E={if($memTypes.ContainsKey($_.MemoryType)){$memTypes[$_.MemoryType]}else{$_.MemoryType}}} | Format-Table -AutoSize
}

Add-Section 5 "磁盘信息与空间"
Run-PS {
    Get-PSDrive -PSProvider FileSystem | Where-Object {$_.Used -ne $null} | ForEach-Object {
        $used=[math]::Round($_.Used/1GB,1)
        $free=[math]::Round($_.Free/1GB,1)
        $total=[math]::Round(($_.Used+$_.Free)/1GB,1)
        "$($_.Name): $total GB total, $used GB used, $free GB free"
    }
}

Add-Section 6 "显卡信息"
Run-PS { Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,@{N='VRAM_GB';E={[math]::Round($_.AdapterRAM/1GB,1)}} | Format-List }

Add-Section 8 "运行中的进程（前30个最占内存的）"
Run-PS { Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 30 Name,@{N='MemMB';E={[math]::Round($_.WorkingSet64/1MB,0)}},CPU | Format-Table -AutoSize }

Add-Section 9 "开机启动项"
Run-PS { Get-CimInstance Win32_StartupCommand | Select-Object Name,Command,Location | Format-Table -AutoSize -Wrap }

Add-Section 10 "已安装的重要软件"
Run-PS { Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' 2>$null | Where-Object {$_.DisplayName} | Select-Object DisplayName,DisplayVersion,InstallDate | Sort-Object DisplayName | Format-Table -AutoSize }

Add-Section 11 "最近的 Windows 更新"
Run-PS { Get-HotFix | Sort-Object InstalledOn -Descending -ErrorAction SilentlyContinue | Select-Object -First 15 HotFixID,Description,InstalledOn | Format-Table -AutoSize }

Add-Section 12 "最近的系统错误（事件日志）"
Run-PS { Get-EventLog -LogName System -EntryType Error -Newest 15 -ErrorAction SilentlyContinue | Select-Object TimeGenerated,Source,Message | Format-List }

Add-Section 13 "最近的应用错误"
Run-PS { Get-EventLog -LogName Application -EntryType Error -Newest 10 -ErrorAction SilentlyContinue | Select-Object TimeGenerated,Source,Message | Format-List }

Add-Section 14 "蓝屏记录（近30天）"
Run-PS { Get-WinEvent -FilterHashtable @{LogName='System'; Id=1001; StartTime=(Get-Date).AddDays(-30)} -ErrorAction SilentlyContinue | Where-Object {$_.ProviderName -eq 'Microsoft-Windows-WER-SystemErrorReporting'} | Select-Object TimeCreated,Message | Format-List }

Add-Section 15 "安全软件状态"
Run-PS { Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue | Select-Object displayName | Format-Table -AutoSize }

Add-Section 16 "磁盘健康（SMART 状态）"
Run-PS { Get-CimInstance Win32_DiskDrive | Select-Object Model,@{N='SizeGB';E={[math]::Round($_.Size/1GB,0)}},Status,MediaType | Format-Table -AutoSize }

Add-Section 17 "有问题的驱动（有错误码的设备）"
Run-PS { Get-CimInstance Win32_PnPEntity | Where-Object {$_.ConfigManagerErrorCode -ne 0} | Select-Object Name,@{N='ErrorCode';E={$_.ConfigManagerErrorCode}} | Format-Table -AutoSize }

Add-Section 18 "电池信息（笔记本）"
Run-PS {
    $b = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue
    if ($b) { $b | Select-Object Name,EstimatedChargeRemaining,BatteryStatus | Format-List }
    else { "No battery detected (desktop PC)" }
}

Add-Section 19 "系统运行时间"
Run-PS {
    $os = Get-CimInstance Win32_OperatingSystem
    $uptime = (Get-Date) - $os.LastBootUpTime
    "Last boot: $($os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm:ss'))"
    "Uptime: $($uptime.Days)d $($uptime.Hours)h $($uptime.Minutes)m"
}

Add-Section 20 "磁盘读写错误（近7天）"
Run-PS { Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='disk','Ntfs'; StartTime=(Get-Date).AddDays(-7)} -ErrorAction SilentlyContinue | Select-Object -First 20 TimeCreated,Id,Message | Format-List }

Add-Section 23 "CPU 占用最高的进程（前20）"
Run-PS { Get-Process | Sort-Object CPU -Descending | Select-Object -First 20 Name,@{N='CPU_Sec';E={[math]::Round($_.CPU,1)}},@{N='MemMB';E={[math]::Round($_.WorkingSet64/1MB,0)}},Id | Format-Table -AutoSize }

Add-Section 25 "临时文件占用空间"
Run-PS {
    $t = $env:TEMP
    $size = (Get-ChildItem $t -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    "User Temp: $t = $([math]::Round($size/1GB,2)) GB"
    $t = "C:\Windows\Temp"
    $size = (Get-ChildItem $t -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    "Windows Temp: $t = $([math]::Round($size/1GB,2)) GB"
    $t = "C:\Windows\SoftwareDistribution"
    $size = (Get-ChildItem $t -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    "WU Cache: $t = $([math]::Round($size/1GB,2)) GB"
    $shell = New-Object -ComObject Shell.Application
    $rb = $shell.NameSpace(10)
    "RecycleBin items: $($rb.Items().Count)"
}

# 完成
@"

============================================
          报告生成完毕 - 共 25 项检查
============================================
"@ | Add-Content -Path $Report -Encoding UTF8

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  诊断完成！" -ForegroundColor Green
Write-Host "  报告已保存到你的桌面：$Report" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "请把这个文件发给帮你检查电脑的朋友" -ForegroundColor Yellow
Write-Host ""
Write-Host "按任意键关闭此窗口..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# === 清理临时文件 ===
if ($global:_selfExtracted -and $global:_tmpPS1 -and (Test-Path $global:_tmpPS1)) {
    Remove-Item $global:_tmpPS1 -Force -ErrorAction SilentlyContinue
}

PS1CODEEND
