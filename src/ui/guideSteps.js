// 안내 튜토리얼 단계 (2026-12-01 사용자 결정: 처음 하는 사람을 행동으로 이끄는 튜토리얼 · 조금 더 서술적으로)
//  BATTLE_GUIDE — 완전 처음이면 영지 대신 바로 전투 튜토리얼 스테이지 → 끝나면 진짜 1웨이브
//  LOBBY_GUIDE — 첫 전투를 마치고 영지로 나오면 (성탑에 들렀다 돌아와 이어짐)
//  UPGRADE_GUIDE — 영지 안내 중 성탑에 들어가면
// rect 는 UI 좌표(1280x720). wait 가 있는 단계는 그 행동을 해야 넘어간다 (src/ui/guide.js)
import { GAME_W, GAME_H, FIELD_X, FIELD_Y, FIELD_SIZE } from '../config.js';
import { toUi } from '../systems/hires.js';
import { ROSTER_BY_ID } from '../data/roster.js';
import { HUD } from './Hud.js';

const pad = (r, p = 4) => ({ x: r.x - p, y: r.y - p, w: r.w + p * 2, h: r.h + p * 2 });
const btn = (b, p = 6) => (b ? pad({ x: b.x - b.w / 2, y: b.y - b.h / 2, w: b.w, h: b.h }, p) : null);
const fieldRect = () => pad({ x: toUi(FIELD_X), y: toUi(FIELD_Y), w: toUi(FIELD_SIZE), h: toUi(FIELD_SIZE) }, 8);
const union = (a, b) => {
  const x = Math.min(a.x, b.x);
  const y = Math.min(a.y, b.y);
  return { x, y, w: Math.max(a.x + a.w, b.x + b.w) - x, h: Math.max(a.y + a.h, b.y + b.h) - y };
};

/** 튜토리얼 상점: 덱의 커먼 용병으로 칸을 채운다 (first 가 있으면 그 용병을 앞 칸들에) */
function tutorialShop(s, first = null, copies = 0) {
  const commons = s.deck.filter((id) => ROSTER_BY_ID[id]?.grade === 1 && id !== first);
  const ids = [...Array(copies).fill(first), ...commons].slice(0, 6);
  s.shop = ids.map((id) => ({ id, locked: false, sold: false }));
  s.refreshShop();
}

export const BATTLE_GUIDE = [
  {
    id: 'intro',
    title: '용병단 디펜스',
    text: '어서 오세요, 단장님! 몬스터는 성벽 바깥 길을 따라 빙글빙글 돕니다. 한 바퀴를 돌 때마다 성벽 체력이 깎이고, 0이 되면 패배합니다.\n용병을 사서 성벽 안에 세우고 몬스터를 막아 봅시다.',
    enter: (s) => {
      s.gold = Math.max(s.gold, 200);
      tutorialShop(s);
      s.refreshHud();
    }
  },
  {
    id: 'wall',
    title: '성벽 체력',
    text: '위쪽 노란 막대가 성벽 체력입니다. 웨이브가 지날수록 몬스터가 강해지니, 용병을 꾸준히 키워 성벽을 지켜야 합니다.',
    rect: () => pad(HUD.hp, 6)
  },
  {
    id: 'buy',
    title: '용병 사기',
    text: '아래 상점에 용병 카드 6장이 있습니다. 카드를 눌러 용병을 한 명 사 보세요.\n산 용병은 성벽 안 빈 칸에 바로 들어갑니다. 카드 아래 띠에 이름과 값이 적혀 있습니다.',
    rect: () => pad(HUD.shop, 6),
    wait: 'buy'
  },
  {
    id: 'move',
    title: '자리 옮기기',
    text: '필드의 용병을 끌어서 다른 칸으로 옮겨 보세요.\n바깥 줄(전열)은 몬스터와 가깝고, 가운데 3x3(후열)은 멀리서 싸우는 사수·주술사에게 좋은 자리입니다.',
    rect: fieldRect,
    wait: 'move'
  },
  {
    id: 'star',
    title: '별 승급',
    text: '같은 용병 3명이 모이면 하나로 합쳐지며 별이 오릅니다. 별이 오를수록 능력치와 스킬이 크게 강해집니다.\n상점에 방금 산 용병이 두 장 더 나왔습니다. 둘 다 사 보세요. 필드에는 같은 용병이 한 명만 서므로, 나머지는 잠깐 아래 대기석에서 기다립니다.',
    rect: () => pad(HUD.shop, 6),
    wait: 'starUp',
    after: 900,
    enter: (s) => {
      const first = s.mercs[0]?.char.id;
      if (first) tutorialShop(s, first, 2);
      s.gold = Math.max(s.gold, 100);
      s.refreshHud();
    }
  },
  {
    id: 'synergy',
    title: '시너지',
    text: '용병마다 계열(전사·사수 등) 하나와 출신(북방 부족·왕국 기사단 등) 하나가 있습니다.\n필드에 같은 계열·출신의 서로 다른 용병이 모이면 위쪽 시너지가 켜져 팀 전체가 강해집니다. 상징에 마우스를 올리면 효과를 볼 수 있습니다.',
    rect: () => pad(HUD.syn, 6)
  },
  {
    id: 'reroll',
    title: '리롤',
    text: '원하는 용병이 없으면 리롤(R)로 상점을 새로 채울 수 있습니다. 리롤 버튼을 눌러 보세요.\n리롤 값은 돌릴 때마다 오르고, 웨이브가 끝나면 처음 값으로 돌아갑니다. 카드의 자물쇠로 칸을 잠가 두면 리롤해도 남습니다.',
    rect: (s) => btn(s.hud.rerollBtn),
    wait: 'reroll',
    enter: (s) => {
      s.gold = Math.max(s.gold, 120);
      s.refreshHud();
    }
  },
  {
    id: 'estate',
    title: '영지 레벨',
    text: '영지 레벨 업(E)을 하면 필드에 세울 수 있는 인원이 한 명 늘고(최대 25명), 높은 등급 용병이 나올 확률도 오릅니다. 영지 레벨을 올려 보세요.',
    rect: (s) => btn(s.hud.estateBtn),
    wait: 'estate'
  },
  {
    id: 'wave',
    title: '웨이브 시작',
    text: '평소에는 웨이브 사이 정비 시간 30초가 지나면 다음 웨이브가 옵니다. 준비가 끝났다면 바로 시작(F)으로 앞당길 수 있습니다.\n지금은 연습 웨이브입니다. 바로 시작을 눌러 보세요.',
    rect: (s) => btn(s.hud.nextWaveBtn),
    wait: 'waveStart'
  },
  {
    id: 'watch',
    title: '전투',
    text: '용병은 사거리 안의 몬스터를 알아서 공격합니다. 공격할 때마다 마나가 차고, 가득 차면 스킬을 씁니다.\n몬스터를 모두 잡으면 웨이브가 끝납니다. 배속(1·2·3)으로 빠르게 볼 수도 있습니다.',
    dim: false,
    wait: 'waveClear',
    after: 600
  },
  {
    id: 'select',
    title: '용병 정보',
    text: '필드의 용병을 눌러 보세요. 아래 상점 자리에 그 용병의 능력치·마나·스킬이 나옵니다.\n판매(S)로 용병을 팔면 들인 골드의 70%를 돌려받습니다. 빈 곳을 누르거나 마우스 오른쪽을 누르면 상점으로 돌아갑니다.',
    rect: fieldRect,
    wait: 'select'
  },
  {
    id: 'item',
    title: '아이템',
    text: '정예·보스를 잡거나 대장장이에서 재료를 사면 오른쪽 아래 아이템 띠에 쌓입니다. 방금 받은 숫돌을 필드의 용병에게 끌어다 놓아 보세요.\n같은 용병에게 재료 2개를 끼우면 자동으로 조합됩니다. 용병마다 2칸이고, 한번 장착하면 뺄 수 없으니 신중하게 고르세요.',
    rect: () => union(pad(HUD.bench, 6), fieldRect()),
    wait: 'equip',
    enter: (s) => {
      s.select(null);
      s.giveItem('whet');
    }
  },
  {
    id: 'controls',
    title: '속도·메뉴·강화',
    text: '배속 버튼은 누를 때마다 x1 → x2 → x3 → 정지로 바뀝니다. 키보드 1·2·3은 속도, Space는 정지·다시입니다.\n메뉴(ESC)에서는 소리와 튜토리얼을 설정하고, 강화 버튼으로는 명성을 써서 영구 강화를 배웁니다.',
    rect: () => pad({ x: HUD.small.xs[0] - HUD.small.w / 2, y: HUD.small.y - HUD.small.h / 2, w: HUD.small.xs[2] - HUD.small.xs[0] + HUD.small.w, h: HUD.small.h }, 6)
  },
  {
    id: 'done',
    title: '준비 완료',
    text: '연습은 여기까지입니다! 이제 진짜 1웨이브가 다가옵니다.\n정비 시간 30초 동안 용병을 더 사고 배치를 다듬으세요. 웨이브 중에 산 용병은 대기석으로 갑니다. 행운을 빕니다, 단장님!'
  }
];

/** 영지 메뉴 마름모 자리 (LobbyScene.spots 의 컨테이너 가운데 · 꼭짓점까지 half) */
const spotRect = (s, id) => {
  const c = s.spots?.[id];
  const half = s.spotHalf || 66;
  return c ? pad({ x: c.x - half, y: c.y - half, w: half * 2, h: half * 2 }, 6) : null;
};

export const LOBBY_GUIDE = [
  {
    id: 'intro',
    title: '용병단 영지',
    text: '첫 전투를 마치고 영지로 돌아왔습니다. 수고하셨습니다, 단장님!\n영지에서는 다음 전투를 준비합니다. 용병단을 강하게 만드는 곳을 하나씩 둘러봅시다.'
  },
  {
    id: 'currency',
    title: '명성 · 마정석',
    text: '명성은 웨이브를 버틸 때마다 쌓이고, 성탑에서 영구 강화를 배우는 데 씁니다.\n마정석은 보스를 쓰러뜨리면 얻고, 술집에서 용병을 고용하거나 유물 공방에서 유물을 만들 때 씁니다.',
    rect: () => ({ x: GAME_W - 386, y: 4, w: 336, h: 40 }) // 재화 2칸 (오른쪽 끝은 메뉴 버튼)
  },
  {
    id: 'tower',
    title: '성탑',
    text: '성탑에서는 명성으로 영구 강화 노드를 배웁니다. 성탑을 눌러 들어가 보세요.',
    rect: (s) => spotRect(s, 'tower'),
    wait: 'spot:tower'
  },
  {
    id: 'barracks',
    title: '병영',
    text: '병영에서는 출전 덱을 편성합니다. 전투 상점에는 덱에 넣은 용병만 나옵니다.\n덱은 꼭 30명을 채워야 하고, 레어는 9명·유니크는 3명까지 넣을 수 있습니다.',
    rect: (s) => spotRect(s, 'barracks')
  },
  {
    id: 'tavern',
    title: '술집',
    text: '술집에서는 마정석으로 새 용병을 고용합니다. 3시간마다 새 손님 3명이 찾아옵니다.\n이미 가진 용병을 고용하면 그 용병의 공격력이 강화됩니다.',
    rect: (s) => spotRect(s, 'tent')
  },
  {
    id: 'forge',
    title: '유물 공방',
    text: '유물 공방에서는 마정석 4개로 유물을 하나 만듭니다. 같은 유물이 또 나오면 레벨이 오릅니다.\n장착한 유물은 매 전투 팀 전체에 효과를 줍니다.',
    rect: (s) => spotRect(s, 'forge')
  },
  {
    id: 'deck',
    title: '출전 덱',
    text: '아래 줄은 지금 출전 덱입니다. 좌우로 밀어서 보고, 누르면 병영으로 갑니다.',
    rect: () => ({ x: 4, y: 572, w: GAME_W - 8, h: GAME_H - 576 })
  },
  {
    id: 'go',
    title: '출전',
    text: '준비가 되면 출전(Space)을 눌러 다음 전투를 시작하세요. 이번엔 연습이 아닌 진짜 전투입니다. 행운을 빕니다!',
    rect: (s) => spotRect(s, 'go'),
    wait: 'spot:go'
  }
];

export const UPGRADE_GUIDE = [
  {
    id: 'tree',
    title: '성탑',
    text: '성탑에서는 웨이브를 버티며 모은 명성으로 영구 강화 노드를 배웁니다.\n뿌리에서 공격·경제·전술·방어 네 갈래로 뻗어 나가고, 노드를 배우면 그 아래 노드가 새로 나타납니다.'
  },
  {
    id: 'learn',
    title: '노드 배우기',
    text: '배울 수 있는 노드를 눌러 고른 뒤, 오른쪽 정보 창의 강화 버튼을 눌러 배워 보세요.',
    dim: false,
    wait: 'learn',
    needsFame: true
  },
  {
    id: 'leave',
    title: '영지로',
    text: '배운 강화는 앞으로의 모든 전투에 적용됩니다. 오른쪽 아래 영지로 버튼을 눌러 돌아가 보세요.',
    rect: (s) => btn(s.lobbyBtn),
    wait: 'leave'
  }
];

/** 기능별 팁 중 전투 튜토리얼이 이미 가르친 것 — 튜토리얼을 마치면 본 것으로 */
export const BATTLE_GUIDE_COVERS = ['shop', 'star', 'reserve', 'estate', 'synergy', 'select', 'skill', 'item', 'wave', 'prep', 'next', 'lock'];
