// 기능별 최초 1회 튜토리얼 — 기능을 처음 만나는 순간 전투를 멈추고, 해당 위치를 밝게 비추며 말풍선으로 설명한다.
// 2026-12-01 사용자 결정: 튜토리얼 문구는 서술형으로 (UI 개조식 규칙의 예외 — tests/unit/ui-terse.test.js). 처음 하는 사람의 흐름은 guide.js
// 본 단계는 meta(localStorage)에 저장되어 다시 뜨지 않는다. "튜토리얼 끄기"로 전부 끄고, ESC 메뉴에서 다시 켤 수 있다.
// 자동화 브라우저(테스트·밸런스 봇)에서는 꺼져 있다 — 테스트는 localStorage 'rtd_tutorial_test' 로 켠다.
import { audio } from '../systems/audio.js';
import { GAME_W, GAME_H, DEPTH, CELL, FIELD_X, FIELD_Y } from '../config.js';
import { HUD } from './Hud.js';
import { toUi } from '../systems/hires.js';
import { meta } from '../systems/meta.js';
import { panel, uiText, CSS } from './theme.js';
import { Button } from './Button.js';

/** 단계: 제목 · 본문 · 비출 영역(게임 좌표 사각형, 없으면 가운데 말풍선만) */
export const TUTORIAL_STEPS = {
  shop: {
    title: '상점',
    text: '아래 상점에서 카드를 누르면 용병을 사서 성벽 안 빈 칸에 바로 세웁니다.\n상점은 웨이브가 끝날 때마다 새로 채워지고, 리롤(R)로 언제든 바꿀 수 있습니다.',
    rect: () => ({ x: HUD.shop.x - 4, y: HUD.shop.y - 4, w: HUD.shop.w + 8, h: HUD.shop.h + 8 })
  },
  star: {
    title: '별 승급',
    text: '같은 용병 3명이 모여 하나로 합쳐졌습니다! 별이 하나 오를 때마다 능력치와 스킬이 크게 강해지고, 최대 3성까지 올릴 수 있습니다.',
    rect: (s) => {
      const u = s.mercs?.find((m) => m.star >= 2);
      return u ? cellsRect([u]) : null;
    }
  },
  estate: {
    title: '영지 레벨',
    text: '영지 레벨 업(E)을 하면 필드에 세울 수 있는 인원이 한 명 늘고(최대 25명), 높은 등급 용병이 나올 확률도 오릅니다.\n필드와 대기석이 가득 차면 레벨을 올려 자리를 늘려 보세요.',
    rect: (s) => btnRect(s.hud.estateBtn)
  },
  lock: {
    title: '잠금',
    text: '잠근 칸은 리롤하거나 웨이브가 끝나 상점이 새로 채워져도 그대로 남습니다.\n다만 잠근 칸의 등급과 수만큼 리롤 값이 오릅니다.',
    rect: () => ({ x: HUD.shop.x - 4, y: HUD.shop.y - 4, w: HUD.shop.w + 8, h: HUD.shop.h + 8 })
  },
  item: {
    title: '아이템 조합',
    text: '아이템을 얻었습니다! 오른쪽 아래 아이템 띠에서 용병에게 끌어다 놓으면 장착됩니다.\n같은 용병에게 재료 2개를 끼우면 자동으로 조합되고, 용병마다 2칸이며 한번 장착하면 뺄 수 없습니다. 아이템은 정예·보스를 잡거나 대장장이에서 삽니다.',
    rect: () => ({ x: HUD.bench.x - 4, y: HUD.bench.y - 4, w: HUD.bench.w + 8, h: HUD.bench.h + 8 })
  },
  reserve: {
    title: '대기석',
    text: '필드가 가득 찼거나 같은 용병이 이미 필드에 있어서 대기석으로 갔습니다.\n대기석 용병은 싸우지 않지만 별 승급에는 함께 셉니다. 필드로 끌어 올리면 바로 싸웁니다.',
    rect: () => ({ x: HUD.reserve.x - 4, y: HUD.reserve.y - 4, w: HUD.reserve.w + 8, h: HUD.reserve.h + 8 })
  },
  synergy: {
    title: '시너지',
    text: '시너지가 켜졌습니다! 용병마다 계열 하나와 출신 하나가 있고, 필드에 서로 다른 용병이 모일수록 단계가 오릅니다.\n계열은 2·5·8명, 출신은 3·6·9명에서 강해집니다. 위쪽 상징에 마우스를 올리면 효과를 볼 수 있습니다.',
    rect: () => ({ x: HUD.syn.x - 4, y: HUD.syn.y - 4, w: HUD.syn.w + 8, h: HUD.syn.h + 8 })
  },
  wave: {
    title: '웨이브 시작',
    text: '몬스터가 성벽 바깥 길을 따라 돌기 시작했습니다. 한 바퀴를 돌 때마다 성벽 체력이 깎이고, 0이 되면 패배합니다.\n웨이브는 그 웨이브의 몬스터를 모두 잡아야 끝납니다.',
    rect: () => ({ x: HUD.top.x - 4, y: HUD.top.y - 4, w: HUD.top.w + 8, h: HUD.top.h + 8 })
  },
  select: {
    title: '용병 정보',
    text: '고른 용병의 능력치·마나·스킬이 상점 자리에 나옵니다. 판매(S)로 팔면 들인 골드의 70%를 돌려받습니다.\n용병을 끌어서 자리를 바꿀 수 있습니다. 바깥 줄은 전열, 가운데 3x3은 후열입니다.',
    rect: () => ({ x: HUD.shop.x - 4, y: HUD.shop.y - 4, w: HUD.shop.w + 8, h: HUD.shop.h + 8 })
  },
  skill: {
    title: '스킬',
    text: '용병마다 스킬이 하나씩 있습니다. 공격할 때마다 마나가 차고, 가득 차면 다음 공격이 스킬이 됩니다.\n별이 오를수록 스킬도 강해집니다.',
    rect: () => null
  },
  next: {
    title: '바로 시작',
    text: '정비 시간이 남아도 준비가 끝났다면 바로 시작(F)으로 다음 웨이브를 부를 수 있습니다.\n정지·다시(Space) · 리롤(R) · 영지 레벨 업(E) · 판매(S)도 기억해 두세요.',
    rect: (s) => btnRect(s.hud.nextWaveBtn, 6)
  },
  boss: {
    title: '보스 등장',
    text: '보스가 나타났습니다! 보스는 용병에게 디버프를 걸고, 한 바퀴를 돌면 성벽 체력을 크게 깎습니다.\n쓰러뜨리면 마정석을 얻습니다.',
    rect: (s) => {
      const b = s.monsters?.find((m) => m.isBoss && m.active);
      return b ? { x: toUi(b.x) - 30, y: toUi(b.y) - 36, w: 60, h: 60 } : null; // 보스는 월드 좌표
    }
  },
  prep: {
    title: '정비 시간',
    text: '웨이브 사이에는 정비 시간 30초가 있습니다. 이때 용병을 사고 배치를 다듬으세요.\n웨이브 중에 산 용병은 대기석으로 가고, 필드에는 같은 용병이 한 명만 설 수 있습니다.',
    rect: () => ({ x: HUD.shop.x - 4, y: HUD.shop.y - 4, w: HUD.shop.w + 8, h: HUD.shop.h + 8 })
  },
  special: {
    title: '특수 몬스터',
    text: '특수 몬스터가 섞여 있습니다. 늑대는 빠르고, 딱정벌레는 방어력이 높아 약한 공격을 막습니다. 눈알은 가까운 용병을 기절시킵니다.\n유령은 물리 공격에, 임프는 마법 공격에 강합니다. 폭발 공격은 어떤 저항에도 막히지 않습니다.',
    rect: (s) => {
      const m = s.monsters?.find((o) => o.variant && o.active);
      return m ? { x: toUi(m.x) - 22, y: toUi(m.y) - 22, w: 44, h: 44 } : null; // 몬스터는 월드 좌표
    }
  },
  eliteSkill: {
    title: '스킬 정예',
    text: '스킬을 쓰는 정예가 나타났습니다. 보라 고리는 용병 2명의 공격력·공격 속도를 낮추거나 스킬을 막고,\n색 원은 주변 몬스터를 지키거나 빠르게 하거나 회복시킵니다. 먼저 잡는 것이 좋습니다.',
    rect: (s) => {
      const m = s.monsters?.find((o) => o.eliteSkill && o.active);
      return m ? { x: toUi(m.x) - 30, y: toUi(m.y) - 30, w: 60, h: 60 } : null; // 몬스터는 월드 좌표
    }
  },
  stones: {
    title: '마정석',
    text: '보스를 쓰러뜨려 마정석을 얻었습니다! 마정석은 영지의 술집에서 용병을 고용하거나, 유물 공방에서 유물을 만들 때 씁니다.',
    rect: () => null
  },
  relic: {
    title: '유물',
    text: '유물 공방에서 장착한 유물이 이번 전투에 적용됩니다. 유물은 매 전투 팀 전체에 효과를 줍니다.\n위쪽 아이콘에 마우스를 올리면 효과를 볼 수 있습니다.',
    rect: () => ({ x: HUD.relic.x - 4, y: HUD.relic.y - 4, w: HUD.relic.w + 8, h: 44 })
  },
  hero: {
    title: '유니크 등장',
    text: '최상위 등급 유니크 용병이 합류했습니다! 영지 레벨이 높을수록 나올 확률이 오릅니다(최대 10%).',
    rect: (s) => {
      const u = s.mercs?.find((m) => m.isHero);
      return u ? cellsRect([u]) : null;
    }
  },
  tower: {
    title: '명성 강화',
    text: '웨이브를 버틸 때마다 명성이 쌓입니다. 강화 버튼을 누르면 명성으로 영구 강화를 배울 수 있고, 전투 도중에도 됩니다.',
    rect: (s) => {
      const b = s.hud?.upgradeBtn;
      return b ? { x: b.x - b.w / 2, y: b.y - b.h / 2, w: b.w, h: b.h } : null;
    }
  }
};

function btnRect(b, pad = 4) {
  if (!b) return null;
  return { x: b.x - b.w / 2 - pad, y: b.y - b.h / 2 - pad, w: b.w + pad * 2, h: b.h + pad * 2 };
}

/** 필드 칸 상자 (월드 좌표) → 튜토리얼은 UI 좌표 (2026-11-22 PC 전환) */
function cellsRect(mercs) {
  const xs = mercs.map((m) => FIELD_X + m.col * CELL);
  const ys = mercs.map((m) => FIELD_Y + m.row * CELL);
  const x = Math.min(...xs);
  const y = Math.min(...ys);
  return { x: toUi(x), y: toUi(y), w: toUi(Math.max(...xs) - x + CELL), h: toUi(Math.max(...ys) - y + CELL) };
}

/** 자동화 브라우저에서는 끈다 (테스트가 켤 때만 예외) — 안내 튜토리얼(guide.js)도 같이 씀 */
export function tutorialAllowed() {
  try {
    if (navigator.webdriver && !localStorage.getItem('rtd_tutorial_test')) return false;
  } catch {
    /* 저장소 없음 */
  }
  return true;
}

export class Tutorial {
  constructor(scene) {
    this.s = scene;
    this.open = null; // 지금 떠 있는 단계 id
    this.queue = [];
    this.layer = null;
    this.enabled = tutorialAllowed();
  }

  /** 아직 안 본 단계면 띄운다 (다른 단계가 떠 있으면 줄을 세운다) */
  show(id) {
    if (!this.enabled || meta.tutorialOff || meta.tutorialSeen(id) || !TUTORIAL_STEPS[id]) return false;
    if (this.s.guide && !this.s.guide.done) return false; // 안내 튜토리얼이 진행 중이면 기능별 팁은 쉰다
    if (this.open === id || this.queue.includes(id)) return false;
    if (this.open) {
      this.queue.push(id);
      return true;
    }
    this.render(id);
    return true;
  }

  render(id) {
    const s = this.s;
    const step = TUTORIAL_STEPS[id];
    const r = typeof step.rect === 'function' ? step.rect(s) : step.rect;
    this.open = id;
    audio.tutorial();
    s.hud.hideRelicTip?.();
    const depth = DEPTH.overlay + 20;
    const c = s.add.container(0, 0).setDepth(depth);
    this.layer = c;
    // 어둡게 덮고, 비출 영역만 구멍 (4장의 사각형)
    const dim = (x, y, w, h) => w > 0 && h > 0 && c.add(s.add.rectangle(x, y, w, h, 0x120a04, 0.62).setOrigin(0));
    if (r) {
      dim(0, 0, GAME_W, r.y);
      dim(0, r.y + r.h, GAME_W, GAME_H - r.y - r.h);
      dim(0, r.y, r.x, r.h);
      dim(r.x + r.w, r.y, GAME_W - r.x - r.w, r.h);
      const ring = s.add.graphics();
      ring.lineStyle(4, 0xffc84d, 1).strokeRect(r.x, r.y, r.w, r.h);
      c.add(ring);
      s.tweens.add({ targets: ring, alpha: 0.35, duration: 500, yoyo: true, repeat: -1 });
    } else dim(0, 0, GAME_W, GAME_H);
    // 아래 화면을 누르지 못하게 막는 투명 판
    c.add(s.add.zone(0, 0, GAME_W, GAME_H).setOrigin(0).setInteractive());

    // 말풍선: 세로 화면은 비춘 영역의 위·아래 중 넓은 쪽, 가로 화면은 양옆 HUD 를 비추면 그 옆(가운데 쪽)
    const w = 480;
    const title = uiText(s, 0, 0, step.title, 22, CSS.primary, 'bold');
    const body = uiText(s, 0, 0, step.text, 16.5, CSS.ink, '600', { wordWrap: { width: w - 40 }, lineSpacing: 6 });
    const h = 24 + title.height + 10 + body.height + 24 + 44 + 18;
    let y = GAME_H / 2 - h / 2;
    let x = (GAME_W - w) / 2;
    const cx = r ? r.x + r.w / 2 : GAME_W / 2;
    if (r && (cx < GAME_W / 3 || cx > (GAME_W * 2) / 3)) {
      x = cx < GAME_W / 3 ? r.x + r.w + 16 : r.x - w - 16;
      y = Math.max(12, Math.min(GAME_H - h - 12, r.y + r.h / 2 - h / 2));
    } else if (r) y = r.y + r.h / 2 > GAME_H / 2 ? Math.max(12, r.y - h - 14) : Math.min(GAME_H - h - 12, r.y + r.h + 14);
    c.add(panel(s, x, y, w, h, 'card'));
    title.setPosition(x + 20, y + 22);
    body.setPosition(x + 20, y + 22 + title.height + 10);
    c.add([title, body]);
    const by = y + h - 18 - 22;
    const ok = new Button(s, x + w - 84, by, 132, 40, '확인', () => this.close(), { variant: 'primary', fontSize: 16.5 });
    const off = new Button(s, x + 96, by, 160, 36, '튜토리얼 끄기', () => this.turnOff(), { variant: 'outline', fontSize: 11 });
    c.add([off, ok]);
    this.okBtn = ok;
    this.offBtn = off;
  }

  close() {
    if (!this.open) return;
    meta.markTutorial(this.open);
    this.layer?.destroy();
    this.layer = null;
    this.open = null;
    const next = this.queue.shift();
    if (next) this.render(next);
  }

  turnOff() {
    meta.setTutorialOff(true);
    this.queue = [];
    this.close();
  }
}
