// 안내 튜토리얼 (2026-12-01 사용자 결정): 처음 하는 사람을 단계별로 이끈다 — 전투(튜토리얼 전용 스테이지) · 영지 · 성탑.
// 단계 두 가지:
//  · 설명 단계(wait 없음): 화면을 어둡게 하고 비출 곳만 밝힌 뒤 말풍선 + '다음'. 게임은 멈춘다(modal)
//  · 행동 단계(wait = 이벤트 이름): 비춘 곳만 누를 수 있게 하고(나머지는 막음) 사용자가 그 행동을 하면 다음 단계로.
//    dim: false 면 화면을 가리지 않고 말풍선만(연습 웨이브를 지켜볼 때)
// 각 시스템은 행동이 일어나면 scene.guide?.notify('buy') 처럼 알린다. 진행은 meta 에 저장(장면을 넘어가는 영지 안내).
// 자동화 브라우저(테스트·봇)에서는 꺼진다 — 테스트는 localStorage 'rtd_tutorial_test' 로 켠다 (Tutorial 과 같음)
import { GAME_W, GAME_H, DEPTH } from '../config.js';
import { audio } from '../systems/audio.js';
import { meta } from '../systems/meta.js';
import { panel, uiText, CSS } from './theme.js';
import { Button } from './Button.js';
import { tutorialAllowed } from './Tutorial.js';

/** 이 안내를 보여 줄까: 튜토리얼이 켜져 있고(자동화 브라우저 제외) 아직 끝내지 않았으면 */
export function guidePending(name) {
  return tutorialAllowed() && !meta.tutorialOff && !meta.guideDone(name);
}

export class Guide {
  /**
   * @param scene 장면 (UI 좌표)
   * @param name 저장 이름 ('battle' · 'lobby' · 'upgrade')
   * @param steps [{ id, title, text, rect?(scene) → {x,y,w,h} | null, wait?, dim?, enter?(scene) }]
   * @param opts { start: 시작 단계 번호, onDone(skipped), depth }
   */
  constructor(scene, name, steps, { start = 0, onDone = null, depth = DEPTH.overlay + 30 } = {}) {
    this.s = scene;
    this.name = name;
    this.steps = steps;
    this.i = start - 1;
    this.onDone = onDone;
    this.depth = depth;
    this.layer = null;
    this.done = false;
    scene.events.once('shutdown', () => this.clear());
  }

  get step() {
    return this.done ? null : this.steps[this.i] || null;
  }

  /** 설명 단계가 떠 있다 — 게임을 멈추고 단축키를 막는다 */
  get modal() {
    return !!this.step && !this.step.wait;
  }

  /** 지금 이 행동을 기다리는가 */
  waiting(ev) {
    return this.step?.wait === ev;
  }

  start() {
    this.next();
    return this;
  }

  next() {
    this.i += 1;
    if (this.i >= this.steps.length) return this.finish(false);
    meta.setGuideStep(this.name, this.i);
    const st = this.steps[this.i];
    st.enter?.(this.s);
    this.render();
  }

  /** 행동 단계에서 기다리던 일이 일어났다 */
  notify(ev) {
    if (!this.waiting(ev)) return false;
    this.clear();
    // 장면을 넘어가는 행동(영지 → 성탑)이어도 이어지게 다음 단계 번호를 먼저 저장
    if (this.i + 1 >= this.steps.length) {
      this.finish(false);
      return true;
    }
    meta.setGuideStep(this.name, this.i + 1);
    // 같은 프레임 안 다른 처리(별 승급 연출 등)가 끝난 뒤 다음 단계로
    this.s.time.delayedCall(this.step.after ?? 250, () => this.step?.wait === ev && this.next());
    return true;
  }

  finish(skipped) {
    if (this.done) return;
    this.done = true;
    this.clear();
    meta.setGuideDone(this.name);
    this.onDone?.(skipped);
  }

  clear() {
    this.layer?.destroy();
    this.layer = null;
  }

  render() {
    const s = this.s;
    const st = this.step;
    this.clear();
    audio.tutorial();
    const r = st.rect ? st.rect(s) : null;
    const c = s.add.container(0, 0).setDepth(this.depth);
    this.layer = c;
    const dimOn = st.dim !== false;
    // 어둡게 덮고 비출 곳만 구멍. 행동 단계는 구멍 안만 누를 수 있다(덮개가 바깥 누르기를 막는다)
    const dim = (x, y, w, h) => {
      if (w <= 0 || h <= 0) return;
      const d = s.add.rectangle(x, y, w, h, 0x120a04, dimOn ? 0.62 : 0).setOrigin(0);
      if (dimOn) d.setInteractive();
      c.add(d);
    };
    if (r) {
      dim(0, 0, GAME_W, r.y);
      dim(0, r.y + r.h, GAME_W, GAME_H - r.y - r.h);
      dim(0, r.y, r.x, r.h);
      dim(r.x + r.w, r.y, GAME_W - r.x - r.w, r.h);
      const ring = s.add.graphics();
      ring.lineStyle(4, 0xffc84d, 1).strokeRect(r.x, r.y, r.w, r.h);
      c.add(ring);
      s.tweens.add({ targets: ring, alpha: 0.35, duration: 500, yoyo: true, repeat: -1 });
      // 설명 단계는 구멍도 막는다 (말풍선의 '다음'만 누르게)
      if (!st.wait) c.add(s.add.zone(r.x, r.y, r.w, r.h).setOrigin(0).setInteractive());
    } else if (dimOn) dim(0, 0, GAME_W, GAME_H);

    // 말풍선: 비춘 곳 옆(좌우 끝이면 옆, 아니면 위·아래 넓은 쪽). dim: false 면 위 가운데
    const w = 460;
    const title = uiText(s, 0, 0, st.title, 20, CSS.primary, 'bold');
    const body = uiText(s, 0, 0, st.text, 15, CSS.ink, '600', { wordWrap: { width: w - 40 }, lineSpacing: 6 });
    const step = uiText(s, 0, 0, `${this.i + 1} / ${this.steps.length}`, 11, CSS.sub, 'bold');
    const btnH = 36;
    const h = 22 + title.height + 10 + body.height + 18 + btnH + 16;
    let x = (GAME_W - w) / 2;
    let y = GAME_H / 2 - h / 2;
    if (st.dim === false) y = 58;
    else if (r) {
      const cx = r.x + r.w / 2;
      if (cx < GAME_W / 3 || cx > (GAME_W * 2) / 3) {
        x = cx < GAME_W / 3 ? r.x + r.w + 16 : r.x - w - 16;
        y = r.y + r.h / 2 - h / 2;
      } else y = r.y + r.h / 2 > GAME_H / 2 ? r.y - h - 14 : r.y + r.h + 14;
    }
    x = Math.round(Math.max(8, Math.min(GAME_W - w - 8, x)));
    y = Math.round(Math.max(8, Math.min(GAME_H - h - 8, y)));
    const card = panel(s, x, y, w, h, 'card');
    card.setInteractive(); // 말풍선 위 누르기는 아래로 새지 않게
    c.add(card);
    title.setPosition(x + 20, y + 20);
    step.setPosition(x + w - 20 - step.width, y + 24);
    body.setPosition(x + 20, y + 20 + title.height + 10);
    c.add([title, step, body]);
    const by = y + h - 16 - btnH / 2;
    if (!st.wait) {
      this.nextBtn = new Button(s, x + w - 20 - 60, by, 120, btnH, this.i === this.steps.length - 1 ? '시작' : '다음', () => this.next(), { variant: 'primary', fontSize: 15 });
      c.add(this.nextBtn);
    } else {
      this.nextBtn = null;
      const hint = uiText(s, x + w - 20, by, '안내대로 해 보기', 12, CSS.primary, 'bold').setOrigin(1, 0.5);
      c.add(hint);
      s.tweens.add({ targets: hint, alpha: 0.4, duration: 600, yoyo: true, repeat: -1 });
    }
    this.skipBtn = new Button(s, x + 20 + 64, by, 128, 30, '튜토리얼 건너뛰기', () => this.finish(true), { variant: 'outline', fontSize: 11 });
    c.add(this.skipBtn);
  }
}
