# sxs-hangul-chat.ps1 — 소드 x 스태프 한글 채팅 도우미
#
# 에뮬레이터(특히 블루스택)에서 한글이 「ㅎㅏㄴㄱㅡㄹ」처럼 풀려서 써질 때 쓰는 우회 도구입니다.
# 윈도우 입력창에서 한글을 조합한 뒤 게임 채팅칸에 붙여 넣고(Ctrl+V), 저장해 둔 발송 버튼까지 누릅니다.
#
# 이 파일은 UTF-8(BOM 포함)로 저장해야 Windows PowerShell 5.1 에서 한글이 깨지지 않습니다.
# 설치하는 것은 없고, 이 폴더의 settings.json 에 발송 버튼 위치만 저장합니다.

if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $PSCommandPath
    return
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class SxsChatWin {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
}
"@

# 에뮬레이터 창을 가진 프로세스 이름
$Emulators = @(
    @{ Name = 'BlueStacks'; Procs = @('HD-Player') },
    @{ Name = 'LDPlayer';   Procs = @('dnplayer') },
    @{ Name = 'MuMu';       Procs = @('MuMuPlayer', 'NemuPlayer') }
)

# 발송 버튼 위치 = 에뮬레이터 창 안의 비율(0~1). 에뮬레이터마다 따로 저장합니다.
$SettingsPath = Join-Path $PSScriptRoot 'settings.json'
$Settings = @{}
if (Test-Path -LiteralPath $SettingsPath) {
    try {
        $json = Get-Content -Raw -LiteralPath $SettingsPath | ConvertFrom-Json
        foreach ($p in $json.PSObject.Properties) {
            $Settings[$p.Name] = @{ X = [double]$p.Value.X; Y = [double]$p.Value.Y }
        }
    } catch {
        $Settings = @{}
    }
}

function Save-Settings {
    $Settings | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $SettingsPath -Encoding UTF8
}

function Get-Targets {
    $list = @()
    foreach ($emu in $Emulators) {
        foreach ($pn in $emu.Procs) {
            foreach ($proc in @(Get-Process -Name $pn -ErrorAction SilentlyContinue)) {
                if ($proc.MainWindowHandle -eq [IntPtr]::Zero) { continue }
                $list += [pscustomobject]@{
                    Label  = '{0} - {1}' -f $emu.Name, $proc.MainWindowTitle
                    Key    = $emu.Name
                    Handle = $proc.MainWindowHandle
                }
            }
        }
    }
    return ,$list
}

function Get-WindowRect([IntPtr]$handle) {
    $r = New-Object SxsChatWin+RECT
    [void][SxsChatWin]::GetWindowRect($handle, [ref]$r)
    return $r
}

function Invoke-Click([int]$x, [int]$y) {
    $old = [System.Windows.Forms.Cursor]::Position
    [void][SxsChatWin]::SetCursorPos($x, $y)
    Start-Sleep -Milliseconds 30
    [SxsChatWin]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)   # 왼쪽 버튼 누름
    Start-Sleep -Milliseconds 60
    [SxsChatWin]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)   # 왼쪽 버튼 뗌
    Start-Sleep -Milliseconds 30
    [void][SxsChatWin]::SetCursorPos($old.X, $old.Y)
}

# ---------- 창 ----------
$form = New-Object System.Windows.Forms.Form
$form.Text = '소드 x 스태프 한글 채팅'
$form.TopMost = $true
$form.FormBorderStyle = 'FixedToolWindow'
$form.ClientSize = New-Object System.Drawing.Size(460, 160)
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(40, 40)
$font = New-Object System.Drawing.Font('Malgun Gothic', 9)
$form.Font = $font

$combo = New-Object System.Windows.Forms.ComboBox
$combo.DropDownStyle = 'DropDownList'
$combo.Location = New-Object System.Drawing.Point(10, 10)
$combo.Width = 340
$form.Controls.Add($combo)

$refresh = New-Object System.Windows.Forms.Button
$refresh.Text = '새로고침'
$refresh.Location = New-Object System.Drawing.Point(360, 9)
$refresh.Width = 90
$form.Controls.Add($refresh)

$box = New-Object System.Windows.Forms.TextBox
$box.Location = New-Object System.Drawing.Point(10, 42)
$box.Width = 440
$box.Font = New-Object System.Drawing.Font('Malgun Gothic', 12)
$box.ImeMode = 'Hangul'
$form.Controls.Add($box)

$autoSend = New-Object System.Windows.Forms.CheckBox
$autoSend.Text = '엔터로 바로 보내기'
$autoSend.Location = New-Object System.Drawing.Point(10, 82)
$autoSend.Width = 200
$form.Controls.Add($autoSend)

$calib = New-Object System.Windows.Forms.Button
$calib.Text = '발송 버튼 지정'
$calib.Location = New-Object System.Drawing.Point(330, 78)
$calib.Width = 120
$form.Controls.Add($calib)

$status = New-Object System.Windows.Forms.Label
$status.Location = New-Object System.Drawing.Point(10, 112)
$status.Width = 440
$status.Height = 40
$status.Text = ''
$form.Controls.Add($status)

$script:Targets = @()

function Get-SelectedTarget {
    $i = $combo.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:Targets.Count) { return $null }
    $t = $script:Targets[$i]
    if (-not [SxsChatWin]::IsWindow($t.Handle)) { return $null }
    return $t
}

function Update-Targets {
    $script:Targets = Get-Targets
    $combo.Items.Clear()
    foreach ($t in $script:Targets) { [void]$combo.Items.Add($t.Label) }
    if ($combo.Items.Count -gt 0) {
        $combo.SelectedIndex = 0
        $status.Text = '게임 채팅칸을 한 번 누른 뒤, 여기에 쓰고 엔터를 누르세요.'
    } else {
        $status.Text = '켜진 에뮬레이터를 못 찾았어요. 켜고 나서 새로고침을 누르세요.'
    }
}

function Send-Chat {
    $text = $box.Text.Trim()
    if (-not $text) { return }

    $t = Get-SelectedTarget
    if (-not $t) { $status.Text = '에뮬레이터 창을 못 찾았어요. 새로고침을 누르세요.'; return }

    $send = $autoSend.Checked
    $spot = $Settings[$t.Key]
    if ($send -and -not $spot) { $status.Text = "먼저 '발송 버튼 지정'을 해 주세요."; return }

    Set-Clipboard -Value $text
    if ([SxsChatWin]::IsIconic($t.Handle)) { [void][SxsChatWin]::ShowWindow($t.Handle, 9) }
    [void][SxsChatWin]::SetForegroundWindow($t.Handle)
    Start-Sleep -Milliseconds 300
    [System.Windows.Forms.SendKeys]::SendWait('^v')

    if ($send) {
        Start-Sleep -Milliseconds 300
        $r = Get-WindowRect $t.Handle
        $x = [int]($r.Left + $spot.X * ($r.Right - $r.Left))
        $y = [int]($r.Top + $spot.Y * ($r.Bottom - $r.Top))
        if ($form.Bounds.Contains($x, $y)) {
            $status.Text = '이 창이 발송 버튼을 가려요. 창을 옮긴 뒤 게임에서 직접 발송을 누르세요.'
        } else {
            Invoke-Click $x $y
            $status.Text = '보냈어요.'
        }
    } else {
        $status.Text = '붙여 넣었어요. 게임에서 발송을 누르세요.'
    }

    $box.Clear()
    Start-Sleep -Milliseconds 150
    [void][SxsChatWin]::SetForegroundWindow($form.Handle)
    [void]$box.Focus()
}

# 발송 버튼 지정: 몇 초 뒤 마우스가 있는 곳을 저장
$script:CountDown = 0
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({
    $script:CountDown--
    if ($script:CountDown -gt 0) {
        $status.Text = "게임의 발송 버튼 위에 마우스를 올려 두세요... $($script:CountDown)"
        return
    }
    $timer.Stop()

    $t = Get-SelectedTarget
    if (-not $t) { $status.Text = '에뮬레이터 창을 못 찾았어요. 새로고침을 누르세요.'; return }

    $pos = [System.Windows.Forms.Cursor]::Position
    $r = Get-WindowRect $t.Handle
    $w = $r.Right - $r.Left
    $h = $r.Bottom - $r.Top
    if ($w -le 0 -or $h -le 0) { $status.Text = '에뮬레이터 창 크기를 못 읽었어요.'; return }
    if ($form.Bounds.Contains($pos)) { $status.Text = '마우스가 이 창 위에 있었어요. 다시 해 주세요.'; return }

    $fx = ($pos.X - $r.Left) / $w
    $fy = ($pos.Y - $r.Top) / $h
    if ($fx -lt 0 -or $fx -gt 1 -or $fy -lt 0 -or $fy -gt 1) {
        $status.Text = '마우스가 에뮬레이터 창 밖에 있었어요. 다시 해 주세요.'
        return
    }

    $Settings[$t.Key] = @{ X = [math]::Round($fx, 4); Y = [math]::Round($fy, 4) }
    Save-Settings
    $autoSend.Checked = $true
    $status.Text = '발송 버튼 위치를 저장했어요. 이제 엔터로 보내져요.'
})

$calib.Add_Click({
    if (-not (Get-SelectedTarget)) { $status.Text = '에뮬레이터 창을 못 찾았어요. 새로고침을 누르세요.'; return }
    $script:CountDown = 4
    $status.Text = '3초 안에 게임의 발송 버튼 위에 마우스를 올려 두세요.'
    $timer.Start()
})

$refresh.Add_Click({ Update-Targets })

$combo.Add_SelectedIndexChanged({
    $t = Get-SelectedTarget
    $autoSend.Checked = [bool]($t -and $Settings.ContainsKey($t.Key))
})

# 엔터는 KeyPress(문자 13)로 받습니다. 한글 입력기는 조합 중인 마지막 글자를 먼저 넘기고
# 그다음에 엔터 문자를 넘기므로, 이 시점엔 마지막 글자까지 입력창에 들어가 있습니다.
$box.Add_KeyPress({
    param($sender, $e)
    if ($e.KeyChar -eq [char]13) {
        $e.Handled = $true
        [void]$form.BeginInvoke([Action]{ Send-Chat })
    }
})

$form.Add_Shown({
    Update-Targets
    [void]$box.Focus()
})

[void]$form.ShowDialog()
