// Duoke chat-list scan for the 30-minute message check (added 2026-10-22; Duoke's main owner is Staff C).
// Run with javascript_tool on the Duoke tab (https://ai.duoke.com/?lang=en#/dk/main/chat) with the
// list view set to "All". It reads the conversation LIST only and never opens a chat.
// Note: Duoke seems to allow one active login per account. Opening Duoke in a second tab or on
// another PC can log this tab out ("logoutType=kicked" in the URL). Check the URL first.
const clean = s => (s || '').replace(/https?:\S+/g, '[link]').replace(/[=?&#]/g, ' ').trim();
const box = document.querySelector('.virtual_list');
if (/\/login/.test(location.hash) || /logoutType=kicked/.test(location.href)) { JSON.stringify({ loggedOut: true }); } else {
// 2026-12-07 (review): stop with a clear message when the list is missing (page still loading or
// Duoke changed its layout). That is NOT the same as "no new messages".
if (!box) throw new Error('Duoke conversation list (.virtual_list) not found: the page is still loading, on another screen, or its layout changed. This scan did NOT run. Do not log it as "nothing new".');
const seen = new Map();
const grab = () => {
  for (const li of document.querySelectorAll('.virtual_list .list > li')) {
    const q = c => clean((li.querySelector('.' + c) || {}).innerText || '');
    const name = q('buyer_name'), shop = q('shop_name');
    if (!name) continue;
    const key = name + ' @ ' + shop;
    if (seen.has(key)) continue;
    seen.set(key, { key, date: q('info_date'), unread: parseInt(q('unread_count')) || 0, preview: q('txt').slice(0, 70) });
  }
};
box.scrollTop = 0; await new Promise(r => setTimeout(r, 600)); grab();
let last = -1, guard = 0;
while (box.scrollTop !== last && guard < 40) { last = box.scrollTop; box.scrollTop += box.clientHeight * 0.8; await new Promise(r => setTimeout(r, 500)); grab(); guard++; }
box.scrollTop = 0;
const rows = [...seen.values()];
const waiting = rows.filter(r => r.unread > 0);
// New since the previous scan (kept in page memory): a waiting chat that wasn't waiting before,
// or whose unread count went up.
const prev = window.__dkPrev || null;
const fresh = prev ? waiting.filter(r => !(r.key in prev) || r.unread > prev[r.key]).map(r => [r.key, r.date, r.unread, r.preview].join(' ~ ')) : [];
window.__dkPrev = Object.fromEntries(waiting.map(r => [r.key, r.unread]));
JSON.stringify({ view: (document.querySelector('.message_type_tabs_wrap') || {}).innerText, scanned: rows.length,
  waiting: waiting.length, baseline: !prev, fresh, now: new Date().toTimeString().slice(0, 5),
  // 2026-12-07 (review): zero rows read means the selectors no longer match, not an empty inbox.
  ...(rows.length === 0 ? { warn: '0 conversations read: the list selectors may be out of date. Treat this scan as FAILED, not as nothing new.' } : {}) });
}
