# pixelbanana 시험 (2026-12-11)

[pixelbanana-skills](https://github.com/pkid9212/pixelbanana-skills) (MIT) — 제미나이(나노 바나나) 웹에 **체크무늬 캔버스**(한 칸 = 아트 1px)를 올려 그리게 하고 칸마다 읽어 1x PNG 를 만드는 Claude Code 스킬 2개(`pixelbanana` 1장 · `pixelbanana-anim` 시트+GIF).
**사용자 PC 로컬 Claude Code + Claude in Chrome 에서만 동작** (클라우드 세션 불가). 설치: `%USERPROFILE%\.claude\skills\pixelbanana`·`pixelbanana-anim`, Python 3.13 + numpy·pillow·scipy. 한국어 제미나이 화면 기준.

| 파일 | 내용 |
|---|---|
| `chest_32_preview.png` · `chest_x8_preview.png` | `/pixelbanana 32 a wooden treasure chest with gold trim` — 1번에 격자 정확(ON GRID 1.00), 10색 |
| `archer_32_preview.png` · `archer_x8_preview.png` | 레드 궁수(에릭 후보) 32칸 — 프롬프트 아래 |
| `compare_eric_x8.png` | 왼쪽 지금 에릭 초안(`docs/drafts/eric/`, 28x24 첫 프레임) · 오른쪽 pixelbanana 궁수, 같은 8배 |

※ 사용자 화면 캡처의 `_x8` 미리보기에서 되살린 것이라 배경이 회색(투명 아님). 원본 투명 PNG 는 사용자 PC `...\.claude\skills\pixelbanana\lab\Test\out\gemini\pixel\<name>\`.

궁수 프롬프트: `a young male archer with short brown hair, red tunic and red hooded cape, leather quiver on his back, holding a wooden bow, chibi proportions with a big head, full body, top-down 3/4 view, facing left, simple flat shading with 2-3 tones, dark outline`

## 평가
- 좋음: 격자 깨끗(perfectPixel 불필요), 얼굴·후드·활·화살통이 또렷 — 지금 에릭 초안보다 읽기 쉬움. 제미나이 무료 계정(하루 한도)
- RTD 에 넣기 전 문제: ① 32칸 → 화면 64px (RTD 캐릭터 24칸 = 48px, 칸 56px) ② facing left·3/4 를 요청했지만 **정면** ③ 활시위가 회색 반투명선 ④ 빨강 4~5단 (RTD 2~3톤, `rtd_red.gpl` 로 줄이기)
- 상자: 원근이 비틀림(옆면·앞면 각도 다름), 뚜껑 경계 약함, 오른쪽 위 외곽선 1칸 튐

## 다음 시험 (미실행)
- 24칸 옆모습: `/pixelbanana 24 ... hood down ... side view facing left, flat shading, dark outline` (24칸은 스킬 예시 그림이 없는 크기 — 8·16·32·64만 있음)
- 공격 모션: `/pixelbanana-anim attack ...` — README 예시는 4프레임, RTD 궁수 공격은 9프레임(`attack.hit` 4번째)이라 프레임 늘리기·타이밍 조정 필요
