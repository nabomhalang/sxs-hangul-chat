# sxs-hangul-chat

**소드 x 스태프**를 블루스택 같은 에뮬레이터로 할 때 채팅에서 한글이 `ㅎㅏㄴㄱㅡㄹ`처럼 풀려서 써지면 고치는 도구예요.
게임 채팅칸에 키보드로 바로 한글을 칠 수 있게 PC 설정을 고치고, 게임 안에서 엔터로 채팅을 보내게 해 줘요.

## 1. 고치기 — `fix-hangul.bat`

> **0.2.0 을 쓴 분께:** 0.2.0 의 1단계는 한국어 입력기를 「이전 버전」으로 바꿨는데, 이러면 블루스택 5.22에서 한글이 「ㅇㅇㅇㅇ응」처럼 겹쳐 써지고 블루스택이 멈춰요.
> 이 판의 `fix-hangul.bat` 을 실행하면 그걸 꺼 줘요(그다음 PC 다시 시작).

1. 이 페이지 위쪽 초록색 **Code → Download ZIP** 을 누르거나, [Releases](../../releases) 에서 zip 을 받아 아무 폴더에 풀어요.
2. **`fix-hangul.bat`** 을 더블클릭해요. (「Windows의 PC 보호」 창이 뜨면 **추가 정보 → 실행**)
3. 지금 상태를 보여 주고, 바꿀 때마다 하나씩 물어봐요.
4. 다 끝나면 **PC를 다시 시작**하고 블루스택에서 채팅을 쳐 봐요.

관리자 권한은 필요 없어요. 바꾼 건 **`undo-fix-hangul.bat`** 으로 그대로 되돌릴 수 있어요.

### 무엇을 보고 · 바꾸나요

정상으로 확인한 환경: **Windows 11 기본 한국어 입력기 + 블루스택 5.22.251** — 게임 채팅 한글이 제대로 써져요.
스크립트는 이 환경과 다른 점을 찾아서 알려 주고, 아래 두 가지만 바꿔요.

| 단계 | 바꾸는 것 | 왜 |
|---|---|---|
| 1 | **「이전 버전 입력기」가 켜져 있으면 꺼요** (윈도우 기본값) | 켜져 있으면 블루스택 5.22에서 한글이 겹쳐 써지고 블루스택이 멈춰요. |
| 2 | 블루스택에서 **직접 바꾼 게임 키 설정**을 기본값으로 되돌려요(고른 게임만) | 엔터 같은 키를 게임 조작에 걸어 두면 채팅 입력을 가로채요. 원래 파일은 `backup` 폴더로 옮겨 둬요. |

알려만 주는 것:
- 한컴 입력기처럼 Microsoft 것이 아닌 한글 입력기가 깔려 있는지
- 블루스택 버전이 5.22.251 보다 낮은지 (낮으면 최신으로 올려 보세요)

1단계는 설정 앱의 이 스위치와 같아요:
**설정 → 시간 및 언어 → 언어(및 지역) → 한국어 「…」 → 언어 옵션 → Microsoft 입력기 「…」 → 키보드 옵션 → 호환성 → 이전 버전의 Microsoft IME**
값으로는 `HKCU\Software\Microsoft\Input\TSF\Tsf3Override\{A028AE76-01B1-46C2-99C4-ACD9858AE02F}` 의 `NoTsf3Override5` 예요(윈도우 `msctf.dll` 이 한국어 입력기에 대해 읽는 값). 끌 때 기록을 `backup` 폴더에 남겨 두고, 되돌리기는 그 기록이 있을 때만 다시 켜요.

블루스택 키 설정 파일은 `C:\ProgramData\BlueStacks_nxt\Engine\UserData\InputMapper\UserFiles\*.cfg` 에 있어요.
되돌릴 땐 블루스택을 꺼 달라고 해요.

### 보기만 하고 싶으면

PowerShell 에서 `.\fix-hangul.ps1 -Check` — 아무것도 바꾸지 않고 상태만 보여 줘요.

### 그래도 안 되면

- 한컴 입력기 같은 다른 한글 입력기가 깔려 있으면 Microsoft 입력기를 골라 쓰거나 지워요. (스크립트가 찾아서 알려 줘요)
- 윈도우 키 + H (음성 입력) 창이 떠 있으면 닫아요.
- 블루스택 안 「설정」 앱 → Select IME 에서 「Enable OnScreen Keyboard」가 켜져 있으면 꺼요.
- 블루스택을 최신 버전으로 올려요. 블루스택은 게임마다 한국어 채팅 문제를 따로 고쳐 왔어요.

## 2. 게임 안에서 엔터로 보내기 — `enter-send.bat`

게임 채팅칸에 쓰고 **엔터**를 누르면 게임의 「발송」 버튼을 대신 눌러 줘요.

1. `enter-send.bat` 을 실행해요. 작은 창이 떠요(내려 둬도 돼요 · 닫으면 꺼져요).
2. **처음 한 번만**: 게임에서 채팅창을 열고 입력칸에 아무 글자나 써 둔 뒤, `발송 버튼 지정` 을 누르고 3초 안에 게임의 **발송 버튼 위에 마우스를 올려** 둬요.
3. 이제 게임 채팅에서 엔터를 누르면 보내져요.

안전장치:
- 발송 버튼을 지정할 때 그 자리의 작은 그림(13×13 픽셀)을 저장해 두고, 엔터를 누를 때마다 **같은 자리가 그 그림과 같을 때만** 눌러요. 채팅창이 닫혀 있거나 다른 화면이면 아무것도 안 눌러요.
- 에뮬레이터 창이 맨 앞에 있을 때만 움직여요. 창 크기가 지정할 때와 달라지면 안 누르고 다시 지정하라고 알려 줘요.
- 엔터를 꾹 눌러도 한 번만 눌러요. Alt+엔터(전체 화면)는 건드리지 않아요.
- 엔터 키는 그대로 게임에도 전달돼요. 게임이 엔터에 글을 지워 버리면 `엔터를 게임에 보내지 않기` 를 켜요.

발송 버튼 위치와 그 자리 그림은 같은 폴더의 `enter-send.json` 에만 저장해요.

## 3. 마지막 방법 — `chat-helper.bat`

위로도 안 고쳐질 때 쓰는 우회 도구예요.
작은 윈도우 입력창에 한글로 쓰고 **엔터**를 치면, 게임 채팅칸에 붙여 넣고(Ctrl+V) 발송 버튼까지 눌러 줘요.

1. 게임에서 채팅 입력칸을 한 번 눌러 두고 `chat-helper.bat` 을 실행해요.
2. 처음 한 번만 `발송 버튼 지정` 을 누르고 3초 안에 게임의 발송 버튼 위에 마우스를 올려 둬요.
3. 이제 도우미 창에 치고 엔터.

블루스택 5 · LDPlayer · MuMu 창을 찾아요. 발송 버튼 위치는 같은 폴더의 `settings.json` 에만 저장해요.

## 안전

- 게임 파일 · 메모리 · 네트워크는 건드리지 않아요.
- `fix-hangul` 이 바꾸는 건 위 표의 두 가지뿐이고, 하나씩 물어본 뒤에만 바꿔요.
- `enter-send` 는 켜 둔 동안 엔터 키를 지켜보다가(누른 키를 저장하거나 보내지 않아요) 위 조건이 맞을 때 발송 버튼을 한 번 클릭해요.
- 코드는 전부 이 저장소의 `.ps1` 파일에 그대로 있어요.

---

### English (short)

Fixes Korean typing in Sword x Staff chat on Android emulators (BlueStacks 5 etc.) when Hangul comes out as separated jamo.
`fix-hangul.bat` compares your PC with a known-good setup (Windows 11 default Korean IME + BlueStacks 5.22.251). It turns OFF the Microsoft Korean IME "previous version" switch if it is on (`NoTsf3Override5` under the Korean IME's `Tsf3Override` key — with it on, BlueStacks 5.22 repeats Hangul and freezes) and optionally resets BlueStacks per-game key mappings (moved to `backup/`). It asks before each change; `undo-fix-hangul.bat` reverts both. Restart the PC afterwards.
`enter-send.bat` makes Enter in the game chat click the game's Send button (only when the emulator is in front and a saved 13×13 pixel patch at the button still matches, so nothing is clicked when chat is closed).
`chat-helper.bat` is a fallback: type in a Windows text box, press Enter, and it pastes into the game chat and clicks Send.

## License

MIT
