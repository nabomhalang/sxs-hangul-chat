# enter-send.ps1 — 소드 x 스태프 채팅을 게임 안에서 엔터로 보내기
#
# 켜 두면, 에뮬레이터(블루스택 · LDPlayer · MuMu) 창이 앞에 있을 때 엔터를 누르면
# 미리 지정한 게임의 「발송」 버튼을 대신 눌러 줘요.
#
# 안전장치
#   - 발송 버튼을 지정할 때 그 자리의 작은 그림(13x13 픽셀)을 저장해 두고,
#     엔터를 누를 때마다 같은 자리가 그 그림과 같을 때만 눌러요.
#     채팅창이 닫혀 있거나 다른 화면이면 아무것도 안 눌러요.
#   - 에뮬레이터 창 크기가 지정할 때와 다르면 안 눌러요(다시 지정).
#   - 엔터를 꾹 누르고 있어도 한 번만 눌러요.
#   - 엔터 키 자체는 그대로 게임에 전달돼요. (아래 「엔터를 게임에 보내지 않기」를 켜면 막아요)
#
# 저장하는 것: 같은 폴더의 enter-send.json (발송 버튼 위치와 그 자리 그림)
# 이 파일은 UTF-8(BOM 포함)로 저장해야 Windows PowerShell 5.1 에서 한글이 깨지지 않아요.

param(
    [switch]$NoWindow,       # 시험용: 창과 키보드 감시 없이 부품만 불러옴
    [string]$Snapshot = ''   # 시험용: 창을 띄우지 않고 그림 파일로만 그려 봄
)

if (-not $NoWindow -and -not $Snapshot -and [Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $PSCommandPath
    return
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Threading;

public static class SxsEnterSend {
    public class Spot { public double X; public double Y; public int W; public int H; public byte[] Patch; }

    public static readonly Dictionary<string, Spot> Spots = new Dictionary<string, Spot>();
    public static volatile bool Enabled = true;
    public static volatile bool SwallowEnter = false;
    public static int Sent = 0, Skipped = 0;
    public static volatile string LastNote = "";
    public const int Half = 6;            // 13x13 그림
    public static int DelayMs = 250;      // 엔터가 게임에 닿고 한글 마지막 글자가 들어갈 시간
    public static double Threshold = 28;  // 그림 차이(0~255) 허용치

    static readonly string[][] Emus = {
        new[] { "BlueStacks", "HD-Player" },
        new[] { "LDPlayer",   "dnplayer" },
        new[] { "MuMu",       "MuMuPlayer" },
        new[] { "MuMu",       "NemuPlayer" }
    };

    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)] struct KBDLLHOOKSTRUCT { public uint vkCode, scanCode, flags, time; public IntPtr extra; }
    delegate IntPtr HookProc(int code, IntPtr wParam, IntPtr lParam);

    [DllImport("user32.dll")] static extern IntPtr SetWindowsHookEx(int id, HookProc fn, IntPtr mod, uint thread);
    [DllImport("user32.dll")] static extern bool UnhookWindowsHookEx(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr h, int code, IntPtr w, IntPtr l);
    [DllImport("kernel32.dll")] static extern IntPtr GetModuleHandle(string name);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(POINT p);
    [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr h, uint flags);
    [DllImport("user32.dll")] static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();

    static IntPtr hook = IntPtr.Zero;
    static readonly HookProc proc = Callback;   // 가비지 컬렉터가 치우지 않게 붙잡아 둠
    static long lastTrigger = 0;
    static bool swallowUp = false;

    public static bool Installed { get { return hook != IntPtr.Zero; } }
    public static void Install() { if (hook == IntPtr.Zero) hook = SetWindowsHookEx(13, proc, GetModuleHandle(null), 0); }
    public static void Uninstall() { if (hook != IntPtr.Zero) { UnhookWindowsHookEx(hook); hook = IntPtr.Zero; } }

    static IntPtr Callback(int code, IntPtr w, IntPtr l) {
        try {
            if (code >= 0) {
                int msg = (int)w;
                KBDLLHOOKSTRUCT k = (KBDLLHOOKSTRUCT)Marshal.PtrToStructure(l, typeof(KBDLLHOOKSTRUCT));
                bool injected = (k.flags & 0x10) != 0;
                if (k.vkCode == 0x0D && !injected) {
                    if (msg == 0x0101 && swallowUp) { swallowUp = false; return (IntPtr)1; }
                    if (msg == 0x0100 && Enabled) {   // Alt+엔터(전체 화면)는 건드리지 않음
                        long now = Environment.TickCount;
                        if (now - lastTrigger > 400) {
                            IntPtr fg = GetForegroundWindow();
                            string emu = EmulatorOf(fg);
                            if (emu != null) {
                                lastTrigger = now;
                                if (SwallowEnter) {
                                    int x, y; string note;
                                    if (Ready(fg, emu, out x, out y, out note)) {
                                        swallowUp = true;
                                        ThreadPool.QueueUserWorkItem(delegate { Thread.Sleep(30); DoClick(x, y, note); });
                                        return (IntPtr)1;
                                    }
                                    Interlocked.Increment(ref Skipped); LastNote = note;
                                } else {
                                    ThreadPool.QueueUserWorkItem(delegate { Thread.Sleep(DelayMs); TrySend(fg, emu); });
                                }
                            }
                        }
                    }
                }
            }
        } catch (Exception e) { LastNote = "오류: " + e.Message; }
        return CallNextHookEx(hook, code, w, l);
    }

    static uint lastPid = 0; static string lastEmu = null;
    public static string EmulatorOf(IntPtr h) {
        if (h == IntPtr.Zero) return null;
        uint pid; GetWindowThreadProcessId(h, out pid);
        if (pid == lastPid) return lastEmu;
        string name = null;
        try { name = Process.GetProcessById((int)pid).ProcessName; } catch { }
        string emu = null;
        foreach (string[] e in Emus) if (string.Equals(e[1], name, StringComparison.OrdinalIgnoreCase)) emu = e[0];
        lastPid = pid; lastEmu = emu;
        return emu;
    }

    public static byte[] Capture(int cx, int cy) {
        int n = Half * 2 + 1;
        using (Bitmap bmp = new Bitmap(n, n, System.Drawing.Imaging.PixelFormat.Format24bppRgb))
        using (Graphics g = Graphics.FromImage(bmp)) {
            g.CopyFromScreen(cx - Half, cy - Half, 0, 0, new Size(n, n));
            byte[] data = new byte[n * n * 3]; int i = 0;
            for (int yy = 0; yy < n; yy++) for (int xx = 0; xx < n; xx++) {
                Color c = bmp.GetPixel(xx, yy); data[i++] = c.R; data[i++] = c.G; data[i++] = c.B;
            }
            return data;
        }
    }

    public static double Diff(byte[] a, byte[] b) {
        if (a == null || b == null || a.Length != b.Length) return 999;
        long s = 0; for (int i = 0; i < a.Length; i++) s += Math.Abs(a[i] - b[i]);
        return (double)s / a.Length;
    }

    public static bool Ready(IntPtr win, string emu, out int x, out int y, out string note) {
        x = 0; y = 0; note = "";
        Spot s;
        lock (Spots) { if (!Spots.TryGetValue(emu, out s)) { note = emu + " 발송 버튼을 아직 지정하지 않았어요"; return false; } }
        if (GetForegroundWindow() != win) { note = "게임 창이 앞에 없어서 안 눌렀어요"; return false; }
        RECT r; GetWindowRect(win, out r);
        int w = r.Right - r.Left, h = r.Bottom - r.Top;
        if (w != s.W || h != s.H) { note = "창 크기가 바뀌었어요. 발송 버튼을 다시 지정해 주세요"; return false; }
        x = r.Left + (int)Math.Round(s.X * w);
        y = r.Top + (int)Math.Round(s.Y * h);
        double d = Diff(Capture(x, y), s.Patch);
        if (d > Threshold) { note = string.Format("채팅창이 안 열려 있어서 안 눌렀어요 (차이 {0:0})", d); return false; }
        note = string.Format("보냈어요 (차이 {0:0})", d);
        return true;
    }

    public static void TrySend(IntPtr win, string emu) {
        try {
            int x, y; string note;
            if (Ready(win, emu, out x, out y, out note)) DoClick(x, y, note);
            else { Interlocked.Increment(ref Skipped); LastNote = note; }
        } catch (Exception e) { LastNote = "오류: " + e.Message; }
    }

    static void DoClick(int x, int y, string note) {
        POINT old; GetCursorPos(out old);
        SetCursorPos(x, y); Thread.Sleep(25);
        mouse_event(0x0002, 0, 0, 0, UIntPtr.Zero); Thread.Sleep(50);
        mouse_event(0x0004, 0, 0, 0, UIntPtr.Zero); Thread.Sleep(25);
        SetCursorPos(old.X, old.Y);
        Interlocked.Increment(ref Sent); LastNote = note;
    }

    // 지금 마우스가 올라가 있는 곳을 발송 버튼으로 저장. 성공하면 에뮬레이터 이름, 아니면 null 과 이유.
    public static string CalibrateAtCursor(out string error) {
        error = null;
        POINT p; GetCursorPos(out p);
        IntPtr top = GetAncestor(WindowFromPoint(p), 2);
        string emu = EmulatorOf(top);
        if (emu == null) { error = "마우스가 에뮬레이터 창 위에 있지 않았어요. 다시 해 주세요."; return null; }
        RECT r; GetWindowRect(top, out r);
        int w = r.Right - r.Left, h = r.Bottom - r.Top;
        if (w <= 0 || h <= 0) { error = "에뮬레이터 창 크기를 못 읽었어요."; return null; }
        Spot s = new Spot();
        s.X = (double)(p.X - r.Left) / w; s.Y = (double)(p.Y - r.Top) / h; s.W = w; s.H = h;
        s.Patch = Capture(p.X, p.Y);
        lock (Spots) Spots[emu] = s;
        return emu;
    }
}
"@

$SettingsPath = Join-Path $PSScriptRoot 'enter-send.json'

function Import-Spots([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return }
    try {
        $json = Get-Content -Raw -LiteralPath $path | ConvertFrom-Json
        foreach ($p in $json.PSObject.Properties) {
            $s = New-Object 'SxsEnterSend+Spot'
            $s.X = [double]$p.Value.X; $s.Y = [double]$p.Value.Y
            $s.W = [int]$p.Value.W;    $s.H = [int]$p.Value.H
            $s.Patch = [Convert]::FromBase64String([string]$p.Value.Patch)
            [SxsEnterSend]::Spots[$p.Name] = $s
        }
    } catch { }
}

function Export-Spots([string]$path) {
    $o = [ordered]@{}
    foreach ($k in [SxsEnterSend]::Spots.Keys) {
        $s = [SxsEnterSend]::Spots[$k]
        $o[$k] = [ordered]@{ X = [math]::Round($s.X, 5); Y = [math]::Round($s.Y, 5); W = $s.W; H = $s.H; Patch = [Convert]::ToBase64String($s.Patch) }
    }
    $o | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $path -Encoding UTF8
}

if ($NoWindow) { return }

[void][SxsEnterSend]::SetProcessDPIAware()
Import-Spots $SettingsPath

# ---------- 창 ----------
$form = New-Object System.Windows.Forms.Form
$form.Text = '소드 x 스태프 · 엔터로 채팅 보내기'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
$form.AutoScaleMode = 'Dpi'
$form.ClientSize = New-Object System.Drawing.Size(430, 272)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Malgun Gothic', 9)

$help = New-Object System.Windows.Forms.Label
$help.Location = New-Object System.Drawing.Point(12, 10)
$help.Size = New-Object System.Drawing.Size(406, 100)
$help.Text = "처음 한 번만:`r`n 1. 게임에서 채팅창을 열고 입력칸에 아무 글자나 써 둬요.`r`n 2. 아래 [발송 버튼 지정]을 누르고 3초 안에 게임의 발송 버튼 위에 마우스를 올려 둬요.`r`n이제 게임 채팅에서 엔터를 누르면 보내져요. 이 창은 내려 둬도 돼요."
$form.Controls.Add($help)

$enabled = New-Object System.Windows.Forms.CheckBox
$enabled.Text = '켜기'
$enabled.Checked = $true
$enabled.Location = New-Object System.Drawing.Point(12, 118)
$enabled.Width = 80
$form.Controls.Add($enabled)

$calib = New-Object System.Windows.Forms.Button
$calib.Text = '발송 버튼 지정'
$calib.Location = New-Object System.Drawing.Point(298, 114)
$calib.Width = 120
$form.Controls.Add($calib)

$swallow = New-Object System.Windows.Forms.CheckBox
$swallow.Text = '엔터를 게임에 보내지 않기 (엔터를 치면 글이 지워질 때만)'
$swallow.Location = New-Object System.Drawing.Point(12, 146)
$swallow.Width = 406
$form.Controls.Add($swallow)

$saved = New-Object System.Windows.Forms.Label
$saved.Location = New-Object System.Drawing.Point(12, 178)
$saved.Size = New-Object System.Drawing.Size(406, 36)
$form.Controls.Add($saved)

$status = New-Object System.Windows.Forms.Label
$status.Location = New-Object System.Drawing.Point(12, 218)
$status.Size = New-Object System.Drawing.Size(406, 44)
$status.ForeColor = [System.Drawing.Color]::DimGray
$form.Controls.Add($status)

function Update-Saved {
    $names = @([SxsEnterSend]::Spots.Keys)
    if ($names.Count -eq 0) { $saved.Text = '지정한 발송 버튼: 없음' }
    else { $saved.Text = '지정한 발송 버튼: ' + ($names -join ', ') }
}
Update-Saved

$script:CountDown = 0
$calibTimer = New-Object System.Windows.Forms.Timer
$calibTimer.Interval = 1000
$calibTimer.Add_Tick({
    $script:CountDown--
    if ($script:CountDown -gt 0) { $status.Text = "게임의 발송 버튼 위에 마우스를 올려 두세요... $($script:CountDown)"; return }
    $calibTimer.Stop()
    $err = $null
    $emu = [SxsEnterSend]::CalibrateAtCursor([ref]$err)
    if ($emu) {
        Export-Spots $SettingsPath
        Update-Saved
        $status.Text = "$emu 발송 버튼을 저장했어요. 이제 게임 채팅에서 엔터를 눌러 보세요."
    } else {
        $status.Text = $err
    }
})
$calib.Add_Click({
    $script:CountDown = 4
    $status.Text = '3초 안에 게임의 발송 버튼 위에 마우스를 올려 두세요.'
    $calibTimer.Start()
})

$enabled.Add_CheckedChanged({ [SxsEnterSend]::Enabled = $enabled.Checked })
$swallow.Add_CheckedChanged({ [SxsEnterSend]::SwallowEnter = $swallow.Checked })

$uiTimer = New-Object System.Windows.Forms.Timer
$uiTimer.Interval = 400
$uiTimer.Add_Tick({
    if ($script:CountDown -gt 0) { return }
    $note = [SxsEnterSend]::LastNote
    $line = "보낸 횟수 $([SxsEnterSend]::Sent) · 안 누른 횟수 $([SxsEnterSend]::Skipped)"
    if ($note) { $line += "`r`n마지막: $note" }
    $status.Text = $line
})

$form.Add_Shown({
    [SxsEnterSend]::Install()
    if (-not [SxsEnterSend]::Installed) { $status.Text = '키보드 감시를 시작하지 못했어요.' }
    $uiTimer.Start()
})
$form.Add_FormClosed({ [SxsEnterSend]::Uninstall() })

if ($Snapshot) {
    $status.Text = "보낸 횟수 0 · 안 누른 횟수 0`r`n마지막: 채팅창이 안 열려 있어서 안 눌렀어요 (차이 74)"
    $bmp = New-Object System.Drawing.Bitmap($form.Width, $form.Height)
    $form.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
    $bmp.Save($Snapshot, [System.Drawing.Imaging.ImageFormat]::Png)
    $form.Dispose()
    return
}

[void]$form.ShowDialog()
