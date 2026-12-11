# pixelbanana 로 캐릭터 그리기 — RTD 규칙에 맞춘 프롬프트·명령 (2026-12-11)

[pixelbanana-skills](https://github.com/pkid9212/pixelbanana-skills) (MIT): 제미나이(나노 바나나)에 체크무늬 캔버스(한 칸 = 아트 1px)를 올려 그리게 하고 칸마다 읽어 1x PNG 를 만든다.
**사용자 PC 의 로컬 Claude Code + Claude in Chrome 에서만** 돌아간다(클라우드 세션 불가) — 설치·첫 시험은 Test 세션이 끝냄(`docs/pixelbanana-test` 브랜치, 아래 `sample/`).

## 왜 몸·무기를 따로 그리나
지금 RTD 캐릭터는 **몸(팔 없음) 24x24 한 장 + 무기 한 장**에서 대기·공격 28프레임을 코드가 만든다(`anim28`). 무기는 시트에서 빠져 게임이 원본 그림을 돌려 그린다(`src/art/weaponRig.js`).
그래서 pixelbanana 로는 **동작(걷기·공격 시트)을 그릴 필요가 없다** — 몸 1장·무기 1장만 그리면 28프레임이 나온다. (`pixelbanana-anim` 은 안 씀)

| 규칙 | 값 |
|---|---|
| 몸 크기 | 실제 그림 약 14x13 (최대 16x14) — **16칸으로 그린다**. 24x24 캔버스 아래 가운데에 놓인다 |
| 시점 | **정면** (지금 몸들도 정면 — 무기만 왼쪽에 든다). 첫 시험의 '정면으로 나옴'은 오히려 맞다 |
| 비율 | 큰 머리(7~9줄) + 작은 몸(5~6줄), **팔·손 없음**(둥근 손은 게임이 그림), 무기 없음 |
| 색 | 색마다 2~3톤, 몸 12색·무기 7색 이하, 외곽선 진한 자주 `#2b1d2f` (검정 금지) — 가져오기가 맞춰 줌 |
| 무기 | 16칸 한 장, 대기 각도로: 활 = 위로 세워 왼쪽으로 30° · 나머지 = 왼쪽 아래 손잡이 → 오른쪽 위 끝 45° · **활시위 없이**(게임이 그림) |

## 1. 사용자 PC 에서 붙여 넣을 명령 (예: 베른 — 주황 사막 기수, 리커브 활)
몸:
```
/pixelbanana 16 tiny chibi fantasy mercenary, a desert rider with an orange sand scarf and light leather armor, front view, standing straight, very big head and small body, NO arms and NO hands, NO weapon, feet touching the bottom edge, flat shading with 2 tones per color, dark purple outline, transparent background
```
무기 (활):
```
/pixelbanana 16 a wooden recurve bow with orange cloth wrap at the grip, single object, standing upright and tilted 30 degrees to the left, NO bowstring, flat shading with 2 tones per color, dark outline, transparent background
```
무기 (검·도끼·창 등은 이 줄로):
```
/pixelbanana 16 a <무기 설명>, single object, held diagonally at 45 degrees with the handle at the bottom-left and the tip at the top-right, flat shading with 2 tones per color, dark outline, transparent background
```
- 다른 캐릭터는 몸 프롬프트의 가운데(`a desert rider with ...`)만 그 캐릭터 생김새로 바꾼다 — 생김새 원문은 `src/data/roster.js` 의 영문 설명(예: 베른 `orange desert rider in sand scarf with a recurve bow` 에서 무기만 빼고)
- 결과의 **1x 투명 PNG**(`%USERPROFILE%\.claude\skills\pixelbanana\lab\...\out\gemini\pixel\<name>\` 의 원본, `_x8` 미리보기 말고)를 이 세션에 올려 주면 아래 2번을 돌린다

## 2. 가져오기·미리보기 (이 세션에서)
```
python3 docs/drafts/pixelbanana/pb_import.py body   <몸.png> --id bern
python3 docs/drafts/pixelbanana/pb_import.py weapon <활.png> --id bern --type bow      # 쥐는 점이 어긋나면 --grip x,y
python3 docs/drafts/pixelbanana/pb_import.py preview --id bern                         # → preview_bern.gif · .png (대기 28 + 공격 28)
```
배경 지우기·반투명 정리·24x24 자리 맞추기·색 줄이기·외곽선 색·눈(깜빡임)·피부색(손 색)을 맞춘다. 결과는 `data/`(PSD 가져오기와 같은 형식)에만 쓰고 **게임은 안 바꾼다**.
확인: 지금 몸(오스카)을 회색 배경 16칸으로 바꿔 넣으면 원래 몸과 픽셀까지 같게 돌아오고, 베른 활과 합쳐 28프레임 미리보기가 나온다(2026-12-11).

## 3. 게임에 넣기 (사용자 결정 뒤)
`data/` 의 몸·무기와 `overrides.json` 항목을 `docs/drafts/psd-import/data/` 에 합치고 → `roster_art.py` → `tools/import-roster-art.py` → `key_weapons.py --install` (PSD 로 고친 그림과 같은 길).
시안 출신 캐릭터(카이라·엘린 등 `char-13` 그림)는 미리보기가 아직 안 된다 — roster_art 로 그리는 캐릭터부터.

## 첫 시험 결과 (`sample/`, Test 세션)
| 파일 | 내용 |
|---|---|
| `chest_32_preview.png`·`chest_x8_preview.png` | 상자 32칸 — 격자 정확, 원근 비틀림 |
| `archer_32_preview.png`·`archer_x8_preview.png` | 레드 궁수 32칸 — 또렷하지만 팔·활·화살통까지 그려 몸 규칙과 다름, 빨강 4~5단, 활시위 반투명 |
| `compare_eric_x8.png` | 예전 에릭 초안과 비교 |
미리보기에서 되살린 그림이라 배경이 회색 — `pb_import.py` 는 귀퉁이 색을 배경으로 지운다. 32칸 궁수를 그대로 넣으면 '16x14 보다 크다' 경고가 나온다(16칸 + 팔·무기 없이 다시 그릴 것).
