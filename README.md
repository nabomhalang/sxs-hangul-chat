# sxs-hangul-chat

**소드 x 스태프**를 블루스택 같은 에뮬레이터로 할 때 채팅에서 한글이 `ㅎㅏㄴㄱㅡㄹ`처럼 풀려서 써지면 고치는 도구예요.
게임 채팅칸에 키보드로 바로 한글을 칠 수 있게 PC 설정을 고쳐요.

## 1. 고치기 — `fix-hangul.bat`

> ⚠️ **1단계 뒤엔 꼭 진짜로 다시 시작하세요.** 시작 → 다시 시작에서 「앱이 다시 시작을 막고 있어요」가 뜨면 **그래도 다시 시작**을 눌러요.
> 재시작이 중간에 취소된 채 블루스택을 켜면 한글이 「ㅇㅇㅇㅇ응」처럼 겹치고 블루스택이 멈출 수 있어요. 제대로 재시작하면 「안녀녕하핫하셍세」처럼 밀리던 게 고쳐지는 걸 확인했어요(Windows 11 · 블루스택 5.22).

1. 이 페이지 위쪽 초록색 **Code → Download ZIP** 을 누르거나, [Releases](../../releases) 에서 zip 을 받아 아무 폴더에 풀어요.
2. **`fix-hangul.bat`** 을 더블클릭해요. (「Windows의 PC 보호」 창이 뜨면 **추가 정보 → 실행**)
3. 지금 상태를 보여 주고, 바꿀 때마다 하나씩 물어봐요.
4. 다 끝나면 **PC를 다시 시작**(중간에 취소되지 않게)하고 블루스택에서 채팅을 쳐 봐요.

관리자 권한은 필요 없어요. 바꾼 건 **`undo-fix-hangul.bat`** 으로 그대로 되돌릴 수 있어요.

### 무엇을 바꾸나요

| 단계 | 바꾸는 것 | 왜 |
|---|---|---|
| 1 | Microsoft 한국어 입력기를 **「이전 버전」** 으로 바꿔요 | 윈도우 10·11 의 새 한국어 입력기는 블루스택이나 일부 게임에서 한글을 조합하지 못하고 자모를 하나씩 넘기는 경우가 있어요. 삼성전자서비스도 자모 분리 해결법으로 같은 방법을 안내해요. |
| 2 | 블루스택에서 **직접 바꾼 게임 키 설정**을 기본값으로 되돌려요(고른 게임만) | 엔터 같은 키를 게임 조작에 걸어 두면 채팅 입력을 가로채요. 원래 파일은 `backup` 폴더로 옮겨 둬요. |

1단계는 설정 앱의 이 스위치와 같아요:
**설정 → 시간 및 언어 → 언어(및 지역) → 한국어 「…」 → 언어 옵션 → Microsoft 입력기 「…」 → 키보드 옵션 → 호환성 → 이전 버전의 Microsoft IME → 켬**

스크립트는 이 스위치가 저장되는 값 하나만 써요:
`HKCU\Software\Microsoft\Input\TSF\Tsf3Override\{A028AE76-01B1-46C2-99C4-ACD9858AE02F}` 의 `NoTsf3Override5 = 1`
(윈도우의 `msctf.dll` 이 한국어 입력기에 대해 읽는 값이에요. 되돌리기는 이 값을 지워요.)

블루스택 키 설정 파일은 `C:\ProgramData\BlueStacks_nxt\Engine\UserData\InputMapper\UserFiles\*.cfg` 에 있어요.
되돌릴 땐 블루스택을 꺼 달라고 해요.

### 보기만 하고 싶으면

PowerShell 에서 `.\fix-hangul.ps1 -Check` — 아무것도 바꾸지 않고 상태만 보여 줘요.

### 그래도 안 되면

- 한컴 입력기 같은 다른 한글 입력기가 깔려 있으면 Microsoft 입력기를 골라 쓰거나 지워요. (스크립트가 찾아서 알려 줘요)
- 윈도우 키 + H (음성 입력) 창이 떠 있으면 닫아요.
- 블루스택 안 「설정」 앱 → Select IME 에서 「Enable OnScreen Keyboard」가 켜져 있으면 꺼요.
- 블루스택을 최신 버전으로 올려요. 블루스택은 게임마다 한국어 채팅 문제를 따로 고쳐 왔어요.

## 2. 마지막 방법 — `chat-helper.bat`

위로도 안 고쳐질 때 쓰는 우회 도구예요.
작은 윈도우 입력창에 한글로 쓰고 **엔터**를 치면, 게임 채팅칸에 붙여 넣고(Ctrl+V) 발송 버튼까지 눌러 줘요.

1. 게임에서 채팅 입력칸을 한 번 눌러 두고 `chat-helper.bat` 을 실행해요.
2. 처음 한 번만 `발송 버튼 지정` 을 누르고 3초 안에 게임의 발송 버튼 위에 마우스를 올려 둬요.
3. 이제 도우미 창에 치고 엔터.

블루스택 5 · LDPlayer · MuMu 창을 찾아요. 발송 버튼 위치는 같은 폴더의 `settings.json` 에만 저장해요.

## 안전

- 게임 파일 · 메모리 · 네트워크는 건드리지 않아요.
- 바꾸는 건 위 표의 두 가지뿐이고, 하나씩 물어본 뒤에만 바꿔요.
- 코드는 전부 이 저장소의 `.ps1` 파일에 그대로 있어요.

---

### English (short)

Fixes Korean typing in Sword x Staff chat on Android emulators (BlueStacks 5 etc.) when Hangul comes out as separated jamo.
`fix-hangul.bat` switches the Microsoft Korean IME to its previous version (`NoTsf3Override5 = 1` under the Korean IME's `Tsf3Override` key — the same as Settings › Korean › Microsoft IME › Compatibility) and optionally resets BlueStacks per-game key mappings (moved to `backup/`). It asks before each change; `undo-fix-hangul.bat` reverts both. Restart the PC afterwards.
`chat-helper.bat` is a fallback: type in a Windows text box, press Enter, and it pastes into the game chat and clicks Send.

## License

MIT
