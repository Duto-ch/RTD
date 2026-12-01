// 경고음 시안 렌더 (2026-12-01): 빌드 + `npx vite preview --port 4173` 를 띄운 뒤 `node docs/drafts/sound/deny/render.cjs`
// 인자: [아무 이름, 시각] JSON · 파일 이름 — 지금은 결정된 audio.deny() 하나만 렌더 (시안 기록은 README)
// 게임의 audio 클래스를 OfflineAudioContext 로 새로 만들어 이어 붙여 렌더 → <이름>.mp3 (미리 듣기용으로 +10dB)
const { chromium } = require('playwright');
const { writeFileSync } = require('fs');
const { execSync } = require('child_process');
const out = __dirname;
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  await p.goto('http://localhost:4173/');
  await p.waitForFunction(() => window.__rtd?.audio, null, { timeout: 30000 });
  const plan = JSON.parse(process.argv[2] || '[["a",0],["a",0.6],["b",1.6],["b",2.2],["c",3.2],["c",3.8]]');
  const name = process.argv[3] || 'deny_sampler';
  const b64 = await p.evaluate(async (plan) => {
    const SR = 44100;
    const off = new OfflineAudioContext(1, Math.ceil(SR * (plan[plan.length - 1][1] + 0.8)), SR);
    let T = 0;
    const ctx = new Proxy(off, { get: (o, k) => (k === 'currentTime' ? T : typeof o[k] === 'function' ? o[k].bind(o) : o[k]) });
    const real = window.AudioContext;
    window.AudioContext = function () { return ctx; };
    const a = new window.__rtd.audio.constructor();
    a.muted = false;
    a.init();
    window.AudioContext = real;
    for (const [k, at] of plan) { T = at; a.last = {}; a.deny(k); }
    const buf = await off.startRendering();
    const d = buf.getChannelData(0);
    const pcm = new Int16Array(d.length);
    for (let i = 0; i < d.length; i++) pcm[i] = Math.max(-1, Math.min(1, d[i])) * 32767;
    let s = '';
    const u8 = new Uint8Array(pcm.buffer);
    for (let i = 0; i < u8.length; i += 0x8000) s += String.fromCharCode(...u8.subarray(i, i + 0x8000));
    return btoa(s);
  }, plan);
  writeFileSync(out + '/deny.raw', Buffer.from(b64, 'base64'));
  execSync(`ffmpeg -y -loglevel error -f s16le -ar 44100 -ac 1 -i "${out}/deny.raw" -af volume=10dB -b:a 128k "${out}/${name}.mp3" && rm "${out}/deny.raw"`);
  await b.close();
  console.log('ok');
})();
