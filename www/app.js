'use strict';
/* O2-GYM — إدارة مشتركي الصالة الرياضية (PWA، البيانات محفوظة محلياً على الجهاز) */

const KEY = 'o2gym.members.v1';
const SKEY = 'o2gym.settings.v1';

/* ---------- أدوات التاريخ ---------- */
const pad = n => String(n).padStart(2, '0');
const fmt = d => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
const parse = s => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); };
const today = () => fmt(new Date());
function addMonths(s, n) {
  const d = parse(s), day = d.getDate();
  d.setDate(1); d.setMonth(d.getMonth() + n);
  const last = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
  d.setDate(Math.min(day, last));
  return fmt(d);
}
const daysLeft = end => Math.round((parse(end) - parse(today())) / 864e5);
const show = s => s.replace(/-/g, '/');

/* ---------- التخزين ---------- */
const load = (k, def) => { try { return JSON.parse(localStorage.getItem(k)) ?? def; } catch (e) { return def; } };
let members = load(KEY, []);
let settings = Object.assign({ warnDays: 3 }, load(SKEY, {}));
const save = () => { localStorage.setItem(KEY, JSON.stringify(members)); };
const saveSettings = () => localStorage.setItem(SKEY, JSON.stringify(settings));

/* ---------- الحالة ---------- */
function status(m) {
  const d = daysLeft(m.end);
  if (d < 0) return { k: 'bad', t: 'منتهي', d };
  if (d <= settings.warnDays) return { k: 'warn', t: d === 0 ? 'ينتهي اليوم' : 'قارب الانتهاء', d };
  return { k: 'ok', t: 'فعّال', d };
}
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const uid = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 6);
const monthsLabel = n => ({ 1: 'شهر', 2: 'شهران', 12: 'سنة' }[n] || n + ' أشهر');

function toast(msg) {
  const t = $('#toast'); t.textContent = msg; t.hidden = false;
  clearTimeout(toast.t); toast.t = setTimeout(() => t.hidden = true, 2200);
}

/* ---------- التنقل ---------- */
function go(v) {
  $$('.view').forEach(x => x.classList.toggle('active', x.id === 'view-' + v));
  $$('.tab').forEach(x => x.classList.toggle('on', x.dataset.v === v));
  window.scrollTo(0, 0);
  if (v === 'alerts') renderAlerts();
}
$$('.tab').forEach(b => b.onclick = () => go(b.dataset.v));

/* ---------- قائمة المشتركين ---------- */
let filter = 'all';
$$('#filters .chip').forEach(c => c.onclick = () => {
  filter = c.dataset.f;
  $$('#filters .chip').forEach(x => x.classList.toggle('on', x === c));
  renderList();
});
$('#search').oninput = renderList;

function memberCard(m) {
  const s = status(m);
  const left = s.d < 0 ? `انتهى منذ ${-s.d} يوم` : s.d === 0 ? 'ينتهي اليوم' : `متبقي ${s.d} يوم`;
  return `<div class="card member" data-id="${m.id}">
    <div class="m-head" data-open="${m.id}">
      <div class="avatar">${esc(m.name.trim().charAt(0))}</div>
      <div class="m-info"><div class="m-name">${esc(m.name)}</div><div class="m-phone">${esc(m.phone || 'بدون رقم')}</div></div>
      <span class="badge ${s.k}">${s.t}</span>
    </div>
    <div class="dates">
      <div><small>تاريخ الاشتراك</small><b>${show(m.start)}</b></div>
      <div><small>تاريخ النفاذ (${left})</small><b>${show(m.end)}</b></div>
    </div>
    <button class="btn primary sm" data-renew="${m.id}">🔄 تجديد الاشتراك</button>
  </div>`;
}

function renderList() {
  const q = $('#search').value.trim().toLowerCase();
  const list = members
    .filter(m => !q || m.name.toLowerCase().includes(q) || (m.phone || '').includes(q))
    .filter(m => {
      const k = status(m).k;
      return filter === 'all' || (filter === 'active' && k === 'ok') ||
        (filter === 'soon' && k === 'warn') || (filter === 'expired' && k === 'bad');
    })
    .sort((a, b) => parse(a.end) - parse(b.end));
  $('#list').innerHTML = list.length ? list.map(memberCard).join('')
    : `<div class="empty">${members.length ? 'لا توجد نتائج مطابقة' : 'لا يوجد مشتركون بعد.<br>اضغط «إضافة» لتسجيل أول مشترك.'}</div>`;
  const st = members.map(status);
  $('#stTotal').textContent = members.length;
  $('#stActive').textContent = st.filter(x => x.k === 'ok').length;
  $('#stSoon').textContent = st.filter(x => x.k === 'warn').length;
  $('#stExpired').textContent = st.filter(x => x.k === 'bad').length;
  updateBadge();
}

$('#list').onclick = e => {
  const r = e.target.closest('[data-renew]'); if (r) return openRenew(r.dataset.renew);
  const o = e.target.closest('[data-open]'); if (o) return openDetail(o.dataset.open);
};

/* ---------- التنبيهات ---------- */
function alertItem(m) {
  const s = status(m);
  const txt = s.d < 0 ? `انتهى منذ ${-s.d} يوم (${show(m.end)})` : s.d === 0 ? 'ينتهي اليوم' : `ينتهي بعد ${s.d} يوم (${show(m.end)})`;
  return `<div class="card alert-item">
    <div class="avatar">${esc(m.name.trim().charAt(0))}</div>
    <div class="m-info"><div class="m-name">${esc(m.name)}</div><small>${txt}</small></div>
    <button class="btn primary sm" style="width:auto;padding:10px 14px" data-renew="${m.id}">تجديد</button>
  </div>`;
}
function renderAlerts() {
  const exp = members.filter(m => status(m).k === 'bad').sort((a, b) => parse(a.end) - parse(b.end));
  const soon = members.filter(m => status(m).k === 'warn').sort((a, b) => parse(a.end) - parse(b.end));
  let h = '';
  if (exp.length) h += `<div class="alert-group bad"><h3>⛔ اشتراكات منتهية (${exp.length})</h3>${exp.map(alertItem).join('')}</div>`;
  if (soon.length) h += `<div class="alert-group warn"><h3>⏳ على وشك الانتهاء (${soon.length})</h3>${soon.map(alertItem).join('')}</div>`;
  $('#alerts').innerHTML = h || '<div class="empty">✅ لا توجد تنبيهات. جميع الاشتراكات سارية.</div>';
}
$('#alerts').onclick = e => { const r = e.target.closest('[data-renew]'); if (r) openRenew(r.dataset.renew); };

function updateBadge() {
  const n = members.filter(m => status(m).k !== 'ok').length;
  const b = $('#badge'); b.textContent = n; b.hidden = !n;
  if (navigator.setAppBadge) { n ? navigator.setAppBadge(n).catch(() => {}) : navigator.clearAppBadge().catch(() => {}); }
}

/* ---------- إضافة مشترك ---------- */
$('#addStart').value = today();
function addPreview() {
  const s = $('#addStart').value, n = +$('#addMonths').value;
  $('#addPreview').innerHTML = s ? `ينتهي الاشتراك في: <b>${show(addMonths(s, n))}</b>` : '';
}
$('#addStart').oninput = $('#addMonths').onchange = addPreview; addPreview();

$('#addForm').onsubmit = e => {
  e.preventDefault();
  const f = new FormData(e.target);
  const months = +f.get('months'), start = f.get('start');
  const price = f.get('price') ? +f.get('price') : null;
  const m = {
    id: uid(), name: f.get('name').trim(), phone: f.get('phone').trim(),
    age: f.get('age') || '', notes: f.get('notes').trim(),
    start, end: addMonths(start, months), months, price,
    history: [{ at: today(), from: start, to: addMonths(start, months), months, price }]
  };
  members.push(m); save();
  e.target.reset(); $('#addStart').value = today(); addPreview();
  renderList(); toast('تمت إضافة المشترك ✅'); go('members');
};

/* ---------- النوافذ ---------- */
function openSheet(html) { $('#sheetBody').innerHTML = html; $('#sheet').hidden = false; }
function closeSheet() { $('#sheet').hidden = true; }
$('#sheet').onclick = e => { if (e.target.id === 'sheet') closeSheet(); };

function openRenew(id) {
  const m = members.find(x => x.id === id); if (!m) return;
  const base = daysLeft(m.end) >= 0 ? m.end : today();
  openSheet(`<h3>تجديد اشتراك: ${esc(m.name)}</h3>
    <div class="form">
      <label>مدة التجديد
        <select class="input" id="rnMonths">
          <option value="1" ${m.months == 1 ? 'selected' : ''}>شهر واحد</option>
          <option value="2" ${m.months == 2 ? 'selected' : ''}>شهران</option>
          <option value="3" ${m.months == 3 ? 'selected' : ''}>3 أشهر</option>
          <option value="6" ${m.months == 6 ? 'selected' : ''}>6 أشهر</option>
          <option value="12" ${m.months == 12 ? 'selected' : ''}>سنة كاملة</option>
        </select></label>
      <label>تاريخ بداية التجديد<input class="input" type="date" id="rnStart" value="${base}"></label>
      <label>المبلغ المدفوع (اختياري)<input class="input" type="number" id="rnPrice" inputmode="numeric" value="${m.price ?? ''}"></label>
      <div class="preview" id="rnPreview"></div>
    </div>
    <button class="btn primary" id="rnOk">✅ تأكيد التجديد</button>
    <button class="btn" onclick="closeSheet()">إلغاء</button>`);
  const upd = () => {
    const s = $('#rnStart').value, n = +$('#rnMonths').value;
    $('#rnPreview').innerHTML = s ? `الاشتراك الجديد: <b>${show(s)}</b> ← <b>${show(addMonths(s, n))}</b>` : '';
  };
  $('#rnStart').oninput = $('#rnMonths').onchange = upd; upd();
  $('#rnOk').onclick = () => {
    const s = $('#rnStart').value, n = +$('#rnMonths').value;
    if (!s) return toast('اختر تاريخ البداية');
    const price = $('#rnPrice').value ? +$('#rnPrice').value : null;
    m.start = s; m.end = addMonths(s, n); m.months = n; m.price = price;
    (m.history = m.history || []).push({ at: today(), from: s, to: m.end, months: n, price });
    save(); closeSheet(); renderList(); renderAlerts(); toast('تم تجديد الاشتراك ✅');
  };
}

function openDetail(id) {
  const m = members.find(x => x.id === id); if (!m) return;
  const s = status(m);
  const hist = (m.history || []).slice().reverse().map(h =>
    `<div>${show(h.from)} ← ${show(h.to)} · ${monthsLabel(h.months)}${h.price != null ? ' · ' + h.price : ''}</div>`).join('');
  const wa = (m.phone || '').replace(/\D/g, '');
  openSheet(`<h3>${esc(m.name)} <span class="badge ${s.k}">${s.t}</span></h3>
    <div class="form">
      <label>الاسم<input class="input" id="edName" value="${esc(m.name)}"></label>
      <label>الهاتف<input class="input" id="edPhone" type="tel" value="${esc(m.phone)}"></label>
      <label>العمر<input class="input" id="edAge" type="number" value="${esc(m.age)}"></label>
      <label>ملاحظات<input class="input" id="edNotes" value="${esc(m.notes)}"></label>
      <div class="dates" style="margin-bottom:12px">
        <div><small>بداية الاشتراك</small><b>${show(m.start)}</b></div>
        <div><small>نفاذ الاشتراك</small><b>${show(m.end)}</b></div>
      </div>
    </div>
    <button class="btn primary" id="edSave">💾 حفظ التعديلات</button>
    <button class="btn" data-renew-sheet="${m.id}">🔄 تجديد الاشتراك</button>
    ${wa ? `<div class="row" style="margin-top:8px"><a class="btn sm" href="tel:${esc(m.phone)}">📞 اتصال</a><a class="btn sm" target="_blank" rel="noopener" href="https://wa.me/${wa}">💬 واتساب</a></div>` : ''}
    <h3 style="margin-top:18px">سجل الاشتراكات</h3><div class="hist">${hist || 'لا يوجد سجل'}</div>
    <button class="btn danger" id="edDel" style="margin-top:16px">🗑️ حذف المشترك</button>
    <button class="btn" onclick="closeSheet()">إغلاق</button>`);
  $('#edSave').onclick = () => {
    const n = $('#edName').value.trim(); if (!n) return toast('الاسم مطلوب');
    m.name = n; m.phone = $('#edPhone').value.trim(); m.age = $('#edAge').value; m.notes = $('#edNotes').value.trim();
    save(); closeSheet(); renderList(); toast('تم الحفظ ✅');
  };
  $('#edDel').onclick = () => {
    if (!confirm('حذف المشترك «' + m.name + '» نهائياً؟')) return;
    members = members.filter(x => x.id !== m.id); save(); closeSheet(); renderList(); renderAlerts(); toast('تم الحذف');
  };
  $('[data-renew-sheet]').onclick = () => openRenew(m.id);
}
window.closeSheet = closeSheet;

/* ---------- الإعدادات ---------- */
$('#warnDays').value = settings.warnDays;
$('#warnDays').onchange = e => {
  settings.warnDays = Math.max(1, Math.min(30, +e.target.value || 3));
  saveSettings(); renderList(); renderAlerts(); toast('تم الحفظ');
};

$('#exportBtn').onclick = async () => {
  const name = 'o2-gym-backup-' + today() + '.json';
  const blob = new Blob([JSON.stringify({ app: 'O2-GYM', exported: new Date().toISOString(), members }, null, 2)], { type: 'application/json' });
  // داخل تطبيق APK / iOS نستخدم نافذة المشاركة (حفظ في الملفات / واتساب / البريد) بدل التنزيل المباشر
  if (window.Capacitor && navigator.canShare) {
    try {
      const file = new File([blob], name, { type: 'application/json' });
      if (navigator.canShare({ files: [file] })) { await navigator.share({ files: [file], title: 'O2-GYM backup' }); return; }
    } catch (err) { if (err && err.name === 'AbortError') return; }
  }
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob); a.download = name;
  document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 1000);
};
$('#importFile').onchange = async e => {
  const file = e.target.files[0]; if (!file) return;
  try {
    const data = JSON.parse(await file.text());
    const arr = Array.isArray(data) ? data : data.members;
    if (!Array.isArray(arr) || !arr.every(x => x && x.name && x.start && x.end)) throw 0;
    if (!confirm('سيتم استبدال البيانات الحالية بـ ' + arr.length + ' مشترك. متابعة؟')) return;
    members = arr.map(x => ({ id: x.id || uid(), history: [], ...x })); save(); renderList(); toast('تم الاستيراد ✅');
  } catch (err) { toast('ملف غير صالح'); }
  e.target.value = '';
};

/* ---------- إشعارات الهاتف ---------- */
function notifyExpired() {
  if (!('Notification' in window) || Notification.permission !== 'granted') return;
  const n = members.filter(m => status(m).k !== 'ok').length;
  if (!n) return;
  const key = 'o2gym.lastNotify';
  if (localStorage.getItem(key) === today()) return;
  localStorage.setItem(key, today());
  const opts = { body: `${n} مشترك بحاجة إلى تجديد الاشتراك`, icon: 'icons/icon-192.png', badge: 'icons/icon-192.png', tag: 'o2gym' };
  navigator.serviceWorker?.getRegistration().then(r => r ? r.showNotification('O2-GYM', opts) : new Notification('O2-GYM', opts));
}
$('#notifBtn').onclick = async () => {
  if (!('Notification' in window)) return toast('المتصفح لا يدعم الإشعارات');
  const p = await Notification.requestPermission();
  toast(p === 'granted' ? 'تم تفعيل الإشعارات ✅' : 'لم يتم السماح بالإشعارات');
  notifyExpired();
};

/* ---------- التثبيت و Service Worker ---------- */
let deferred;
window.addEventListener('beforeinstallprompt', e => { e.preventDefault(); deferred = e; $('#installBtn').hidden = false; });
$('#installBtn').onclick = async () => { if (!deferred) return; deferred.prompt(); await deferred.userChoice; deferred = null; $('#installBtn').hidden = true; };
window.addEventListener('appinstalled', () => $('#installBtn').hidden = true);
if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js').catch(() => {});

/* ---------- تشغيل ---------- */
renderList(); renderAlerts(); notifyExpired();
document.addEventListener('visibilitychange', () => { if (!document.hidden) { renderList(); renderAlerts(); } });

// للاختبار
window.__o2 = { addMonths, daysLeft, status };
