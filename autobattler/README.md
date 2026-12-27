# Blades on Credit (외상 용병단)

고도 4.5.1 로 만든 오토배틀러. 빚으로 차린 용병단을 꾸려 7주 안에 완제하는 게임. 기획은 `DESIGN.md`.

## 실행
고도 4.5 이상으로 이 폴더(`autobattler/`)를 열고 실행. 명령으로는:

```bash
godot --path .
```

## 조작
| 키 | 하는 일 |
|---|---|
| 끌어서 놓기 | 배치·자리 바꾸기, 위쪽 해고 칸에 놓으면 해고 |
| 오른쪽 클릭 | 해고 |
| R / E / Q | 리롤 / 인원 늘리기 / 외상 |
| Space | 출전 |
| 전투 중 용병 클릭 | 성과급 — 돈을 내고 스킬 즉시 발동 |
| 1 · 2 · 3 | 전투 배속 |
| ESC | 메뉴 |

## 시험
```bash
godot --headless --path . --import                                   # 처음 한 번
godot --headless --path . res://tests/cli.tscn -- test               # 규칙 시험
godot --headless --path . res://tests/cli.tscn -- bot 40 casual 0 1  # 밸런스 봇: 판 수, casual|skilled|debtor|tipper|gambler, 이자율, 시드
godot --headless --fixed-fps 60 --path . res://tests/soak.tscn -- 1 25 0   # 화면을 거쳐 한 판 끝까지: 시드, 날마다 얹을 골드, 이자율
tests/shot.sh prep,battle /tmp/shots                                 # 화면 찍기 + 단추 겹침·글자 넘침 점검
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 res://tests/e2e.tscn   # 마우스로 한 주
```

## 내보내기
```bash
python3 tools/web_build.py                                           # 웹 → build/web (아무 정적 서버로 열기)
godot --headless --path . --export-release Windows                   # 윈도우 → build/windows
```

## 리소스 출처
전투 장소 5곳(동굴·묘지·협곡·버섯 숲·금고)의 원본은 PixelLab 으로 만든 그림(`tools/maps_src/`)이고 `tools/maps.py` 가 전장 크기에 맞춘다. 늪·해변은 같은 도구가 합성. 고블린(빚쟁이 대공, `assets/chars/baron.png` 42x42)은 PixelLab 그림을 고치지 않고 그대로 쓴다.
캐릭터·배경·음악은 이 저장소의 용병단 디펜스(RTD). 생물·이펙트는 [pixelfx](https://github.com/patch-gg/pixelfx)(MIT), 글꼴은 [갈무리](https://github.com/quiple/galmuri)(OFL). 라이선스 원문은 `assets/pfx`·`assets/fonts` 안에.
