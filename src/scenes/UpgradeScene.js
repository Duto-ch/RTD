import Phaser from 'phaser';
import { hiRes } from '../systems/hires.js';
import { Kinetic } from '../ui/kinetic.js';
import { GAME_W, GAME_H } from '../config.js';
import { Button } from '../ui/Button.js';
import { panel, uiText, CSS, screenTop, screenDock } from '../ui/theme.js';

// 우주 배경 아트 640x360 → UI 1280x720 (×2) → 화면 1920x1080 에서 아트 1px = 3x3 (2026-11-23 사용자 요청)
const SPACE_PX = GAME_W / 640;
import { UPGRADES, UPGRADE_BY_ID, BRANCH_BY_ID, START_ONLY, childrenOf, upgradeCost, formatEffect } from '../data/upgrades.js';
import { meta } from '../systems/meta.js';
import { audio } from '../systems/audio.js';
import { dissolveTo, dissolveOut } from '../ui/dissolve.js';
import { Guide, guidePending } from '../ui/guide.js';
import { UPGRADE_GUIDE } from '../ui/guideSteps.js';

// 명성 강화 화면: 가운데 뿌리에서 4갈래(공격 위·경제 오른쪽·전술 아래·방어 왼쪽)로 가지가 뻗는 스킬 노드 트리.
// 노드를 누르면 아래 창에 정보가 나오고 "강화" 버튼으로 명성을 써서 1레벨 올린다.
// 드래그로 이동, 마우스 휠·+/- 버튼으로 확대·축소.

const ARMS = ['attack', 'economy', 'tactics', 'defense']; // 시계 방향 (위 → 오른쪽 → 아래 → 왼쪽)
const RADIUS = [0, 76, 138, 196, 248]; // 깊이별 거리
const STAGGER = 30; // 형제가 많을 때 엇갈려 놓는 거리
const HEX = 17; // 노드 육각형 반지름
// 세로: 위 머리 창 · 가운데 트리 · 아래 정보 창 / 가로(2026-11-15): 왼쪽 트리 · 오른쪽 칸에 머리 창·정보 창·버튼
// 2026-11-25 시안: 영지처럼 위 바(이름·배운 노드·명성) + 아래 바(일직선: 왼쪽 축소·가운데로·확대 + 최고 기록 · 오른쪽 영지로)
const DOCK = { y: 652, tab: { x0: GAME_W / 2, x1: GAME_W / 2, depth: 0, slope: 0 } };
const VIEW = { top: 56, bottom: DOCK.y - 8, right: 872 }; // 트리가 보이는 영역
const CENTER = { x: GAME_W / 2, y: GAME_H / 2 }; // 노드 트리 처음 자리 = 화면 가운데 (2026-11-25 사용자 요청)
const SIDE = { x: 888, w: 380 }; // 머리 창·정보 창이 놓이는 칸

/**
 * 방사형 배치: 4갈래가 위·오른쪽·아래·왼쪽을 향하고 각 갈래는 같은 90° 구역(양옆 여백 제외)을 쓴다.
 * 구역 안에서 잎 노드마다 각도를 똑같이 나누고, 가지 노드는 자식들 각도의 평균. 거리는 깊이로 정한다.
 * 형제가 4개 이상이면 홀수 번째를 조금 더 바깥에 두어 겹치지 않게 한다.
 */
export function layoutTree() {
  const pos = {};
  const leaves = (id) => {
    const ch = childrenOf(id);
    return ch.length ? ch.reduce((s, c) => s + leaves(c.id), 0) : 1;
  };
  const SECTOR = (Math.PI / 2) * 0.88;
  const place = (id, depth, cursor, per, stagger) => {
    const ch = childrenOf(id);
    let angle;
    if (!ch.length) {
      angle = cursor.a + per / 2;
      cursor.a += per;
    } else {
      const angles = ch.map((c, i) => place(c.id, depth + 1, cursor, per, ch.length >= 4 && i % 2 === 1));
      angle = angles.reduce((x, y) => x + y, 0) / angles.length;
    }
    const r = RADIUS[Math.min(depth, RADIUS.length - 1)] + (stagger ? STAGGER : 0);
    pos[id] = { angle, depth, r };
    return angle;
  };
  ARMS.forEach((arm, i) => {
    const center = -Math.PI / 2 + (i * Math.PI) / 2;
    const trunk = UPGRADES.find((u) => u.parent === 'origin' && u.branch === arm);
    const n = leaves(trunk.id);
    place(trunk.id, 1, { a: center - SECTOR / 2 }, SECTOR / n, false);
    pos[trunk.id].angle = center; // 줄기는 갈래 방향으로 곧게
  });
  for (const p of Object.values(pos)) {
    p.x = Math.cos(p.angle) * p.r;
    p.y = Math.sin(p.angle) * p.r;
  }
  pos.origin = { x: 0, y: 0, angle: 0, depth: 0, r: 0 };
  return pos;
}

export class UpgradeScene extends Phaser.Scene {
  constructor() {
    super('Upgrade');
  }

  /**
   * from: 'game' 이면 전투 중 성탑에서 연 것 (닫으면 전투로 돌아감), 'title'·'result' 면 일반 화면.
   * 주의: Phaser 는 데이터 없이 다시 시작하면 지난번 데이터를 그대로 쓰므로, 여는 곳마다 from 을 꼭 넘긴다.
   * (멈춰 있는 전투가 없는데 '닫기'를 누르면 close() 가 타이틀로 보낸다)
   */
  init(data) {
    this.fromGame = data?.from === 'game';
  }

  create() {
    hiRes(this);
    meta.load();
    if (!this.fromGame) audio.playMusic('lobby'); // 영지에서 연 성탑은 영지 곡 그대로 (2026-11-26)
    this.pos = layoutTree();
    this.selected = 'origin';
    this.zoom = 1;
    this.drag = null;
    this.moved = false;

    // 우주 배경 (2026-11-23 사용자 요청): 16비트 색 픽셀아트 640x360(코드로 새로 그림) — 화면 1920x1080 에서 아트 1px = 3x3 (`docs/drafts/space-bg/space.py`)
    this.add.rectangle(0, 0, GAME_W, GAME_H, 0x12101e).setOrigin(0);
    if (this.textures.exists('space_bg')) this.add.image(0, 0, 'space_bg').setOrigin(0).setScale(SPACE_PX);
    this.createSpaceFx();

    // 트리 (이동·확대되는 컨테이너)
    this.tree = this.add.container(CENTER.x, CENTER.y).setDepth(1);
    this.lines = this.add.graphics();
    this.nodeLayer = this.add.container(0, 0);
    this.ring = this.add.graphics();
    this.tree.add([this.lines, this.nodeLayer, this.ring]);
    this.tweens.add({ targets: this.ring, alpha: 0.35, duration: 500, yoyo: true, repeat: -1 });

    this.createHeader();
    this.createDetail();
    this.createControls();
    this.setupPan();
    this.redraw();
    // 성탑 안내 (2026-12-01): 영지 안내 도중 성탑에 들어오면 — 배울 수 있는 노드가 없으면 '노드 배우기' 단계는 건너뜀
    this.guide = null;
    if (!this.fromGame && meta.guideDone('battle') && !meta.guideDone('lobby') && guidePending('upgrade')) {
      const canLearn = UPGRADES.some((u) => meta.status(u.id) === 'ok');
      const steps = UPGRADE_GUIDE.filter((st) => !st.needsFame || canLearn);
      this.time.delayedCall(700, () => {
        this.guide = new Guide(this, 'upgrade', steps, { depth: 500 }).start();
      });
    }
  }

  // ───────────── 머리 창 ─────────────
  /** 별똥별(28프레임 시트, 오른쪽 위 → 왼쪽 아래) + 반짝이는 십자 별(8프레임) — 트리 뒤(깊이 0), 아트 1px = 화면 3px */
  createSpaceFx() {
    if (!this.textures.exists('space_meteor')) return;
    if (!this.anims.exists('space_meteor')) {
      this.anims.create({ key: 'space_meteor', frames: this.anims.generateFrameNumbers('space_meteor', { start: 0, end: 27 }), frameRate: 25 }); // 40ms × 28
      this.anims.create({ key: 'space_twinkle', frames: this.anims.generateFrameNumbers('space_twinkle', { start: 0, end: 7 }), frameRate: 10 });
    }
    const R = Phaser.Math;
    const snap = (v) => Math.round(v / SPACE_PX) * SPACE_PX; // 아트 픽셀 격자에 맞춤
    // 반짝이는 별: 제자리에서 십자가 커졌다 작아짐 (사이사이 쉬는 시간이 제각각)
    for (let i = 0; i < 14; i++) {
      const st = this.add.sprite(snap(R.Between(20, GAME_W - 20)), snap(R.Between(20, GAME_H - 20)), 'space_twinkle', 0).setDepth(0).setScale(SPACE_PX);
      const blink = () => {
        if (!st.active) return;
        st.play('space_twinkle');
        st.once('animationcomplete', () => this.time.delayedCall(R.Between(600, 3200), blink));
      };
      this.time.delayedCall(R.Between(0, 2500), blink);
    }
    // 별똥별: 0.7~2.4초마다 하나(가끔 둘), 시트 한 바퀴(1.12초) 재생 후 사라짐
    const shoot = () => {
      const m = this.add.sprite(snap(R.Between(GAME_W * 0.2, GAME_W + 60)), snap(R.Between(-40, GAME_H * 0.5)), 'space_meteor', 0);
      m.setOrigin(1, 0).setDepth(0).setScale(SPACE_PX).play('space_meteor');
      m.once('animationcomplete', () => m.destroy());
    };
    const loop = () => {
      shoot();
      if (Math.random() < 0.2) this.time.delayedCall(R.Between(120, 300), shoot);
      this.time.delayedCall(R.Between(700, 2400), loop);
    };
    this.time.delayedCall(300, loop);
  }

  createHeader() {
    const D = 10;
    this.top = screenTop(this, {
      icon: 'tower', title: '성탑', right: [['명성', meta.fame, 0xf2c14e, 'crown']], depth: D,
      // 오른쪽 위 X (2026-12-01): 영지에서 열었으면 영지로 · 전투 중이면 닫고 전투로
      close: () => (this.fromGame ? this.close() : (this.guide?.notify('leave'), dissolveTo(this, 'Lobby')))
    });
    this.fameText = this.top.right[0];
    this.countText = this.top.sub;
    screenDock(this, DOCK.y, DOCK.tab, null, D);
    this.bestText = uiText(this, 24, DOCK.y + 34, '', 13, CSS.sub, 'bold').setOrigin(0, 0.5).setDepth(D);
  }

  // ───────────── 아래 정보 창 ─────────────
  createDetail() {
    const D = 10;
    const y = 61; // 위 여백 = 오른쪽 여백 (2026-11-25 사용자 요청 — 화면에서 재어 맞춤: 위 바 금갈색 선 아래 ~ 창 = 창 오른쪽 ~ 화면 끝)
    const X = SIDE.x;
    const R = SIDE.x + SIDE.w;
    const wrap = { wordWrap: { width: SIDE.w - 40 } };
    panel(this, X, y, SIDE.w, 232, 'card').setDepth(D);
    this.dBranch = uiText(this, X + 20, y + 22, '', 13, CSS.sub, 'bold').setDepth(D);
    this.dName = uiText(this, X + 20, y + 42, '', 20, CSS.ink, 'bold').setDepth(D);
    this.dLevel = uiText(this, R - 20, y + 24, '', 14, CSS.sub, 'bold').setOrigin(1, 0).setDepth(D);
    this.dEffect = uiText(this, X + 20, y + 80, '', 15, CSS.ink, 'bold', wrap).setDepth(D);
    this.dNote = uiText(this, X + 20, y + 130, '', 13, CSS.sub, 'bold', wrap).setDepth(D);
    this.buyBtn = new Button(this, R - 110, y + 188, 168, 44, '강화', () => this.buySelected(), { variant: 'primary', fontSize: 16 }).setDepth(D);
  }

  createControls() {
    const D = 10;
    const by = DOCK.y + 34;
    // 왼쪽: 축소 · 가운데로 · 확대 (2026-11-25 사용자 요청: 바 왼쪽에 붙여) → 그 오른쪽 최고 기록
    const zs = 36;
    const zg = 8;
    const zx = (k) => 24 + zs / 2 + k * (zs + zg);
    new Button(this, zx(0), by, zs, zs, '', () => this.setZoom(this.zoom - 0.2), { variant: 'outline', icon: 'minus' }).setDepth(D);
    new Button(this, zx(1), by, zs, zs, '', () => this.recenter(), { variant: 'outline', icon: 'target' }).setDepth(D);
    new Button(this, zx(2), by, zs, zs, '', () => this.setZoom(this.zoom + 0.2), { variant: 'outline', icon: 'plus' }).setDepth(D);
    this.bestText.setX(zx(2) + zs / 2 + 16);
    // 오른쪽 끝: 영지로 (게임 시작 버튼 없음 — 2026-11-25 사용자 요청) / 전투 중이면 닫고 전투로
    if (this.fromGame) {
      // 전투 중에 연 강화 창: '닫고 전투로' 하나만 — '영지로'를 함께 두면 같은 자리에 겹쳐 그것이 눌려 판이 끝나 버렸다 (2026-11-23 버그 수정)
      this.closeBtn = new Button(this, GAME_W - 24 - 130, by, 260, 44, '닫고 전투로 (ESC)', () => this.close(), { variant: 'primary', fontSize: 16.5 }).setDepth(D);
      this.input.keyboard?.on('keydown-ESC', () => this.close());
    } else {
      this.lobbyBtn = new Button(this, GAME_W - 24 - 80, by, 160, 40, '영지로', () => {
        this.guide?.notify('leave'); // 성탑 안내 (2026-12-01)
        dissolveTo(this, 'Lobby');
      }, { variant: 'outline', icon: 'house', fontSize: 14 }).setDepth(D);
    }
  }

  /** 성탑에서 연 경우: 닫고 전투 재개 (GameScene 이 'resume' 에서 강화 효과를 다시 읽는다) */
  close() {
    if (!this.scene.isPaused('Game')) return dissolveTo(this, 'Lobby'); // 돌아갈 전투가 없으면 영지로
    // 전투 위에 겹친 강화 창: 서서히 사라진 뒤 닫고 전투 재개 (2026-11-23 디졸브)
    dissolveOut(this, () => {
      this.scene.stop();
      this.scene.resume('Game');
    });
  }

  setZoom(z) {
    this.zoom = Phaser.Math.Clamp(z, 0.6, 1.8);
    this.tree.setScale(this.zoom);
    this.clampPan();
  }

  recenter() {
    this.tree.setPosition(CENTER.x, CENTER.y);
    this.setZoom(1);
  }

  get panLim() {
    return 160 + 200 * (this.zoom - 0.6);
  }

  clampPan() {
    const lim = this.panLim;
    this.tree.x = Phaser.Math.Clamp(this.tree.x, CENTER.x - lim, CENTER.x + lim);
    this.tree.y = Phaser.Math.Clamp(this.tree.y, CENTER.y - lim, CENTER.y + lim);
    this.kx?.sync(this.tree.x);
    this.ky?.sync(this.tree.y);
  }

  /** 끌어서 옮기기 — 관성 (2026-11-21): 놓으면 미끄러지고, 끝을 넘기면 고무줄처럼 돌아온다 */
  setupPan() {
    const axis = (key, c) =>
      new Kinetic(this, { min: () => c - this.panLim, max: () => c + this.panLim, value: this.tree[key], onChange: (v) => (this.tree[key] = Math.round(v)) });
    this.kx = axis('x', CENTER.x);
    this.ky = axis('y', CENTER.y);
    this.input.on('pointerdown', (p) => {
      this.moved = this.kx.moving || this.ky.moving; // 미끄러지는 중에 누르면 멈추기만 (노드 선택 안 함)
      if (p.worldY < VIEW.top || p.worldY > VIEW.bottom || p.worldX > VIEW.right) return;
      this.drag = { x: p.worldX, y: p.worldY };
      this.kx.down(p.downTime);
      this.ky.down(p.downTime);
    });
    this.input.on('pointermove', (p) => {
      if (!this.drag || !p.isDown) return;
      const dx = p.worldX - this.drag.x;
      const dy = p.worldY - this.drag.y;
      if (Math.abs(dx) + Math.abs(dy) > 8) this.moved = true;
      if (!this.moved) return;
      this.kx.drag(dx, p.moveTime);
      this.ky.drag(dy, p.moveTime);
    });
    this.input.on('pointerup', (p) => {
      this.drag = null;
      this.kx.up(p.upTime);
      this.ky.up(p.upTime);
    });
    this.input.on('wheel', (_p, _o, _dx, dy) => this.setZoom(this.zoom - Math.sign(dy) * 0.1));
  }

  // ───────────── 트리 그리기 ─────────────
  /** 노드 상태: learned(배움) / max / open(배울 수 있음) / locked */
  nodeState(u) {
    const lv = meta.level(u.id);
    if (lv >= u.max) return 'max';
    if (lv > 0) return 'learned';
    return meta.status(u.id) === 'locked' ? 'locked' : 'open';
  }

  /** 보이는 노드 (2026-11-23 사용자 요청): 부모를 배우기 전의 잠긴 노드는 선·노드 모두 숨긴다 — 배우면 바로 아래 노드가 나타난다 */
  isShown(u) {
    return this.nodeState(u) !== 'locked';
  }

  redraw() {
    this.fameText.setText(`명성 ${meta.fame.toLocaleString()}`);
    const best = meta.data.best;
    this.bestText.setText(`최고 기록 W${best.normal || 0}`);
    const learnedCount = UPGRADES.filter((u) => meta.level(u.id) > 0).length;
    this.countText.setText(`배운 노드 ${learnedCount} / ${UPGRADES.length}`);

    // 연결선
    const L = this.lines;
    L.clear();
    for (const u of UPGRADES) {
      if (!u.parent) continue;
      const a = this.pos[u.parent];
      const b = this.pos[u.id];
      const st = this.nodeState(u);
      if (st === 'locked') continue; // 숨긴 노드
      const color = BRANCH_BY_ID[u.branch].color;
      if (st === 'open') L.lineStyle(2, color, 0.45);
      else L.lineStyle(3, color, 1);
      L.lineBetween(a.x, a.y, b.x, b.y);
    }

    // 노드
    this.nodeLayer.removeAll(true);
    const prev = this.shownIds;
    this.shownIds = new Set();
    for (const u of UPGRADES) {
      if (!this.isShown(u)) continue;
      this.shownIds.add(u.id);
      const parts = this.drawNode(u);
      // 새로 열린 노드는 서서히 나타남 (처음 그릴 때는 바로)
      if (prev && !prev.has(u.id)) {
        for (const o of parts) o.setAlpha?.(0);
        this.tweens.add({ targets: parts.filter((o) => o.setAlpha), alpha: 1, duration: 320, ease: 'Sine.Out' });
      }
    }
    this.drawRing();
    this.refreshDetail();
  }

  drawNode(u) {
    const p = this.pos[u.id];
    const st = this.nodeState(u);
    const color = BRANCH_BY_ID[u.branch].color;
    const g = this.add.graphics();
    const pts = [];
    for (let i = 0; i < 6; i++) {
      const a = Math.PI / 6 + (i * Math.PI) / 3;
      pts.push(new Phaser.Geom.Point(p.x + Math.cos(a) * HEX, p.y + Math.sin(a) * HEX));
    }
    const fill = st === 'locked' ? 0x1a1c2a : st === 'open' ? 0x222a3c : color;
    const stroke = st === 'locked' ? 0x3a3f55 : st === 'max' ? 0xffd36a : st === 'open' ? color : 0xeaf6ff;
    g.fillStyle(0x000000, 0.4).fillPoints(pts.map((q) => new Phaser.Geom.Point(q.x, q.y + 3)), true);
    g.fillStyle(fill, 1).fillPoints(pts, true);
    g.lineStyle(st === 'max' ? 3 : 2, stroke, 1).strokePoints(pts, true);
    const glyphColor = st === 'locked' ? '#4a5068' : st === 'open' ? '#' + color.toString(16).padStart(6, '0') : '#ffffff';
    const t = uiText(this, p.x, p.y, u.glyph, 13, glyphColor, 'bold', st === 'learned' || st === 'max' ? { stroke: '#10101a', strokeThickness: 3 } : {}).setOrigin(0.5);
    const parts = [g, t];
    const lv = meta.level(u.id);
    if (lv > 0) {
      parts.push(
        uiText(this, p.x + HEX - 2, p.y + HEX - 4, st === 'max' ? 'M' : `${lv}`, 10, st === 'max' ? '#ffd36a' : '#ffffff', 'bold', { stroke: '#10101a', strokeThickness: 3 }).setOrigin(0.5)
      );
    }
    const hit = this.add.zone(p.x, p.y, HEX * 2.4, HEX * 2.4).setInteractive({ useHandCursor: true });
    hit.on('pointerup', () => {
      if (this.moved) return;
      audio.click(); // 노드 고르기 클릭음 (2026-11-26)
      this.select(u.id);
    });
    parts.push(hit);
    this.nodeLayer.add(parts);
    return parts;
  }

  drawRing() {
    const p = this.pos[this.selected];
    this.ring.clear().lineStyle(3, 0xffffff, 1).strokeCircle(p.x, p.y, HEX + 7);
  }

  select(id) {
    this.selected = id;
    audio.init();
    this.drawRing();
    this.refreshDetail();
  }

  refreshDetail() {
    const u = UPGRADE_BY_ID[this.selected];
    const br = BRANCH_BY_ID[u.branch];
    const lv = meta.level(u.id);
    const status = meta.status(u.id);
    this.dBranch.setText(`${br.name} 갈래`).setColor(br.css);
    this.dName.setText(u.name);
    this.dLevel.setText(`Lv ${lv} / ${u.max}`);
    const now = lv ? formatEffect(u, lv) : '없음';
    const next = status === 'max' ? '최대' : formatEffect(u, lv + 1);
    this.dEffect.setText(`${u.label}: ${now}  ▶  ${next}`);
    const cost = upgradeCost(u, lv);
    if (status === 'max') {
      this.dNote.setText('최대 레벨').setColor(CSS.gold);
      this.buyBtn.setLabel('MAX').setEnabled(false);
    } else if (status === 'locked') {
      this.dNote.setText(`선행: 「${UPGRADE_BY_ID[u.parent].name}」`).setColor(CSS.red);
      this.buyBtn.setLabel(`잠김 · 명성 ${cost}`).setEnabled(false);
    } else {
      const hint = START_ONLY.has(u.id) ? '판을 시작할 때 적용 (전투 중이면 다음 판부터)' : '즉시 적용';
      this.dNote.setText(status === 'poor' ? `명성 ${cost - meta.fame} 부족` : hint).setColor(status === 'poor' ? CSS.red : CSS.sub);
      this.buyBtn.setLabel(`강화 · 명성 ${cost}`).setEnabled(status === 'ok');
    }
  }

  buySelected() {
    if (meta.buy(this.selected)) {
      audio.levelUp();
      const p = this.pos[this.selected];
      const flash = this.add.circle(p.x, p.y, HEX + 4, 0xffffff, 0.8);
      this.tree.add(flash);
      this.tweens.add({ targets: flash, scale: 2.2, alpha: 0, duration: 380, onComplete: () => flash.destroy() });
      this.redraw();
      this.guide?.notify('learn'); // 성탑 안내 (2026-12-01)
    }
  }

  /** 테스트용: 노드의 화면 좌표 */
  nodeScreenPos(id) {
    const p = this.pos[id];
    return { x: this.tree.x + p.x * this.zoom, y: this.tree.y + p.y * this.zoom };
  }
}
