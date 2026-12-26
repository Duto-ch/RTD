// pixelfx(MIT, https://github.com/patch-gg/pixelfx) 이펙트 → 고도용 시트.
// 실행: node tools/fx_export.mjs <pixelfx 폴더>  → assets/pfx/*.png + data/pfx.json
// 시트 = 프리멀티 알파: rgb = 색×알파 + 빛, a = 색의 알파 → 고도에서 BLEND_MODE_PREMULT_ALPHA 하나로 색과 빛 번짐이 함께 나온다
import { writeFileSync, mkdirSync, rmSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const PF = process.argv[2];
const OUT = join(dirname(fileURLToPath(import.meta.url)), '..');
const { loadEffect, renderFrames } = await import(pathToFileURL(join(PF, 'tools/lib/fxlib.mjs')));
const { encodePNG } = await import(pathToFileURL(join(PF, 'tools/lib/png.mjs')));
const { PAL } = await import(pathToFileURL(join(PF, 'src/core/index.js')));

const RED = ['#2a0a10', '#5e1420', '#9c2430', '#d8443c', '#ff7a4a', '#ffb870', '#fff0c8'];
const BLUE = ['#0a1230', '#16285e', '#24489c', '#3a78d8', '#62b0ff', '#a8e0ff', '#f0fcff'];
const VIOLET = ['#160a2a', '#34145e', '#5c249c', '#8a44d8', '#b87aff', '#e0b8ff', '#fbf0ff'];
const GOLD = ['#2a1a08', '#5e3a10', '#9c6418', '#d89a2c', '#ffcc4a', '#ffe890', '#fffbe0'];
const GREY = ['#101014', '#2a2a34', '#4c4c5c', '#7c7c90', '#b0b0c4', '#dcdce8', '#ffffff'];
// 이름: [id, fps, 옵션, 최대 초]
const LIST = {
  // 적 생물 (반복)
  m_slime: ['critters/slime', 15], m_slime_red: ['critters/slime', 15, { palette: RED }], m_slime_blue: ['critters/slime', 15, { palette: BLUE }], m_slime_gold: ['critters/slime', 15, { palette: GOLD }],
  m_bat: ['critters/bat', 15], m_frog: ['critters/frog', 15], m_ghost: ['critters/ghost', 12], m_eye: ['critters/eyeball', 12],
  m_jelly: ['critters/jellyfish', 12], m_snake: ['critters/snake', 12], m_skull: ['critters/flying-skull', 15, { floor: false }], m_wisp: ['critters/wisp', 15], m_butterfly: ['critters/butterfly', 15],
  // 타격
  spark: ['impacts/hit-spark', 30], blunt: ['impacts/blunt-hit', 24], crit: ['impacts/crit-hit', 30], block: ['impacts/shield-block', 24], slam: ['impacts/ground-slam', 24],
  slash: ['melee/sword-slash', 30], slash_red: ['melee/sword-slash', 30, { palette: RED }], slash_gold: ['melee/sword-slash', 30, { palette: GOLD }], slash2: ['melee/double-slash', 30], claw: ['melee/claw-swipe', 30], thrust: ['melee/thrust', 30],
  cleave: ['melee/heavy-cleave', 24], hammer: ['melee/hammer-smash', 24], spin: ['melee/spin-slash', 30],
  // 폭발·불·얼음·번개
  boom: ['explosions/small-explosion', 20, {}, 1.6], pow: ['explosions/cartoon-pow', 24], firework: ['explosions/firework-burst', 20], smoke: ['explosions/smoke-bomb', 15, {}, 1.8],
  fireball: ['fire/fireball', 20], firering: ['fire/fire-ring', 20, {}, 1.6], pillar: ['fire/flame-pillar', 20, {}, 1.8], meteor: ['fire/meteor', 20, {}, 2.0], torch: ['fire/torch', 12],
  nova: ['ice/frost-nova', 20, {}, 1.8], spikes: ['ice/ice-spikes', 20], lance: ['ice/ice-lance', 20], snowburst: ['ice/snowflake-burst', 20], freeze: ['ice/freeze', 20, {}, 1.8],
  zap: ['lightning/zap-hit', 24], strike: ['lightning/lightning-strike', 24, {}, 1.4], thunder: ['lightning/thunderclap', 24],
  // 신성·어둠·자연·비전
  heal: ['holy/heal-aoe', 20], smite: ['holy/smite', 20], hpillar: ['holy/holy-pillar', 20], bless: ['holy/blessing', 15], resurrect: ['holy/resurrection', 20, {}, 2.2], bubble: ['holy/divine-shield', 12],
  darkboom: ['shadow/dark-explosion', 20, {}, 1.8], sigil: ['shadow/hex-sigil', 20], tendril: ['shadow/shadow-tendrils', 20], lifesteal: ['shadow/life-steal', 20],
  bloom: ['nature/healing-bloom', 20], root: ['nature/root-snare', 20], thorns: ['nature/thorns', 20], spore: ['nature/spore-burst', 20, {}, 1.6], espike: ['nature/earth-spike', 20, {}, 1.6], leafstorm: ['nature/leaf-storm', 15],
  starfall: ['arcane/star-fall', 24], mburst: ['arcane/mana-burst', 24], mcircle: ['arcane/magic-circle-cast', 20], rune: ['arcane/rune-circle', 12], missiles: ['arcane/arcane-missiles', 24], timestop: ['arcane/time-stop', 20],
  // 등장·보상
  poof: ['spawn/poof', 24], portal: ['spawn/spawn-portal', 20], summon: ['spawn/summon-rise', 20, {}, 2.0], soul: ['spawn/soul-rise', 15],
  levelup: ['ui/level-up', 24], confetti: ['ui/confetti', 20], coins: ['ui/coin-collect', 20], coinspin: ['pickups/coin-spin', 15], collect: ['pickups/collect-burst', 24], beam: ['pickups/loot-beam', 12],
};

rmSync(join(OUT, 'assets/pfx'), { recursive: true, force: true });
mkdirSync(join(OUT, 'assets/pfx'), { recursive: true });
const only = process.argv.slice(3);
const meta = {};
for (const [name, [id, fps, options, maxT]] of Object.entries(LIST)) {
  if (only.length && !only.includes(name)) continue;
  const fx = await loadEffect(id);
  const r = renderFrames(fx, { fps, options, actor: false, bg: 'none' });
  let frames = r.frames;
  if (maxT) frames = frames.slice(0, Math.ceil(maxT * fps));
  // 끝쪽 빈 프레임 버리기
  const empty = (f) => f.raw.every((c) => c >>> 24 === 0) && f.light.every((c) => (c & 0xffffff) === 0);
  while (frames.length > 1 && empty(frames[frames.length - 1])) frames.pop();
  let x0 = r.w, y0 = r.h, x1 = 0, y1 = 0;
  for (const f of frames) for (let i = 0; i < f.raw.length; i++) {
    const l = f.light[i];
    if (f.raw[i] >>> 24 > 20 || (l & 255) > 14 || ((l >>> 8) & 255) > 14 || ((l >>> 16) & 255) > 14) {
      const x = i % r.w, y = (i / r.w) | 0;
      if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
    }
  }
  const w = x1 - x0 + 1, h = y1 - y0 + 1, n = frames.length, cols = Math.max(1, Math.min(n, Math.floor(2048 / w)));
  const W = cols * w, H = Math.ceil(n / cols) * h, out = new Uint8ClampedArray(W * H * 4);
  frames.forEach((f, k) => {
    const ox = (k % cols) * w, oy = ((k / cols) | 0) * h;
    // 끝을 자른 이펙트는 마지막 30%를 서서히 사라지게
    const fade = maxT && k > n * 0.7 ? 1 - (k - n * 0.7) / (n * 0.3) : 1;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = (y + y0) * r.w + x + x0, c = f.raw[i], l = f.light[i], a = ((c >>> 24) / 255) * fade, j = ((oy + y) * W + ox + x) * 4;
      out[j] = (c & 255) * a + (l & 255) * fade;
      out[j + 1] = ((c >>> 8) & 255) * a + ((l >>> 8) & 255) * fade;
      out[j + 2] = ((c >>> 16) & 255) * a + ((l >>> 16) & 255) * fade;
      out[j + 3] = a * 255;
    }
  });
  writeFileSync(join(OUT, `assets/pfx/${name}.png`), encodePNG(W, H, out));
  const [ox, oy] = fx.meta.origin;
  meta[name] = { w, h, n, cols, fps, loop: !!fx.meta.loop, ax: ox - x0, ay: oy - y0 };
}
if (!only.length) writeFileSync(join(OUT, 'data/pfx.json'), JSON.stringify(meta));
console.log(Object.keys(meta).length, 'sheets');
