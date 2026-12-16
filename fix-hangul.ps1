# fix-hangul.ps1 — 에뮬레이터(블루스택 등) 게임 채팅에서 한글이 「ㅎㅏㄴㄱㅡㄹ」처럼 풀려서 써질 때 고치기
#
# 하는 일 (하나씩 물어보고 해요)
#   1. 지금 상태 보여 주기: 윈도우 한국어 입력기 목록, 「이전 버전 입력기」 스위치, 블루스택 키 설정 파일
#   2. Microsoft 한국어 입력기를 「이전 버전」으로 바꾸기
#      = 설정 > 시간 및 언어 > 언어 > 한국어 > Microsoft 입력기 > 호환성 > 「이전 버전의 Microsoft IME 사용」 켜기
#      윈도우 msctf.dll 이 읽는 값: HKCU\Software\Microsoft\Input\TSF\Tsf3Override\{A028AE76-...}\NoTsf3Override5 = 1
#   3. 블루스택에서 직접 바꾼 게임 키 설정을 기본값으로 되돌리기 (원래 파일은 backup 폴더로 옮겨 둠)
#
# 되돌리기: undo-fix-hangul.bat (또는 -Undo)
# 보기만:   -Check
#
# 이 파일은 UTF-8(BOM 포함)로 저장해야 Windows PowerShell 5.1 에서 한글이 깨지지 않아요.

param(
    [switch]$Check,
    [switch]$Undo,
    # 아래 셋은 시험용으로만 바꿔요.
    [string]$ImeKeyRoot = 'HKCU:\Software\Microsoft\Input\TSF\Tsf3Override',
    [string]$BlueStacksRoot = (Join-Path $env:ProgramData 'BlueStacks_nxt'),
    [string]$BackupRoot = (Join-Path $PSScriptRoot 'backup')
)

$ErrorActionPreference = 'Stop'

$KoreanImeId  = '{A028AE76-01B1-46C2-99C4-ACD9858AE02F}'   # Microsoft 한국어 입력기
$OldHangulId  = '{A1E2B86B-924A-4D43-80F6-8A820DF7190F}'   # Microsoft 옛한글 입력기
$OldImeValue  = 'NoTsf3Override5'                            # 한국어 입력기의 「이전 버전 사용」 값
$ImeKey       = Join-Path $ImeKeyRoot $KoreanImeId
$KeymapDir    = Join-Path $BlueStacksRoot 'Engine\UserData\InputMapper\UserFiles'
$KeymapBackup = Join-Path $BackupRoot 'bluestacks-keymap'
$KnownApps    = @{ 'com.zjcs.android.kr' = '소드 x 스태프' }

function Get-AppLabel([string]$package) {
    if ($KnownApps.ContainsKey($package)) { return "$package ($($KnownApps[$package]))" }
    return $package
}

function Say([string]$text, [string]$color = 'Gray') { Write-Host $text -ForegroundColor $color }

function Ask([string]$question) {
    while ($true) {
        $a = ([string](Read-Host "$question (Y/N)")).Trim().ToUpper()
        if ($a -eq 'Y') { return $true }
        if ($a -eq 'N') { return $false }
    }
}

function Test-OldImeOn {
    if (-not (Test-Path -LiteralPath $ImeKey)) { return $false }
    $p = Get-ItemProperty -LiteralPath $ImeKey -ErrorAction SilentlyContinue
    return [bool]($p -and ($p.PSObject.Properties.Name -contains $OldImeValue) -and ($p.$OldImeValue -eq 1))
}

function Get-KoreanInputMethods {
    $list = @()
    $key = 'HKCU:\Control Panel\International\User Profile\ko'
    if (-not (Test-Path -LiteralPath $key)) { return ,$list }
    $names = (Get-ItemProperty -LiteralPath $key).PSObject.Properties.Name | Where-Object { $_ -like '0412:*' }
    foreach ($n in $names) {
        $m = [regex]::Match($n, '^0412:(\{[0-9A-Fa-f-]+\})(\{[0-9A-Fa-f-]+\})$')
        if (-not $m.Success) {
            $list += [pscustomobject]@{ Id = $n.Substring(5); Name = '키보드 배열 ' + $n.Substring(5); Kind = 'layout' }
            continue
        }
        $clsid = $m.Groups[1].Value
        $desc = $null
        $tip = "HKLM:\SOFTWARE\Microsoft\CTF\TIP\$clsid\LanguageProfile\0x00000412\$($m.Groups[2].Value)"
        if (Test-Path -LiteralPath $tip) { $desc = (Get-ItemProperty -LiteralPath $tip -ErrorAction SilentlyContinue).Description }
        if (-not $desc) { $desc = $clsid }
        $kind = 'other'
        if ($clsid -ieq $KoreanImeId) { $kind = 'microsoft' }
        elseif ($clsid -ieq $OldHangulId) { $kind = 'oldhangul' }
        $list += [pscustomobject]@{ Id = $clsid; Name = $desc; Kind = $kind }
    }
    return ,$list
}

function Get-Keymaps {
    if (-not (Test-Path -LiteralPath $KeymapDir)) { return ,@() }
    return ,@(Get-ChildItem -LiteralPath $KeymapDir -Filter '*.cfg' -File | Sort-Object LastWriteTime -Descending)
}

function Test-BlueStacksRunning { return [bool](Get-Process -Name 'HD-Player' -ErrorAction SilentlyContinue) }

function Wait-BlueStacksClosed {
    while (Test-BlueStacksRunning) {
        Say '블루스택이 켜져 있어요. 블루스택을 완전히 끈 뒤 엔터를 누르세요. (건너뛰려면 N)' Yellow
        $a = ([string](Read-Host)).Trim().ToUpper()
        if ($a -eq 'N') { return $false }
    }
    return $true
}

# ---------------- 지금 상태 ----------------
Say ''
Say '소드 x 스태프 한글 채팅 고치기' White
Say '──────────────────────────────'

try {
    $os = Get-CimInstance Win32_OperatingSystem
    Say ("윈도우: {0} (빌드 {1})" -f $os.Caption, $os.BuildNumber)
} catch { }

$imes = Get-KoreanInputMethods
Say ''
Say '한국어 입력 방법:'
if ($imes.Count -eq 0) { Say '  (없음) 설정 > 시간 및 언어 > 언어에서 한국어를 추가해 주세요.' Yellow }
foreach ($i in $imes) {
    switch ($i.Kind) {
        'microsoft' { Say "  - $($i.Name)  (Microsoft 한국어 입력기)" }
        'oldhangul' { Say "  - $($i.Name)  (옛한글 입력기 · 평소엔 안 써요)" }
        'layout'    { Say "  - $($i.Name)" }
        default     { Say "  - $($i.Name)  ← Microsoft 것이 아닌 입력기예요" Yellow }
    }
}
$others = @($imes | Where-Object { $_.Kind -eq 'other' })
if (-not ($imes | Where-Object { $_.Kind -eq 'microsoft' })) {
    Say '  Microsoft 한국어 입력기가 목록에 없어요. 설정 > 시간 및 언어 > 언어 > 한국어 > 언어 옵션에서 추가해 주세요.' Yellow
}
if ($others.Count -gt 0) {
    Say '  한컴 입력기 같은 다른 입력기는 한글이 자모로 풀리는 원인으로 알려져 있어요.' Yellow
    Say '  작업 표시줄 「가/A」를 눌러 Microsoft 입력기를 고르거나, 다른 입력기를 지워 보세요.' Yellow
}

$oldOn = Test-OldImeOn
Say ''
Say ('「이전 버전 입력기」 스위치: ' + $(if ($oldOn) { '켜짐' } else { '꺼짐 (새 입력기 사용 중)' }))

$bsFound = Test-Path -LiteralPath $BlueStacksRoot
$maps = Get-Keymaps
Say ''
if ($bsFound) {
    Say ('블루스택: 설치됨' + $(if (Test-BlueStacksRunning) { ' · 지금 켜져 있음' } else { '' }))
    if ($maps.Count -gt 0) {
        Say '  직접 바꾼 키 설정이 있는 앱:'
        foreach ($f in $maps) { Say ("    {0}  (바꾼 날 {1:yyyy-MM-dd HH:mm})" -f (Get-AppLabel $f.BaseName), $f.LastWriteTime) }
    } else {
        Say '  직접 바꾼 키 설정 파일은 없어요.'
    }
} else {
    Say '블루스택 5 설치 폴더를 못 찾았어요. (다른 에뮬레이터라면 2번 단계만 해당돼요)'
}

if ($Check) { return }

# ---------------- 되돌리기 ----------------
if ($Undo) {
    Say ''
    if ($oldOn) {
        Remove-ItemProperty -LiteralPath $ImeKey -Name $OldImeValue
        Say '한국어 입력기를 새 버전으로 되돌렸어요.' Green
    } else {
        Say '한국어 입력기는 이미 새 버전이에요.'
    }

    $sets = @()
    if (Test-Path -LiteralPath $KeymapBackup) {
        $sets = @(Get-ChildItem -LiteralPath $KeymapBackup -Directory | Sort-Object Name -Descending)
    }
    if ($sets.Count -gt 0) {
        $last = $sets[0]
        $files = @(Get-ChildItem -LiteralPath $last.FullName -Filter '*.cfg' -File)
        if ($files.Count -gt 0 -and (Wait-BlueStacksClosed)) {
            if (-not (Test-Path -LiteralPath $KeymapDir)) { New-Item -ItemType Directory -Path $KeymapDir -Force | Out-Null }
            foreach ($f in $files) {
                $dest = Join-Path $KeymapDir $f.Name
                if (Test-Path -LiteralPath $dest) {
                    Say "  $($f.BaseName): 새 키 설정 파일이 있어서 건너뛰어요. (보관본: $($f.FullName))" Yellow
                    continue
                }
                Move-Item -LiteralPath $f.FullName -Destination $dest
                Say "  $($f.BaseName): 블루스택 키 설정을 되돌렸어요." Green
            }
            if (-not (Get-ChildItem -LiteralPath $last.FullName -Force)) { Remove-Item -LiteralPath $last.FullName }
        }
    } else {
        Say '되돌릴 블루스택 키 설정 보관본은 없어요.'
    }
    Say ''
    Say 'PC를 다시 시작하면 적용돼요.' White
    return
}

# ---------------- 고치기 ----------------
$imeChanged = $false
Say ''
Say '[1/2] 한국어 입력기를 「이전 버전」으로 바꾸기' White
Say '      블루스택 · 게임 채팅에서 한글이 자모로 풀릴 때 가장 많이 통하는 방법이에요.'
if ($oldOn) {
    Say '      이미 켜져 있어요.'
} elseif (Ask '      바꿀까요?') {
    if (-not (Test-Path -LiteralPath $ImeKey)) { New-Item -Path $ImeKey -Force | Out-Null }
    New-ItemProperty -LiteralPath $ImeKey -Name $OldImeValue -PropertyType DWord -Value 1 -Force | Out-Null
    if (Test-OldImeOn) { Say '      바꿨어요.' Green; $imeChanged = $true }
    else { Say '      바꾸지 못했어요. 설정 앱에서 직접 켜 주세요.' Red }
}

Say ''
Say '[2/2] 블루스택에서 직접 바꾼 키 설정을 기본값으로 되돌리기' White
if (-not $bsFound) {
    Say '      블루스택 5가 없어서 건너뛰어요.'
} elseif ($maps.Count -eq 0) {
    Say '      직접 바꾼 키 설정이 없어서 건너뛰어요.'
} else {
    Say '      엔터 같은 키를 게임 조작에 걸어 둔 뒤로 채팅이 이상해졌다면 되돌려 보세요.'
    Say '      원래 파일은 backup 폴더로 옮겨 두니 undo-fix-hangul.bat 으로 되살릴 수 있어요.'
    for ($i = 0; $i -lt $maps.Count; $i++) {
        Say ("      {0}. {1}  (바꾼 날 {2:yyyy-MM-dd HH:mm})" -f ($i + 1), (Get-AppLabel $maps[$i].BaseName), $maps[$i].LastWriteTime)
    }
    $pick = [string](Read-Host '      되돌릴 번호 (여러 개는 쉼표로 · 모두 A · 건너뛰려면 그냥 엔터)')
    $chosen = @()
    if ($pick.Trim().ToUpper() -eq 'A') { $chosen = $maps }
    else {
        foreach ($t in ($pick -split '[,\s]+' | Where-Object { $_ })) {
            $n = 0
            if ([int]::TryParse($t, [ref]$n) -and $n -ge 1 -and $n -le $maps.Count) { $chosen += $maps[$n - 1] }
        }
    }
    $chosen = @($chosen | Select-Object -Unique)
    if ($chosen.Count -gt 0 -and (Wait-BlueStacksClosed)) {
        $dir = Join-Path $KeymapBackup (Get-Date -Format 'yyyyMMdd-HHmmss')
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        foreach ($f in $chosen) {
            Move-Item -LiteralPath $f.FullName -Destination (Join-Path $dir $f.Name)
            Say "      $(Get-AppLabel $f.BaseName): 기본 키 설정으로 되돌렸어요." Green
        }
    } elseif ($chosen.Count -eq 0) {
        Say '      건너뛰었어요.'
    }
}

Say ''
if ($imeChanged) {
    Say '끝! PC를 다시 시작한 뒤 블루스택에서 채팅을 쳐 보세요.' White
} else {
    Say '끝! 블루스택을 다시 켜서 채팅을 쳐 보세요.' White
}
Say '그래도 풀려서 써지면:'
Say '  - 윈도우 키 + H (음성 입력) 창이 떠 있으면 닫아요.'
Say '  - 블루스택 안 「설정」 앱 > Select IME 에서 「Enable OnScreen Keyboard」가 켜져 있으면 꺼요.'
Say '  - 블루스택을 최신 버전으로 올려요.'
Say '  - 마지막 방법: chat-helper.bat (윈도우 입력창에 쓰고 엔터로 게임에 보내는 도우미)'
