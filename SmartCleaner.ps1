param([string]$QuickTarget = "")
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($QuickTarget -ne "") { $a += " -QuickTarget `"$QuickTarget`"" }
    Start-Process "powershell.exe" -ArgumentList $a -Verb RunAs; exit
}
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
[System.Windows.Forms.Application]::EnableVisualStyles()
$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Name Win -Namespace Native -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);'
[Native.Win]::ShowWindow([Native.Win]::GetConsoleWindow(), 0) | Out-Null

$LogFile = [Environment]::GetFolderPath("Desktop") + "\Cleaner_Log.txt"
$SystemProtected = @("C:\ProgramData", "$env:LOCALAPPDATA\Microsoft", "$env:APPDATA\Microsoft", "C:\ProgramData\Microsoft\Windows Defender", "C:\Windows", "C:\Program Files", "C:\Program Files (x86)", "C:\ProgramData", "C:\System Volume Information", "C:\Recovery", "C:\PerfLogs", "C:\MSOCache", "C:\Users\Default", "C:\Users\Default User", "C:\Users\Public", "C:\Users\All Users", "$env:USERPROFILE\AppData\Local\Microsoft", "$env:USERPROFILE\AppData\Roaming\Microsoft", "$env:USERPROFILE\AppData\Local\Programs", "$env:USERPROFILE\AppData\Local\JetBrains", "$env:USERPROFILE\AppData\Roaming\JetBrains")

function Test-IsSystemPath([string]$c) { $c = $c.TrimEnd('\'); if ($c -like "*\`$Recycle.Bin*") { return $true }; foreach ($s in $SystemProtected) { if ($c -eq $s -or $c -like "$s\*") { return $true } }; return $false }
function Test-IsSystemFile([System.IO.FileInfo]$fi) { if (-not $fi) { return $true }; if (@("pagefile.sys", "hiberfil.sys", "swapfile.sys", "dumpstack.log.tmp", "bootmgr", "bootnxt") -contains $fi.Name.ToLower()) { return $true }; if ($fi.Attributes.HasFlag([System.IO.FileAttributes]::System) -or (Test-IsSystemPath $fi.FullName)) { return $true }; return $false }
function Format-Size([long]$b) { if ($b -ge 1GB) { return "$([math]::Round($b / 1GB, 2)) ГБ" } elseif ($b -ge 1MB) { return "$([math]::Round($b / 1MB, 2)) МБ" } elseif ($b -ge 1KB) { return "$([math]::Round($b / 1KB, 2)) КБ" }; return "$b Байт" }
function Write-Log([string]$m) { "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $m" | Out-File $LogFile -Append -Encoding UTF8 }
function Send-ToRecycleBin([string]$path, [bool]$dir = $false) { if (Test-IsSystemPath $path) { return }; if ($dir) { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($path, 'AllDialogs', 'SendToRecycleBin') } else { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($path, 'AllDialogs', 'SendToRecycleBin') }; Write-Log "В КОРЗИНУ: $path" }
function Force-RemoveItem([string]$path) { if (Test-IsSystemPath $path) { return }; if (Test-Path $path -PathType Leaf) { $fi = Get-Item $path -Force; if ($fi) { $fi.Attributes = 'Normal' }; Remove-Item $path -Force; Write-Log "УДАЛЕН ФАЙЛ: $path"; return }; Get-ChildItem $path -Recurse -Force | ForEach-Object { $_.Attributes = 'Normal' }; $i = Get-Item $path -Force; if ($i) { $i.Attributes = 'Normal' }; Remove-Item $path -Recurse -Force; Write-Log "УДАЛЕНА ПАПКА: $path" }
function Select-Folder([string]$def = "C:\") { $FB = New-Object System.Windows.Forms.FolderBrowserDialog; $FB.Description = "Выберите папку"; $FB.SelectedPath = $def; if ($FB.ShowDialog() -eq 'OK') { if (Test-IsSystemPath $FB.SelectedPath) { [System.Windows.Forms.MessageBox]::Show("Защищено системой!", "Защита", 'OK', 'Warning') | Out-Null; return $null }; return $FB.SelectedPath }; return $null }
function Show-ModernSelector([string]$Title, [array]$ItemsList, [string]$Col1 = "Имя", [string]$Col2 = "Тип / Статус", [string]$Col3 = "Размер", [string]$Col4 = "Путь") {
    $Form = New-Object System.Windows.Forms.Form; $Form.Text = $Title; $Form.Size = New-Object System.Drawing.Size(960, 580); $Form.StartPosition = "CenterScreen"; $Form.TopMost = $true; $Form.BackColor = [System.Drawing.Color]::FromArgb(232, 241, 252)
    $TotalBytes = ($ItemsList | Measure-Object -Property Bytes -Sum).Sum
    $Info = New-Object System.Windows.Forms.Label; $Info.Text = "Найдено: $($ItemsList.Count) шт. | Объем: $(Format-Size $TotalBytes) (Отметьте нужное галочками)"; $Info.Location = New-Object System.Drawing.Point(15, 12); $Info.Size = New-Object System.Drawing.Size(910, 24); $Info.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold); $Form.Controls.Add($Info)
    $LV = New-Object System.Windows.Forms.ListView; $LV.Location = New-Object System.Drawing.Point(15, 42); $LV.Size = New-Object System.Drawing.Size(915, 440); $LV.View = 'Details'; $LV.CheckBoxes = $true; $LV.FullRowSelect = $true; $LV.GridLines = $true
    $LV.Columns.Add($Col1, 260) | Out-Null; $LV.Columns.Add($Col2, 180) | Out-Null; $LV.Columns.Add($Col3, 100) | Out-Null; $LV.Columns.Add($Col4, 350) | Out-Null
    foreach ($it in $ItemsList) { $lvi = New-Object System.Windows.Forms.ListViewItem($it.Col1); $lvi.SubItems.Add($it.Col2) | Out-Null; $lvi.SubItems.Add($it.Col3) | Out-Null; $lvi.SubItems.Add($it.Col4) | Out-Null; $lvi.Tag = $it; if ($it.IsAlert) { $lvi.ForeColor = [System.Drawing.Color]::DarkRed; $lvi.BackColor = [System.Drawing.Color]::MistyRose }; $LV.Items.Add($lvi) | Out-Null }
    $Form.Controls.Add($LV)
    $BtnAll = New-Object System.Windows.Forms.Button; $BtnAll.Text = "Отметить ВСЕ"; $BtnAll.Location = New-Object System.Drawing.Point(15, 495); $BtnAll.Size = New-Object System.Drawing.Size(140, 36); $BtnAll.Add_Click({ foreach ($i in $LV.Items) { $i.Checked = $true } }); $Form.Controls.Add($BtnAll)
    $BtnRed = New-Object System.Windows.Forms.Button; $BtnRed.Text = "Только красные"; $BtnRed.Location = New-Object System.Drawing.Point(165, 495); $BtnRed.Size = New-Object System.Drawing.Size(140, 36); $BtnRed.Add_Click({ foreach ($i in $LV.Items) { if ($i.Tag.IsAlert) { $i.Checked = $true } } }); $Form.Controls.Add($BtnRed)
    $BtnNone = New-Object System.Windows.Forms.Button; $BtnNone.Text = "Снять галочки"; $BtnNone.Location = New-Object System.Drawing.Point(315, 495); $BtnNone.Size = New-Object System.Drawing.Size(140, 36); $BtnNone.Add_Click({ foreach ($i in $LV.Items) { $i.Checked = $false } }); $Form.Controls.Add($BtnNone)
    $BtnDel = New-Object System.Windows.Forms.Button; $BtnDel.Text = "Выполнить выбранное"; $BtnDel.Location = New-Object System.Drawing.Point(615, 495); $BtnDel.Size = New-Object System.Drawing.Size(180, 36); $BtnDel.BackColor = [System.Drawing.Color]::FromArgb(220, 80, 80); $BtnDel.ForeColor = [System.Drawing.Color]::White; $BtnDel.FlatStyle = 'Flat'; $BtnDel.DialogResult = 'OK'; $Form.Controls.Add($BtnDel)
    $BtnCan = New-Object System.Windows.Forms.Button; $BtnCan.Text = "Отмена"; $BtnCan.Location = New-Object System.Drawing.Point(805, 495); $BtnCan.Size = New-Object System.Drawing.Size(125, 36); $BtnCan.DialogResult = 'Cancel'; $Form.Controls.Add($BtnCan)
    if ($Form.ShowDialog() -eq 'OK') { return @($LV.CheckedItems | ForEach-Object { $_.Tag }) }; return @()
}

Write-Log "=== ЗАПУСК УМНОГО ОЧИСТИТЕЛЯ (v10.0 SAFE) ==="
$MainForm = New-Object System.Windows.Forms.Form; $MainForm.Text = "Умный очиститель (SAFE v10.1)"; $MainForm.Size = New-Object System.Drawing.Size(680, 625); $MainForm.StartPosition = "CenterScreen"; $MainForm.FormBorderStyle = 'FixedDialog'; $MainForm.MaximizeBox = $false; $MainForm.BackColor = [System.Drawing.Color]::FromArgb(232, 241, 252)
$Header = New-Object System.Windows.Forms.Panel; $Header.Location = New-Object System.Drawing.Point(0, 0); $Header.Size = New-Object System.Drawing.Size(680, 75); $Header.BackColor = [System.Drawing.Color]::FromArgb(1, 36, 86); $MainForm.Controls.Add($Header)
$TitleLbl = New-Object System.Windows.Forms.Label; $TitleLbl.Text = "УМНЫЙ ОЧИСТИТЕЛЬ СИСТЕМЫ (SAFE)"; $TitleLbl.Location = New-Object System.Drawing.Point(20, 14); $TitleLbl.Size = New-Object System.Drawing.Size(620, 28); $TitleLbl.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold); $TitleLbl.ForeColor = [System.Drawing.Color]::White; $Header.Controls.Add($TitleLbl)
$SubLbl = New-Object System.Windows.Forms.Label; $SubLbl.Text = "Полный контроль: сначала показ процесса и списка -> затем ваше решение"; $SubLbl.Location = New-Object System.Drawing.Point(22, 45); $SubLbl.Size = New-Object System.Drawing.Size(620, 20); $SubLbl.Font = New-Object System.Drawing.Font("Segoe UI", 9); $SubLbl.ForeColor = [System.Drawing.Color]::LightSkyBlue; $Header.Controls.Add($SubLbl)
$StatusLbl = New-Object System.Windows.Forms.Label; $StatusLbl.Text = "Готов к работе."; $StatusLbl.Location = New-Object System.Drawing.Point(20, 515); $StatusLbl.Size = New-Object System.Drawing.Size(625, 22); $StatusLbl.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold); $MainForm.Controls.Add($StatusLbl)
$PBar = New-Object System.Windows.Forms.ProgressBar; $PBar.Location = New-Object System.Drawing.Point(20, 540); $PBar.Size = New-Object System.Drawing.Size(625, 22); $MainForm.Controls.Add($PBar)

function Set-Status([string]$t, [int]$pct = 0) { $StatusLbl.Text = $t; $PBar.Value = [math]::Min(100, [math]::Max(0, $pct)); [System.Windows.Forms.Application]::DoEvents() }
function New-MenuBtn([string]$t, [int]$x, [int]$y) { $b = New-Object System.Windows.Forms.Button; $b.Text = $t; $b.Location = New-Object System.Drawing.Point($x, $y); $b.Size = New-Object System.Drawing.Size(302, 52); $b.BackColor = [System.Drawing.Color]::White; $b.ForeColor = [System.Drawing.Color]::FromArgb(1, 36, 86); $b.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold); $b.FlatStyle = 'Flat'; $MainForm.Controls.Add($b); return $b }

$Btn1 = New-MenuBtn "1. Системный Temp" 20 95; $Btn2 = New-MenuBtn "2. Безопасный кэш папок" 343 95
$Btn3 = New-MenuBtn "3. Разбор Загрузок" 20 160; $Btn4 = New-MenuBtn "4. Файлы-гиганты (Топ-50)" 343 160
$Btn5 = New-MenuBtn "5. Список установленных программ" 20 225; $Btn6 = New-MenuBtn "6. Кэш видеокарты и Windows" 343 225
$Btn7 = New-MenuBtn "7. Дубликаты файлов" 20 290; $Btn8 = New-MenuBtn "8. Остатки программ в AppData" 343 290
$Btn9 = New-MenuBtn "9. Очистить Корзину Windows" 20 355; $Btn10 = New-MenuBtn "10. Открыть Лог" 343 355
$Btn11 = New-MenuBtn "11. Очистка кэша браузеров" 20 420; $Btn12 = New-MenuBtn "12. Диспетчер процессов (ОЗУ)" 343 420
$Btn1.Add_Click({
    Set-Status "Сканирую системный Temp..." 20
    $List = @(Get-ChildItem $env:TEMP -Recurse -File -Force | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-3) } | ForEach-Object { [PSCustomObject]@{ Col1=$_.Name; Col2=$_.LastWriteTime.ToString("yyyy-MM-dd"); Col3=Format-Size $_.Length; Col4=$_.FullName; Bytes=[long]$_.Length; IsAlert=$false } })
    Set-Status "Готов к работе." 0
    if ($List.Count -gt 0) { $Sel = @(Show-ModernSelector "СИСТЕМНЫЙ TEMP" ($List | Sort-Object Bytes -Descending)); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Set-Status "В Корзину: $($_.Col1)" 50; Send-ToRecycleBin $_.Col4 }; Set-Status "Готов к работе." 0; [System.Windows.Forms.MessageBox]::Show("Готово: $($Sel.Count) шт.", "OK") | Out-Null } } else { [System.Windows.Forms.MessageBox]::Show("Чисто!", "OK") | Out-Null }
})

$Btn2.Add_Click({
    $T = Select-Folder; if (-not $T) { return }
    $Ign = @("mods", "Saves", "SaveGames", "Templates", ".venv", "venv", ".godot", ".git", "node_modules")
    $Q = New-Object System.Collections.Generic.Queue[string]; $Q.Enqueue($T); $Dirs = New-Object System.Collections.Generic.List[System.IO.DirectoryInfo]
    while ($Q.Count -gt 0) { $c = $Q.Dequeue(); if (Test-IsSystemPath $c) { continue }; Set-Status "Сканирую: $c" 50; foreach ($s in (Get-ChildItem $c -Directory -Force -ErrorAction SilentlyContinue)) { if (-not (Test-IsSystemPath $s.FullName) -and ($Ign -notcontains $s.Name) -and -not $s.Attributes.HasFlag([System.IO.FileAttributes]::System) -and -not $s.Attributes.HasFlag([System.IO.FileAttributes]::ReparsePoint)) { $Dirs.Add($s); $Q.Enqueue($s.FullName) } } }
    $Junk = @('Temp', 'tmp', 'Cache', 'cache', '__pycache__', '.cache', 'CrashDumps')
    $List = @(foreach ($d in $Dirs) { if ($Junk -contains $d.Name) { [long]$b = (Get-ChildItem $d.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; if ($b -gt 0) { [PSCustomObject]@{ Col1=$d.Name; Col2="Папка кэша"; Col3=Format-Size $b; Col4=$d.FullName; Bytes=$b; IsAlert=$false } } } })
    Set-Status "Готов к работе." 0
    if ($List.Count -gt 0) { $Sel = @(Show-ModernSelector "ПАПКИ КЭША" ($List | Sort-Object Bytes -Descending)); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Set-Status "В Корзину: $($_.Col1)" 50; Send-ToRecycleBin $_.Col4 $true }; Set-Status "Готов к работе." 0; [System.Windows.Forms.MessageBox]::Show("Очищено: $($Sel.Count) шт.", "OK") | Out-Null } } else { [System.Windows.Forms.MessageBox]::Show("Чисто!", "OK") | Out-Null }
})

$Btn3.Add_Click({
    Set-Status "Сканирую Загрузки..." 30
    $List = @(Get-ChildItem "$env:USERPROFILE\Downloads" | ForEach-Object { [long]$b = if($_.PSIsContainer){(Get-ChildItem $_.FullName -Recurse -File -Force | Measure-Object Length -Sum).Sum}else{$_.Length}; [PSCustomObject]@{ Col1=$_.Name; Col2=if($_.PSIsContainer){"Папка"}else{"Файл"}; Col3=Format-Size $b; Col4=$_.FullName; Bytes=$b; IsAlert=$false } })
    Set-Status "Готов к работе." 0
    if ($List.Count -gt 0) { $Sel = @(Show-ModernSelector "ЗАГРУЗКИ" ($List | Sort-Object Bytes -Descending)); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Send-ToRecycleBin $_.Col4 ($_.Col2 -eq "Папка") }; [System.Windows.Forms.MessageBox]::Show("Готово!", "OK") | Out-Null } }
})

$Btn4.Add_Click({
    $T = Select-Folder; if (-not $T) { return }
    $Q = New-Object System.Collections.Generic.Queue[string]; $Q.Enqueue($T); $Big = New-Object System.Collections.Generic.List[PSObject]
    while ($Q.Count -gt 0) { $c = $Q.Dequeue(); if (Test-IsSystemPath $c) { continue }; Set-Status "Ищу >50 МБ: $c" 50; foreach ($f in (Get-ChildItem $c -File -Force)) { if (-not (Test-IsSystemFile $f) -and $f.Length -ge 50MB) { $Big.Add([PSCustomObject]@{ Col1=$f.Name; Col2=$f.LastWriteTime.ToString("yyyy-MM-dd"); Col3=Format-Size $f.Length; Col4=$f.FullName; Bytes=[long]$f.Length; IsAlert=$false }) } }; foreach ($d in (Get-ChildItem $c -Directory -Force -ErrorAction SilentlyContinue)) { if (-not (Test-IsSystemPath $d.FullName)) { $Q.Enqueue($d.FullName) } } }
    Set-Status "Готов к работе." 0; $Top = @($Big | Sort-Object Bytes -Descending | Select-Object -First 50)
    if ($Top.Count -gt 0) { $Sel = @(Show-ModernSelector "ТОП-50 ГИГАНТОВ" $Top); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Send-ToRecycleBin $_.Col4 }; [System.Windows.Forms.MessageBox]::Show("Готово!", "OK") | Out-Null } }
})

$Btn5.Add_Click({
    Set-Status "Читаю реестр программ..." 40
    $Reg = @("HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*")
    $List = @(Get-ItemProperty $Reg | Where-Object { $_.DisplayName } | ForEach-Object { $l = if($_.InstallLocation){$_.InstallLocation.Trim('"').Trim()}else{""}; $m = ($l -ne "" -and -not (Test-Path $l)); [PSCustomObject]@{ Col1=$_.DisplayName; Col2=if($m){"[!] ПУТЬ НЕ НАЙДЕН"}else{"OK"}; Col3="Реестр"; Col4=$_.PSPath; Bytes=[long]0; IsAlert=$m } })
    Set-Status "Готов к работе." 0
    $Sel = @(Show-ModernSelector "СПИСОК УСТАНОВЛЕННЫХ ПРОГРАММ" ($List | Sort-Object @{Expression="IsAlert";Descending=$true}, Col1))
    if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Remove-Item $_.Col4 -Recurse -Force; Write-Log "УДАЛЕНА ЗАПИСЬ: $($_.Col1)" }; [System.Windows.Forms.MessageBox]::Show("Удалено: $($Sel.Count) шт.", "OK") | Out-Null }
})

$Btn6.Add_Click({
    Set-Status "Сканирую кэш GPU и Windows..." 40
    $Dirs = @("$env:LOCALAPPDATA\D3DSCache", "$env:LOCALAPPDATA\NVIDIA\DXCache", "$env:LOCALAPPDATA\NVIDIA\GLCache", "$env:LOCALAPPDATA\NVIDIA Corporation\NV_Cache", "$env:LOCALAPPDATA\AMD\DxCache", "$env:LOCALAPPDATA\AMD\GLCache", "C:\Windows\SoftwareDistribution\Download")
    $List = @(foreach ($d in $Dirs) { if (Test-Path $d) { Get-ChildItem $d -Recurse -File -Force | ForEach-Object { [PSCustomObject]@{ Col1=$_.Name; Col2=(Split-Path $d -Leaf); Col3=Format-Size $_.Length; Col4=$_.FullName; Bytes=[long]$_.Length; IsAlert=$false } } } })
    Set-Status "Готов к работе." 0
    if ($List.Count -gt 0) { $Sel = @(Show-ModernSelector "КЭШ ВИДЕОКАРТЫ И ОБНОВЛЕНИЙ" ($List | Sort-Object Bytes -Descending)); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Remove-Item $_.Col4 -Force }; [System.Windows.Forms.MessageBox]::Show("Очищено!", "OK") | Out-Null } }
})
$Btn7.Add_Click({
    $T = Select-Folder; if (-not $T) { return }
    $Q = New-Object System.Collections.Generic.Queue[string]; $Q.Enqueue($T); $Files = New-Object System.Collections.Generic.List[System.IO.FileInfo]
    while ($Q.Count -gt 0) { $c = $Q.Dequeue(); if (Test-IsSystemPath $c) { continue }; Set-Status "Собираю файлы: $c" 35; foreach ($f in (Get-ChildItem $c -File -Force)) { if (-not (Test-IsSystemFile $f) -and $f.Length -gt 50KB -and $f.Length -lt 2GB) { $Files.Add($f) } }; foreach ($d in (Get-ChildItem $c -Directory -Force -ErrorAction SilentlyContinue)) { if (-not (Test-IsSystemPath $d.FullName)) { $Q.Enqueue($d.FullName) } } }
    Set-Status "Сверяю хэши дубликатов..." 75
    $Dups = @(); foreach ($g in ($Files | Group-Object Length | Where-Object { $_.Count -gt 1 })) { $H = @{}; foreach ($fl in ($g.Group | Sort-Object CreationTime)) { Set-Status "Проверяю: $($fl.Name)" 80; $hash = (Get-FileHash $fl.FullName -Algorithm SHA256 -ErrorAction SilentlyContinue).Hash; if ($hash) { if ($H.ContainsKey($hash)) { $Dups += [PSCustomObject]@{ Col1=$fl.Name; Col2="Копия"; Col3=Format-Size $fl.Length; Col4=$fl.FullName; Bytes=[long]$fl.Length; IsAlert=$false } } else { $H[$hash] = $fl.FullName } } } }
    Set-Status "Готов к работе." 0
    if ($Dups.Count -gt 0) { $Sel = @(Show-ModernSelector "ДУБЛИКАТЫ" ($Dups | Sort-Object Bytes -Descending)); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Send-ToRecycleBin $_.Col4 }; [System.Windows.Forms.MessageBox]::Show("Готово!", "OK") | Out-Null } }
})

$Btn8.Add_Click({
    Set-Status "Анализ AppData..." 40
    $Reg = @("HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*")
    $Known = New-Object System.Collections.Generic.List[string]; Get-ItemProperty $Reg | Where-Object { $_.DisplayName } | ForEach-Object { $Known.Add($_.DisplayName.ToLower()); if ($_.Publisher) { $Known.Add($_.Publisher.ToLower()) } }
    $White = @("microsoft", "windows", "packages", "temp", "programs", "google", "yandex", "mozilla", "opera software", "telegram desktop", "discord", "steam", "valve", "nvidia", "nvidia corporation", "amd", "intel", "realtek", "crashdumps", "d3dscache", "connecteddevicesplatform", "comms", "elevateddiagnostics", "history", "inetcache", "publishers", "virtualstore", "squirreltemp", "cef", "webview2", "windows powershell", "visual studio", "vscode", "jetbrains", "colossal order", "jutsugames", "hangames", "eleon game studios", "two point studios", "frozen district", "iceflake studios", "untitled studio", "round 3 studios", "hovgaard games", "digital sun", "warnicke gamedesign", "tenacitygames", "pepepe gbr", "gse saves")
    $Tails = @(foreach ($z in @("$env:USERPROFILE\AppData\Local", "$env:USERPROFILE\AppData\LocalLow", "$env:USERPROFILE\AppData\Roaming")) { if (Test-Path $z) { foreach ($d in (Get-ChildItem $z -Directory -Force)) { $low = $d.Name.ToLower(); if ((Test-IsSystemPath $d.FullName) -or $low.Length -lt 3 -or $White -contains $low) { continue }; $nf = $low -replace '[^a-zа-я0-9]', ''; $ex = $false; foreach ($a in $Known) { $na = $a -replace '[^a-zа-я0-9]', ''; if ($na.Length -ge 3 -and $nf.Length -ge 3 -and ($na -like "*$nf*" -or $nf -like "*$na*")) { $ex = $true; break } }; if (-not $ex) { [long]$b = (Get-ChildItem $d.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; [PSCustomObject]@{ Col1=$d.Name; Col2=$d.LastWriteTime.ToString("yyyy-MM-dd"); Col3=Format-Size $b; Col4=$d.FullName; Bytes=$b; IsAlert=$false } } } } })
    Set-Status "Готов к работе." 0
    if ($Tails.Count -gt 0) { $Sel = @(Show-ModernSelector "ПАПКИ В APPDATA" ($Tails | Sort-Object Bytes -Descending)); if ($Sel.Count -gt 0) { $Sel | ForEach-Object { Send-ToRecycleBin $_.Col4 $true }; [System.Windows.Forms.MessageBox]::Show("Готово!", "OK") | Out-Null } }
})

$Btn9.Add_Click({ if ([System.Windows.Forms.MessageBox]::Show("Очистить Корзину Windows?", "Корзина", "YesNo", "Question") -eq "Yes") { Clear-RecycleBin -Force -ErrorAction SilentlyContinue; Write-Log "ОЧИЩЕНА КОРЗИНА WINDOWS"; [System.Windows.Forms.MessageBox]::Show("Корзина очищена!", "Готово") | Out-Null } })

$Btn10.Add_Click({ if (Test-Path $LogFile) { Start-Process notepad.exe $LogFile } })

$Btn11.Add_Click({
    Set-Status "Сканирую кэш браузеров..." 30
    $Caches = @(
        @{ Name="Yandex Browser (Cache)"; Path="$env:LOCALAPPDATA\Yandex\YandexBrowser\User Data\Default\Cache" },
        @{ Name="Yandex Browser (Code Cache)"; Path="$env:LOCALAPPDATA\Yandex\YandexBrowser\User Data\Default\Code Cache" },
        @{ Name="Google Chrome (Cache)"; Path="$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache" },
        @{ Name="Opera Stable (Cache)"; Path="$env:LOCALAPPDATA\Opera Software\Opera Stable\Cache" },
        @{ Name="Microsoft Edge (Cache)"; Path="$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache" }
    )
    if (Test-Path "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles") { Get-ChildItem "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles" -Directory | ForEach-Object { $Caches += @{ Name="Firefox ($($_.Name))"; Path="$($_.FullName)\cache2" } } }
    $List = @(foreach ($bc in $Caches) { if (Test-Path $bc.Path) { [long]$b = (Get-ChildItem $bc.Path -Recurse -File -Force | Measure-Object Length -Sum).Sum; if ($b -gt 0) { [PSCustomObject]@{ Col1=$bc.Name; Col2="Кэш (Пароли целы)"; Col3=Format-Size $b; Col4=$bc.Path; Bytes=$b; IsAlert=$false } } } })
    Set-Status "Готов к работе." 0
    if ($List.Count -gt 0) {
        $Sel = @(Show-ModernSelector "КЭШ БРАУЗЕРОВ: Выберите, что очистить" ($List | Sort-Object Bytes -Descending))
        if ($Sel.Count -gt 0) {
            [long]$db = 0
            for ($i = 0; $i -lt $Sel.Count; $i++) { Set-Status "Очищаю: $($Sel[$i].Col1)..." 60; Get-ChildItem $Sel[$i].Col4 -Recurse -File -Force | ForEach-Object { $sz=$_.Length; Remove-Item $_.FullName -Force; if(-not (Test-Path $_.FullName)){$db+=$sz} } }
            Set-Status "Готов к работе." 0; Write-Log "КЭШ БРАУЗЕРОВ: $(Format-Size $db)"; [System.Windows.Forms.MessageBox]::Show("Очищено: $(Format-Size $db)", "Готово") | Out-Null
        }
    } else { [System.Windows.Forms.MessageBox]::Show("Кэш браузеров чист!", "OK") | Out-Null }
})

$Btn12.Add_Click({
    Set-Status "Собираю список процессов в ОЗУ..." 40
    $Prot = @("System", "Idle", "smss", "csrss", "wininit", "services", "lsass", "svchost", "explorer", "dwm", "winlogon", "fontdrvhost", "MsMpEng", "SecurityHealthService", "powershell", "pwsh", "conhost", "audiodg", "taskmgr", "Registry", "Memory Compression")
    $List = @(Get-Process | Where-Object { ($Prot -notcontains $_.ProcessName) -and ($_.WorkingSet64 -gt 15MB) } | ForEach-Object {
        $t = if ($_.MainWindowTitle) { "Окно: $($_.MainWindowTitle)" } else { "Фоновый процесс" }
        $path = if ($_.Path) { $_.Path } else { "PID: $($_.Id)" }
        [PSCustomObject]@{ Col1 = "$($_.ProcessName) (PID: $($_.Id))"; Col2 = $t; Col3 = Format-Size $_.WorkingSet64; Col4 = $path; Bytes = [long]$_.WorkingSet64; Pid = $_.Id; IsAlert = ($_.WorkingSet64 -gt 300MB) }
    })
    Set-Status "Готов к работе." 0
    if ($List.Count -gt 0) {
        $Sel = @(Show-ModernSelector "ДИСПЕТЧЕР ПРОЦЕССОВ (ОЗУ): Выберите, кого закрыть" ($List | Sort-Object Bytes -Descending) "Процесс" "Окно / Статус" "ОЗУ" "Путь")
        if ($Sel.Count -gt 0) {
            [long]$km = 0
            for ($i = 0; $i -lt $Sel.Count; $i++) { Set-Status "Завершаю ($($i+1)/$($Sel.Count)): $($Sel[$i].Col1)..." 70; Stop-Process -Id $Sel[$i].Pid -Force; $km += $Sel[$i].Bytes; Write-Log "ЗАВЕРШЕН ПРОЦЕСС: $($Sel[$i].Col1)" }
            Set-Status "Готов к работе." 0; [System.Windows.Forms.MessageBox]::Show("Завершено: $($Sel.Count) шт.`nОсвобождено ОЗУ: ~$(Format-Size $km)", "Готово") | Out-Null
        }
    } else { [System.Windows.Forms.MessageBox]::Show("Процессов тяжелее 15 МБ не найдено!", "Чисто") | Out-Null }
})

[void]$MainForm.ShowDialog()








