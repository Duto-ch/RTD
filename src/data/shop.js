// ── 상점 · 영지 레벨 · 별 승급 (룰 v2, 2026-11-20 사용자 결정 — 수치는 가안) ─────────────
// 고용 대신 상점 6칸: 덱 안 캐릭터가 등급 확률에 따라 나오고 골드로 산다. 웨이브가 끝날 때마다(GameScene.refillShopNow) 잠그지 않은 칸이 새로 채워진다.
// 리롤(골드)로 바로 바꿀 수 있고, 잠근 칸은 리롤·갱신에도 남는다 — 잠근 캐릭터의 등급·수만큼 리롤 값이 오른다.
// 영지 레벨(판 안에서 골드로 올림): 놓을 수 있는 인원(Lv1 3명 → Lv10 12명)과 상점 고급 확률이 함께 오른다.
// 같은 캐릭터 3장(같은 별)이 모이면 자동으로 별 승급 (1성 → 2성 → 3성).
import { GRADES, ROSTER_BY_ID } from './roster.js';

export const SHOP = {
  slots: 6,
  unit: 10, // 상점 값 1단위 = 10골드 (등급 값 1·2·3·5 → 10·20·30·50G)
  reroll: 2, // 리롤 기본 2단위
  rerollStep: 1, // 2026-11-22 사용자 결정: 웨이브 안에서 리롤할 때마다 +1단위(10G) — 웨이브가 끝나 상점이 새로 채워지면 처음 값으로 ⚠️ 가안 수치
  rerollWaveStep: 1, // 2026-11-22 사용자 결정: 10웨이브마다 기본 리롤 값 +1단위(10G) — W1~9 20G · W10~19 30G … ⚠️ 가안 수치
  lockExtra: { 1: 1, 2: 1, 3: 2, 4: 4 }, // 잠근 칸 하나마다 리롤 값 + (등급별 단위)
  sellRefund: 0.7, // 판매: 산 값(별 승급에 들어간 장수 포함)의 70%
  maxLevel: 23, // 2026-12-01 사용자 결정: 전투 안 최대 25명 배치(필드 5x5 전부) → Lv23 (이전 Lv10 · 12명)
  reserve: 8, // 대기석 칸 (2026-11-21 사용자 결정: 필드 아래) — 대기석 캐릭터는 공격·시너지·마나 없음, 별 승급에는 센다
  /** 영지 레벨별 놓을 수 있는 인원: Lv1 3명 → Lv10 12명 → Lv23 25명 */
  cap: (lv) => Math.min(25, lv + 2),
  /**
   * 다음 레벨로 올리는 값(골드) — 초반 싸게, 후반 비싸게 = 후반 골드 소비처.
   * Lv10 부터(2026-12-01 추가, 가안 ⚠️)는 한 단계마다 약 1.25배
   */
  levelCost: [20, 40, 70, 110, 170, 260, 400, 650, 1000, 1250, 1550, 1950, 2450, 3050, 3800, 4750, 5950, 7450, 9300, 11600, 14500, 18000], // Lv1→2 … Lv22→23
  /**
   * 영지 레벨별 상점 등급 확률(%) [커먼, 언커먼, 레어, 유니크] — 2026-12-01 사용자 결정: 유니크 최대 10% (이전 Lv10 25%).
   * 유니크를 레벨마다 0.4배로 줄이고 줄인 몫은 레어·언커먼에 반씩. Lv11 부터는 Lv10 확률 그대로 (`shopOdds`)
   */
  odds: [
    [100, 0, 0, 0], [75, 25, 0, 0], [55, 35, 10, 0], [45, 35, 19, 1], [35, 36, 27, 2],
    [26, 37, 34, 3], [19, 34, 42, 5], [13, 32, 49, 6], [9, 28, 55, 8], [6, 26, 58, 10]
  ],
  uniqueMax: 10 // 유니크 확률 상한(%) — 명성 '전설의 계보' 를 더해도 넘지 않는다
};

/** 영지 레벨의 상점 등급 확률(%) — Lv10 위로는 Lv10 그대로 */
export function shopOdds(level) {
  return SHOP.odds[Math.max(1, Math.min(SHOP.odds.length, level)) - 1];
}

/** 캐릭터 한 장의 값(골드) */
export function priceOf(c) {
  return GRADES[c.grade].price * SHOP.unit;
}

/** 리롤 값(골드): 기본 + 잠근 칸마다 등급별 추가 */
/**
 * 리롤 값(골드). rerolls: 이번 웨이브에 돈 내고 돌린 횟수, wave: 지금 웨이브 (10웨이브마다 기본 값이 오른다)
 */
export function rerollCost(slots, { rerolls = 0, wave = 0 } = {}) {
  const locked = slots.filter((s) => s && s.locked && !s.sold);
  const base = SHOP.reroll + Math.floor(Math.max(0, wave) / 10) * SHOP.rerollWaveStep + rerolls * SHOP.rerollStep;
  return (base + locked.reduce((t, s) => t + SHOP.lockExtra[ROSTER_BY_ID[s.id].grade], 0)) * SHOP.unit;
}

/** 영지 레벨 업 값 (최고 레벨이면 null). discount: 명성 강화 할인 비율 */
export function levelUpCost(lv, discount = 0) {
  if (lv >= SHOP.maxLevel) return null;
  return Math.max(1, Math.round(SHOP.levelCost[lv - 1] * (1 - discount)));
}

/**
 * 상점 한 칸 굴리기: 영지 레벨의 등급 확률 → 덱 안 그 등급 캐릭터 중 무작위.
 * 덱에 그 등급이 없으면 가까운 등급(아래 먼저). exclude: 나오면 안 되는 캐릭터 id (이미 3성)
 * bonus: { rareChance, uniqueChance } 명성 강화 — 커먼 확률에서 옮겨 온다
 */
export function rollSlot(deckIds, level, rand = Math.random, exclude = new Set(), bonus = {}) {
  const chars = deckIds.map((id) => ROSTER_BY_ID[id]).filter((c) => c && !exclude.has(c.id));
  if (!chars.length) return null;
  const o = [...shopOdds(level)];
  // 명성 강화: 레어·유니크 확률 +%p (그 등급이 이 레벨에서 나올 수 있을 때만, 커먼에서 뺀다)
  const add = (g, p) => {
    if (o[g - 1] <= 0 || !p) return;
    const v = Math.min(o[0], p * 100);
    o[g - 1] += v;
    o[0] -= v;
  };
  add(3, bonus.rareChance);
  add(4, Math.min(bonus.uniqueChance || 0, Math.max(0, SHOP.uniqueMax - o[3]) / 100));
  let r = rand() * 100;
  let grade = 1;
  for (let g = 1; g <= 4; g++) {
    if (r < o[g - 1]) {
      grade = g;
      break;
    }
    r -= o[g - 1];
    grade = g;
  }
  const order = [grade, ...[3, 2, 1].filter((g) => g < grade), ...[2, 3, 4].filter((g) => g > grade)];
  for (const g of order) {
    const pool = chars.filter((c) => c.grade === g);
    if (pool.length) return pool[Math.floor(rand() * pool.length)];
  }
  return null;
}

/**
 * 상점 새로 채우기: 잠근 칸은 그대로, 나머지는 새로 굴린다 (산 칸도 새로).
 * @returns {{id, locked, sold}[]}
 */
export function refillShop(slots, deckIds, level, rand = Math.random, exclude = new Set(), bonus = {}) {
  const out = [];
  for (let i = 0; i < SHOP.slots; i++) {
    const s = slots[i];
    if (s && s.locked && !s.sold) {
      out.push(s);
      continue;
    }
    const c = rollSlot(deckIds, level, rand, exclude, bonus);
    out.push(c ? { id: c.id, locked: false, sold: false } : null);
  }
  return out;
}

/**
 * 별 승급 대상 찾기: 같은 캐릭터·같은 별이 3장 이상이면 [남길 것, 사라질 것 2장]
 * @param {{char: {id}, star: number}[]} units
 */
export function findStarUp(units, maxStar = 3) {
  const groups = {};
  for (const u of units) {
    if (u.star >= maxStar) continue;
    (groups[`${u.char.id}:${u.star}`] ||= []).push(u);
  }
  for (const g of Object.values(groups)) if (g.length >= 3) return g.slice(0, 3);
  return null;
}
