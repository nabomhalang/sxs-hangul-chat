# sxs-hangul-chat

**소드 x 스태프** 채팅에서 한글이 `ㅎㅏㄴㄱㅡㄹ`처럼 풀려서 써질 때 쓰는 작은 도우미예요.
블루스택 같은 에뮬레이터에서 키보드로 치면 한글이 조합되지 않고 자음·모음이 하나씩 들어가는 경우가 있어요.

이 도우미는 **윈도우 입력창**에서 한글을 정상적으로 조합한 뒤 게임 채팅칸에 붙여 넣어요.
발송 버튼 위치를 한 번 지정해 두면 **엔터 한 번으로 보내기**까지 해요.

- 설치하는 것 없음 — PowerShell 스크립트 하나예요. Windows 10·11 기본 PowerShell 5.1 에서 돌아가요.
- 지원하는 에뮬레이터: 블루스택 5(`HD-Player`), LDPlayer(`dnplayer`), MuMu(`MuMuPlayer`·`NemuPlayer`)
- 저장하는 것: 같은 폴더의 `settings.json` 에 발송 버튼 위치(창 안의 비율)만요.

## 받기

1. 이 페이지 위쪽 초록색 **Code → Download ZIP** 을 누르거나, [Releases](../../releases) 에서 zip 을 받아요.
2. 압축을 아무 폴더에나 풀어요.

## 쓰는 법

1. 에뮬레이터에서 소드 x 스태프를 켜고 **채팅 입력칸을 한 번 눌러** 둬요.
2. `run.bat` 을 더블클릭해요. 작은 창이 항상 위에 떠요.
   - 「Windows의 PC 보호」 창이 뜨면 **추가 정보 → 실행** 을 눌러요.
   - `sxs-hangul-chat.ps1` 을 오른쪽 클릭 → **PowerShell에서 실행** 해도 돼요.
3. 맨 위 목록에서 내 에뮬레이터 창을 골라요(하나면 저절로 골라져요).
4. **처음 한 번만**: `발송 버튼 지정` 을 누르고 3초 안에 게임의 **발송 버튼 위에 마우스를 올려** 둬요.
   위치가 저장되고 `엔터로 바로 보내기` 가 켜져요.
5. 이제 도우미 창에 한글로 치고 **엔터** — 게임 채팅칸에 붙고 발송까지 눌려요.

`엔터로 바로 보내기` 를 끄면 붙여 넣기만 하고, 발송은 게임에서 직접 눌러요.

## 잘 안 될 때

| 증상 | 해 볼 것 |
|---|---|
| 「에뮬레이터를 못 찾았어요」 | 에뮬레이터를 켠 뒤 `새로고침` 을 눌러요. |
| 붙여 넣기가 안 돼요 | 게임 채팅칸을 먼저 눌러 뒀는지 봐요. 블루스택 **게임 조작(키보드 아이콘)** 에서 키 설정을 기본값으로 되돌리거나 꺼 봐요. Ctrl·V 에 키가 걸려 있으면 붙여 넣기가 막혀요. |
| 엉뚱한 곳이 눌려요 | 에뮬레이터 창 크기를 바꿨다면 `발송 버튼 지정` 을 다시 해요. 도우미 창이 발송 버튼을 가리지 않게 옮겨요. |
| 엔터를 두 번 눌러야 보내져요 | 한글 입력기가 첫 엔터를 글자 마무리에 쓰는 경우예요. 한 번 더 누르면 돼요. |
| 보내고 나서 도우미 창으로 안 돌아와요 | 윈도우가 창 전환을 막은 경우예요. 도우미 입력칸을 한 번 눌러요. |

## 근본적으로 고치려면

이 도우미는 우회 방법이에요. 아래도 같이 해 보면 좋아요.

- 블루스택을 최신으로 올려요. 블루스택은 게임마다 한국어 채팅 문제를 따로 고쳐 왔어요([5.9 업데이트 기록](https://support.bluestacks.com/hc/articles/7417159632013)).
- 블루스택 **게임 조작** 에서 엔터 등에 걸어 둔 키 설정을 지우거나 기본값으로 되돌려요.
- 윈도우 한국어 입력기가 **두벌식** 인지 봐요(설정 → 시간 및 언어 → 언어(및 지역) → 한국어 옵션 → Microsoft 입력기).

## 하는 일 (코드를 열어 보면 다 보여요)

1. 엔터를 누르면 입력한 글을 **클립보드에 넣어요.**
2. 고른 에뮬레이터 창을 앞으로 가져와 **Ctrl+V** 를 눌러요.
3. `엔터로 바로 보내기` 가 켜져 있으면 저장한 위치를 **마우스로 한 번 클릭**하고, 마우스를 원래 자리로 돌려놔요.
4. 도우미 창으로 돌아와요.

게임 파일·메모리·네트워크는 건드리지 않아요. 키 입력과 클릭은 사람이 직접 하는 것과 같아요.
글 하나를 보낼 때마다 직접 엔터를 눌러야 하고, 혼자서 반복하는 기능은 없어요.

---

### English (short)

A tiny PowerShell helper for Sword x Staff chat on Android emulators (BlueStacks 5, LDPlayer, MuMu) when Korean comes out as separated jamo.
Type in the helper's Windows text box (the Windows Korean IME composes it properly) and press Enter: it pastes into the game chat with Ctrl+V and, once you set the send-button position, clicks Send for you.
Run `run.bat`. Nothing is installed; only `settings.json` (send-button position) is saved next to the script.

## License

MIT
