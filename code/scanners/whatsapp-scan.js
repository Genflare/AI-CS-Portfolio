// WhatsApp Web chat-list scan for the 30-minute message check. Run by the WhatsApp check session
// (<OEM brand> Chrome) and, from its own copy, by the Skincare session (Skincare Chrome). Keep the two copies identical.
// Paste this into javascript_tool on the WhatsApp Web tab. It reads the chat LIST only:
// it never opens a chat, so nothing is marked read. Returns JSON with waiting chats.

// ---- Edit these for your own setup ----
// Chat labels that say which staff member handles a chat, e.g. "STAFF A HANDLE".
const HANDLER = /\bSTAFF ?[A-D]\s+HANDLE\b/i;
// Opening lines of your own welcome template, so chats that already got it aren't flagged.
const TEMPLATE = /Got a product idea|Welcome to <OEM brand>|FREE quotation/i;
// ----------------------------------------

const pane = document.querySelector('#pane-side');
// 2026-12-07 (review): stop with a clear message when the chat list is missing (logged out, QR
// screen, still loading, or WhatsApp changed its layout). That is NOT the same as "no new messages".
if (!pane) throw new Error('WhatsApp Web chat list (#pane-side) not found: the page is logged out, showing the QR code, still loading, or its layout changed. This scan did NOT run. Do not log it as "nothing new".');
const seen = new Map();
const clean = s => (s || '').replace(/https?:\S+/g, '[link]').replace(/[=?&#]/g, ' ').trim();
const grab = () => {
  for (const row of pane.querySelectorAll('[role="listitem"], [role="row"]')) {
    const titleEl = row.querySelector('span[title]');
    const name = clean(titleEl ? titleEl.getAttribute('title') : '');
    if (!name || seen.has(name)) continue;
    const parts = row.innerText.split('\n').map(s => s.trim()).filter(Boolean);
    // Off-screen rows render blank (since 2026-10-21); skip them so they're read once visible.
    if (parts.length < 2) continue;
    const time = parts.find(p => /^(\d{1,2}:\d{2}\s?(AM|PM)?|Yesterday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday|\d{1,2}\/\d{1,2}\/\d{2,4})$/i.test(p)) || '';
    const um = parts.find(p => /^\d+ unread message/.test(p));
    const unread = um ? parseInt(um) : 0;
    // "We spoke last" = a sent/delivered/read tick. Old markup: data-icon; new (2026-10-21): SVG <title> like "wds-ic-read".
    const TICK = /wds-ic-(read|delivered|sent|pending|check|dblcheck|msg)|^(msg|status)-(check|dblcheck|time)/;
    const ours = !!row.querySelector('[data-icon^="msg-check"], [data-icon^="msg-dblcheck"], [data-icon="msg-time"], [data-icon^="status-dblcheck"], [data-icon^="status-check"]')
      || [...row.querySelectorAll('svg title')].some(t => TICK.test(t.textContent.trim()));
    const labels = parts.filter(p => /^[A-Z0-9 ()&\/\-]{4,}$/.test(p) && !/^\d/.test(p));
    const handler = ((labels.join(' ').match(HANDLER) || [''])[0]).toUpperCase().replace(/STAFF ?([A-D])/, 'STAFF $1');
    const other = clean(labels.filter(l => !HANDLER.test(l)).join(', '));
    // Last-message preview: the longest remaining line that isn't the name, time, badge or a label.
    const preview = clean(parts.filter(p => p !== name && p !== time && !/^\d+( unread message.*)?$/.test(p) && !labels.includes(p))
      .sort((a, b) => b.length - a.length)[0] || '').slice(0, 90);
    seen.set(name, { name, time, unread, ours, handler: handler || 'UNASSIGNED', other, preview });
  }
};
pane.scrollTop = 0; await new Promise(r => setTimeout(r, 600)); grab();
let last = -1, guard = 0;
while (pane.scrollTop !== last && guard < 200) { last = pane.scrollTop; pane.scrollTop += pane.clientHeight * 0.8; await new Promise(r => setTimeout(r, 450)); grab(); guard++; }
pane.scrollTop = 0;
// "Recent" = the last 3 days: today (a clock time), "Yesterday", or the weekday name of 2 days ago.
// The weekday is computed, so the window doesn't shift at midnight. (On a Monday it also keeps
// Saturday and Friday, so weekend messages count.)
const DAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const back = n => DAYS[(new Date().getDay() + 7 - n) % 7];
const recentDays = [back(2)].concat(new Date().getDay() === 1 ? [back(3)] : []);
// 2026-12-07: today's chats show a clock time, "2:05 PM" on a 12-hour phone or "14:05" on a 24-hour one.
const recent = t => /^\d{1,2}:\d{2}/.test(t) || /Yesterday/i.test(t) || recentDays.includes(t);
const waiting = [...seen.values()].filter(r => r.unread > 0 || (!r.ours && recent(r.time)));
// Diff against the previous scan kept in page memory (window.__prev). Only chats that are new
// or newly waiting are returned in `fresh`. After a page reload there's no previous scan, so
// this run becomes the baseline and `fresh` is empty (`baseline: true`).
const by = {};
for (const r of waiting) (by[r.handler] = by[r.handler] || []).push(r);
const prev = window.__prev || null;
const prevAt = window.__prevAt || 0;
// A row only counts as new if it has unread messages or its last activity is after the
// previous scan. That filters out rows the previous scroll simply missed.
const after = t => { const m = /^(\d{1,2}):(\d{2})\s?(AM|PM)?$/i.exec(t || ''); if (!m) return false;
  let h = +m[1] % 12; if (/PM/i.test(m[3] || '')) h += 12; if (!m[3] && +m[1] >= 12) h = +m[1];
  const d = new Date(); d.setHours(h, +m[2], 0, 0); return d.getTime() > prevAt - 60000; };
const fresh = {};
if (prev) for (const [h, rows] of Object.entries(by)) {
  const before = new Set(prev[h] || []);
  const add = rows.filter(r => !before.has(r.name) && (r.unread > 0 || after(r.time))).map(r => [r.name, r.time, r.unread, r.other].join(' ~ '));
  if (add.length) fresh[h] = add;
}
// Possible new enquiries that missed the template: new since the last scan, no HANDLE label,
// customer spoke last, and the preview isn't the bot greeting or Staff A's template. Personas
// re-read the chat before offering the template, so a false positive costs nothing.
const enquiries = prev ? waiting.filter(r => r.handler === 'UNASSIGNED' && !r.ours && !TEMPLATE.test(r.preview)
  && !(prev.UNASSIGNED || []).includes(r.name) && (r.unread > 0 || after(r.time)))
  .map(r => [r.name, r.time, r.unread, r.preview].join(' ~ ')) : [];
window.__prev = Object.fromEntries(Object.entries(by).map(([h, rows]) => [h, rows.map(r => r.name)]));
window.__prevAt = Date.now();
JSON.stringify({ scanned: seen.size, waiting: waiting.length, baseline: !prev,
  counts: Object.fromEntries(Object.entries(by).map(([k, v]) => [k, v.length])), fresh, enquiries,
  // 2026-12-07 (review): zero rows read means the selectors no longer match, not an empty inbox.
  ...(seen.size === 0 ? { warn: '0 chats read: the list selectors may be out of date. Treat this scan as FAILED, not as nothing new.' } : {}) });
