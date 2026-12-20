// Shared kit for the Kashayam theme boards: icons, sample data, phone frame, board layout.
const P = {
  home: '<path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V20a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1V9.5"/>',
  calendar: '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 10h18"/>',
  leaf: '<path d="M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.48 19 2c1 2 2 4.18 2 8 0 5.5-4.78 10-10 10Z"/><path d="M2 21c0-3 1.85-5.36 5.08-6C9.5 14.52 12 13 13 12"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
  bag: '<path d="M6 7h12l1 14H5L6 7Z"/><path d="M9 7a3 3 0 0 1 6 0"/>',
  search: '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  bell: '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/>',
  sunrise: '<path d="M12 2v6M4.9 10.9l1.4 1.4M2 18h2M20 18h2M17.7 12.3l1.4-1.4M22 22H2M8 6l4-4 4 4M16 18a4 4 0 0 0-8 0"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M6.3 17.7l-1.4 1.4M19.1 4.9l-1.4 1.4"/>',
  moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
  check: '<path d="M20 6 9 17l-5-5"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  chevR: '<path d="m9 18 6-6-6-6"/>',
  back: '<path d="m15 18-6-6 6-6"/>',
  play: '<path d="M7 4v16l13-8Z"/>',
  pause: '<path d="M8 5v14M16 5v14"/>',
  reset: '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>',
  filter: '<path d="M3 6h18M7 12h10M10 18h4"/>',
  scan: '<path d="M3 7V5a2 2 0 0 1 2-2h2M17 3h2a2 2 0 0 1 2 2v2M21 17v2a2 2 0 0 1-2 2h-2M7 21H5a2 2 0 0 1-2-2v-2M7 12h10"/>',
  droplet: '<path d="M12 2.7 6.3 9.2a8 8 0 1 0 11.4 0Z"/>',
  thermo: '<path d="M14 4v10.5a4 4 0 1 1-4 0V4a2 2 0 0 1 4 0Z"/>',
  flame: '<path d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.07-2.14-.22-4.05 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.15.43-2.29 1-3a2.5 2.5 0 0 0 2.5 2.5Z"/>',
  package: '<path d="M21 8 12 3 3 8v8l9 5 9-5V8Z"/><path d="m3 8 9 5 9-5M12 13v8"/>',
  star: '<path d="m12 3 2.6 5.6 6.1.7-4.5 4.2 1.2 6L12 16.6 6.6 19.5l1.2-6L3.3 9.3l6.1-.7Z"/>',
  truck: '<path d="M3 6h11v10H3zM14 9h4l3 3v4h-7"/><circle cx="7" cy="18" r="2"/><circle cx="17" cy="18" r="2"/>',
  cup: '<path d="M4 8h13v6a5 5 0 0 1-5 5H9a5 5 0 0 1-5-5V8Z"/><path d="M17 10h1.5a2.5 2.5 0 0 1 0 5H17M8 2v3M12 2v3"/>',
  timer: '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2 2M10 2h4"/>',
  shield: '<path d="M12 3 4 6v6c0 5 3.5 8 8 9 4.5-1 8-4 8-9V6l-8-3Z"/><path d="m9 12 2 2 4-4"/>',
  grid: '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
  heart: '<path d="M19 14c1.5-1.5 3-3.2 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.8 0-3 .5-4.5 2-1.5-1.5-2.7-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4 3 5.5l7 7Z"/>',
  more: '<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/>',
  edit: '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/>',
};
function ic(name, size = 20, sw = 1.8, extra = '') {
  return `<svg ${extra} width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round">${P[name]}</svg>`;
}

const IMG = '../assets/herbs/';
const HERBS = [
  { id: 'tulsi', name: 'Tulsi', local: 'Holy basil', latin: 'Ocimum tenuiflorum', part: 'Leaf powder', cat: 'Leaves' },
  { id: 'methi', name: 'Methi', local: 'Fenugreek', latin: 'Trigonella foenum-graecum', part: 'Seed powder', cat: 'Seeds' },
  { id: 'peepal', name: 'Peepal', local: 'Sacred fig', latin: 'Ficus religiosa', part: 'Leaf powder', cat: 'Leaves' },
  { id: 'turmeric', name: 'Haldi', local: 'Turmeric', latin: 'Curcuma longa', part: 'Root powder', cat: 'Roots' },
  { id: 'betel', name: 'Vettilai', local: 'Betel leaf', latin: 'Piper betle', part: 'Leaf powder', cat: 'Leaves' },
  { id: 'ginger', name: 'Sukku', local: 'Dry ginger', latin: 'Zingiber officinale', part: 'Root powder', cat: 'Roots' },
];
const img = id => IMG + id + '.jpg';
HERBS.forEach(h => h.type = { Leaves: 'Leaf', Seeds: 'Seed', Roots: 'Root' }[h.cat]);

const SLOTS = [
  { key: 'm', label: 'Morning', time: '7:00 AM', meal: 'Before breakfast', blend: 'Tulsi & Peepal blend', herb: 'tulsi', status: 'done', icon: 'sunrise' },
  { key: 'a', label: 'Afternoon', time: '1:00 PM', meal: 'After lunch', blend: 'Methi seed powder', herb: 'methi', status: 'due', icon: 'sun' },
  { key: 'e', label: 'Evening', time: '6:00 PM', meal: 'Before dinner', blend: 'Haldi & Sukku blend', herb: 'turmeric', status: 'next', icon: 'moon' },
];

const PLANS = [
  { name: 'Starter', days: 15, sachets: 45, price: '₹850', per: '₹57/day', note: 'Try the routine' },
  { name: 'Monthly', days: 30, sachets: 90, price: '₹1,500', per: '₹50/day', note: 'Most popular', pop: true },
  { name: 'Extended', days: 60, sachets: 180, price: '₹2,850', per: '₹48/day', note: 'Save 5%' },
  { name: 'Complete', days: 90, sachets: 270, price: '₹4,050', per: '₹45/day', note: 'Save 10%' },
];

const STEPS = [
  'Tear open today’s afternoon sachet',
  'Add the powder to 150 ml hot water (80–90 °C)',
  'Stir well and let it rest for 3 minutes',
  'Sip warm. Mark it complete when done',
];

// Android status bar + gesture bar
function sb(color = '#111') {
  return `<div class="k-sb" style="color:${color}"><span>9:41</span><span class="k-sb-r">
  <svg width="16" height="12" viewBox="0 0 16 12" fill="currentColor"><rect x="0" y="8" width="3" height="4" rx=".6"/><rect x="4.3" y="5.5" width="3" height="6.5" rx=".6"/><rect x="8.6" y="3" width="3" height="9" rx=".6"/><rect x="12.9" y="0" width="3" height="12" rx=".6"/></svg>
  <svg width="15" height="12" viewBox="0 0 24 18" fill="currentColor"><path d="M12 18 0 5.5C3.3 2.1 7.5 0 12 0s8.7 2.1 12 5.5Z"/></svg>
  <svg width="24" height="12" viewBox="0 0 26 13" fill="none" stroke="currentColor"><rect x=".5" y=".5" width="22" height="12" rx="3.5" opacity=".5"/><rect x="2.5" y="2.5" width="15" height="8" rx="2" fill="currentColor" stroke="none"/><path d="M24.5 4.5v4" stroke-width="1.6" stroke-linecap="round" opacity=".5"/></svg>
  </span></div>`;
}
function gb(color = 'rgba(0,0,0,.85)') {
  return `<div class="k-gb"><i style="background:${color}"></i></div>`;
}

const KIT_CSS = `
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:1760px}
body{-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility}
.board{width:1760px;min-height:1090px;padding:44px 60px 34px;position:relative}
.board-h{display:flex;justify-content:space-between;align-items:flex-end;margin-bottom:34px}
.board-n{font:600 13px/1 'Inter',system-ui,sans-serif;letter-spacing:.18em;text-transform:uppercase;opacity:.6;margin-bottom:10px}
.board-t{font-size:44px;line-height:1.05}
.board-d{font:400 15px/1.5 'Inter',system-ui,sans-serif;opacity:.7;margin-top:10px;max-width:640px}
.board-meta{display:flex;gap:28px;align-items:flex-end;font-family:'Inter',system-ui,sans-serif}
.sw{display:flex;gap:10px}
.sw div{text-align:center;font:500 10.5px/1.3 'Inter',sans-serif;opacity:.85}
.sw b{display:block;width:44px;height:44px;border-radius:12px;margin-bottom:6px;box-shadow:inset 0 0 0 1px rgba(0,0,0,.1)}
.fonts{font:400 12.5px/1.6 'Inter',sans-serif;opacity:.75;text-align:right}
.fonts strong{font-weight:600;opacity:1}
.phones{display:flex;gap:40px;justify-content:center}
.ph-wrap{text-align:center}
.phone{width:380px;height:800px;border-radius:50px;background:#0b0b0b;padding:10px;box-shadow:0 30px 60px -20px rgba(0,0,0,.35),0 0 0 1.5px rgba(255,255,255,.08) inset}
.screen{width:360px;height:780px;border-radius:40px;overflow:hidden;position:relative;text-align:left}
.ph-label{font:500 13px/1 'Inter',sans-serif;margin-top:18px;opacity:.65;letter-spacing:.02em}
.board-f{font:400 11.5px/1 'Inter',sans-serif;opacity:.5;margin-top:22px;text-align:center}
.k-sb{position:absolute;top:0;left:0;right:0;height:34px;display:flex;justify-content:space-between;align-items:center;padding:4px 26px 0;font:600 13px/1 'Inter',sans-serif;z-index:20}
.k-sb-r{display:flex;gap:6px;align-items:center}
.k-sb::after{content:'';position:absolute;left:50%;top:9px;width:18px;height:18px;margin-left:-9px;border-radius:50%;background:#0b0b0b}
.k-gb{position:absolute;bottom:0;left:0;right:0;height:22px;display:flex;justify-content:center;align-items:center;z-index:30}
.k-gb i{width:108px;height:4px;border-radius:4px;display:block}
.cover{background-size:cover;background-position:center}
`;

function renderBoard(o) {
  const st = document.createElement('style');
  st.textContent = KIT_CSS;
  document.head.prepend(st);
  document.body.style.background = o.boardBg;
  document.body.style.color = o.boardInk;
  document.body.innerHTML = `
  <div class="board">
    <div class="board-h">
      <div>
        <div class="board-n">Kashayam · ${o.series || 'Theme ' + o.num + ' of 5'}</div>
        <div class="board-t" style="font-family:${o.titleFont}">${o.name}</div>
        <div class="board-d">${o.tagline}</div>
      </div>
      <div class="board-meta">
        <div class="fonts">${o.fonts}</div>
        <div class="sw">${o.swatches.map(s => `<div><b style="background:${s[0]}"></b>${s[1]}<br>${s[0]}</div>`).join('')}</div>
      </div>
    </div>
    <div class="phones">
      ${o.screens.map(s => `<div class="ph-wrap"><div class="phone"><div class="screen">${s.html}</div></div><div class="ph-label">${s.label}</div></div>`).join('')}
    </div>
    <div class="board-f">UI theme exploration · sample data and prices · herb photos: Wikimedia Commons (see assets/herbs/CREDITS.txt)</div>
  </div>`;
}
