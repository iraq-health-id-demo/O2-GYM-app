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
const WA_DEFAULTS = {
  waGym: 'O2-GYM',
  waCC: '964',
  tplSoon: 'مرحباً {name} 👋\nنذكّرك بأن اشتراكك في {gym} سينتهي بتاريخ {end} ({when}).\nيسعدنا تجديد اشتراكك لتواصل رحلتك معنا 💪\n{gym} — Commit to be fit',
  tplExpired: 'مرحباً {name} 👋\nنُعلمك بأن اشتراكك في {gym} انتهى بتاريخ {end} ({when}).\nنشتاق لرؤيتك! جدّد اشتراكك وعُد إلى التمرين 💪\n{gym} — Commit to be fit'
};
let settings = Object.assign({ warnDays: 3 }, WA_DEFAULTS, load(SKEY, {}));
const save = () => {
  try { localStorage.setItem(KEY, JSON.stringify(members)); return true; }
  catch (e) { toast('تعذّر الحفظ: مساحة التخزين ممتلئة (جرّب حذف بعض الصور)'); return false; }
};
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
/* ---------- الصور الشخصية ---------- */
// تُقصّ الصورة مربعة وتُصغَّر إلى 200px لتوفير مساحة التخزين (~10KB للصورة)
function photoFromFile(file, size = 200) {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(file), img = new Image();
    img.onload = () => {
      const c = document.createElement('canvas'); c.width = c.height = size;
      const s = Math.min(img.width, img.height);
      c.getContext('2d').drawImage(img, (img.width - s) / 2, (img.height - s) / 2, s, s, 0, 0, size, size);
      URL.revokeObjectURL(url); resolve(c.toDataURL('image/jpeg', 0.78));
    };
    img.onerror = () => { URL.revokeObjectURL(url); reject(new Error('img')); };
    img.src = url;
  });
}
/* التقاط صورة بالكاميرا أو اختيارها من المعرض (نافذة #photoUI) */
let photoCb = null, camStream = null, camFacing = 'user';
function stopCamera() { if (camStream) { camStream.getTracks().forEach(t => t.stop()); camStream = null; } }
function closePhotoUI() {
  stopCamera();
  $('#photoUI').hidden = true; $('#camView').hidden = true; $('#photoMenu').hidden = false; photoCb = null;
}
function choosePhoto(cb) {
  photoCb = cb;
  $('#photoMenu').hidden = false; $('#camView').hidden = true; $('#photoUI').hidden = false;
}
async function startCamera() {
  stopCamera();
  try {
    camStream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: camFacing, width: { ideal: 1280 }, height: { ideal: 1280 } }, audio: false
    });
    const v = $('#camVideo');
    v.srcObject = camStream; v.classList.toggle('mirror', camFacing === 'user');
    await v.play();
    $('#photoMenu').hidden = true; $('#camView').hidden = false;
  } catch (e) {
    stopCamera();
    toast('تعذّر فتح الكاميرا. فعّل إذن الكاميرا للتطبيق أو اختر من المعرض');
  }
}
function snapPhoto() {
  const v = $('#camVideo'); if (!v.videoWidth) return;
  const size = 200, c = document.createElement('canvas'); c.width = c.height = size;
  const s = Math.min(v.videoWidth, v.videoHeight);
  c.getContext('2d').drawImage(v, (v.videoWidth - s) / 2, (v.videoHeight - s) / 2, s, s, 0, 0, size, size);
  const url = c.toDataURL('image/jpeg', 0.78), cb = photoCb;
  closePhotoUI(); if (cb) cb(url);
}
$('#photoUI').onclick = e => { if (e.target.id === 'photoUI') closePhotoUI(); };
$('#pmCamera').onclick = () => {
  if (navigator.mediaDevices && navigator.mediaDevices.getUserMedia) startCamera();
  else $('#photoCapture').click();               // متصفح قديم: يفتح تطبيق الكاميرا الأصلي
};
$('#pmGallery').onclick = () => $('#photoGallery').click();
$('#pmCancel').onclick = closePhotoUI;
$('#camSnap').onclick = snapPhoto;
$('#camFlip').onclick = () => { camFacing = camFacing === 'user' ? 'environment' : 'user'; startCamera(); };
$('#camCancel').onclick = closePhotoUI;
for (const id of ['#photoGallery', '#photoCapture']) {
  $(id).onchange = async e => {
    const f = e.target.files[0], cb = photoCb; e.target.value = '';
    if (!f || !cb) return;
    try { const url = await photoFromFile(f); closePhotoUI(); cb(url); } catch (err) { toast('تعذّر قراءة الصورة'); }
  };
}
const safePhoto = p => (/^data:image\/(jpeg|png|webp);base64,[A-Za-z0-9+\/=]+$/.test(p || '') ? p : '');
const avatar = m => `<div class="avatar">${safePhoto(m.photo) ? `<img src="${safePhoto(m.photo)}" alt="">` : esc(m.name.trim().charAt(0))}</div>`;
const dayLabel = n => n === 1 ? 'يوم' : n === 2 ? 'يومين' : (n >= 3 && n <= 10) ? n + ' أيام' : n + ' يوماً';
const monthsLabel = n => ({ 1: 'شهر', 2: 'شهران', 12: 'سنة' }[n] || n + ' أشهر');

function toast(msg) {
  const t = $('#toast'); t.textContent = msg; t.hidden = false;
  clearTimeout(toast.t); toast.t = setTimeout(() => t.hidden = true, 2200);
}

/* ---------- واتساب ---------- */
// تحويل الرقم المحلي (07701234567) إلى صيغة دولية (9647701234567)
function waNumber(phone) {
  let d = String(phone || '').replace(/\D/g, '');
  if (!d) return '';
  const cc = String(settings.waCC || '').replace(/\D/g, '');
  if (d.startsWith('00')) d = d.slice(2);
  else if (d.startsWith('0')) d = cc + d.slice(1);
  else if (cc && !d.startsWith(cc) && d.length <= 10) d = cc + d;
  return d;
}
const msgDate = s => { const [y, m, d] = s.split('-').map(Number); return d + '/' + m + '/' + y; };
function waText(m) {
  const d = daysLeft(m.end);
  const expired = d < 0;
  const n = Math.abs(d);
  const when = expired ? `منذ ${dayLabel(n)}` : d === 0 ? 'ينتهي اليوم' : `بعد ${dayLabel(n)}`;
  const vars = { name: m.name, gym: settings.waGym || 'O2-GYM', end: msgDate(m.end), when, days: n };
  const tpl = expired ? settings.tplExpired : settings.tplSoon;
  return String(tpl || '').replace(/\{(\w+)\}/g, (x, k) => (k in vars ? vars[k] : x));
}
const waSent = m => !!(m.lastWa && m.lastWa.end === m.end);   // يُصفَّر تلقائياً بعد التجديد
async function openWhatsApp(num, text) {
  const q = encodeURIComponent(text);
  const P = (window.Capacitor && window.Capacitor.Plugins) || {};
  if (P.AppLauncher && P.AppLauncher.openUrl) {            // داخل تطبيق APK / iOS
    try { const r = await P.AppLauncher.openUrl({ url: `whatsapp://send?phone=${num}&text=${q}` }); if (!r || r.completed !== false) return; } catch (e) {}
  }
  const url = `https://wa.me/${num}?text=${q}`;
  if (P.Browser && P.Browser.open) { try { await P.Browser.open({ url }); return; } catch (e) {} }
  window.open(url, '_blank', 'noopener');
}
function sendWA(id) {
  const m = members.find(x => x.id === id); if (!m) return false;
  const num = waNumber(m.phone);
  if (!num) { toast('لا يوجد رقم هاتف لهذا المشترك'); return false; }
  openWhatsApp(num, waText(m));
  m.lastWa = { at: today(), end: m.end }; save();
  renderList(); renderAlerts();
  return true;
}
function waPreview() {
  const s = today(), p = x => fmt(new Date(Date.now() + x * 864e5));
  const a = waText({ name: 'أحمد', end: p(2) }), b = waText({ name: 'أحمد', end: p(-3) });
  $('#waPreview').innerHTML = '<small>معاينة: قارب الانتهاء</small>' + esc(a) + '<small>معاينة: منتهي</small>' + esc(b);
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
  const left = s.d < 0 ? `انتهى منذ ${dayLabel(-s.d)}` : s.d === 0 ? 'ينتهي اليوم' : `متبقي ${dayLabel(s.d)}`;
  return `<div class="card member" data-id="${m.id}">
    <div class="m-head" data-open="${m.id}">
      ${avatar(m)}
      <div class="m-info"><div class="m-name">${esc(m.name)}</div><div class="m-phone">${esc(m.phone || 'بدون رقم')}</div></div>
      <span class="badge ${s.k}">${s.t}</span>
    </div>
    <div class="dates">
      <div><small>تاريخ الاشتراك</small><b>${show(m.start)}</b></div>
      <div><small>تاريخ النفاذ (${left})</small><b>${show(m.end)}</b></div>
    </div>
    <div class="row">
      <button class="btn primary sm" data-renew="${m.id}">🔄 تجديد الاشتراك</button>
      ${s.k !== 'ok' && m.phone ? `<button class="btn wa sm ${waSent(m) ? 'sent' : ''}" data-wa="${m.id}">${waSent(m) ? '✔ تم التذكير' : '📲 تذكير واتساب'}</button>` : ''}
    </div>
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

function actions(e) {
  const r = e.target.closest('[data-renew]'); if (r) return openRenew(r.dataset.renew);
  const w = e.target.closest('[data-wa]'); if (w) return sendWA(w.dataset.wa);
  const all = e.target.closest('[data-wa-all]'); if (all) return openBulk();
  const o = e.target.closest('[data-open]'); if (o) return openDetail(o.dataset.open);
}
$('#list').onclick = actions;

/* ---------- التنبيهات ---------- */
function alertItem(m) {
  const s = status(m);
  const txt = s.d < 0 ? `انتهى منذ ${dayLabel(-s.d)} (${show(m.end)})` : s.d === 0 ? 'ينتهي اليوم' : `ينتهي بعد ${dayLabel(s.d)} (${show(m.end)})`;
  const sent = waSent(m);
  return `<div class="card alert-item">
    ${avatar(m)}
    <div class="m-info"><div class="m-name">${esc(m.name)}</div><small>${txt}</small>
      ${sent ? `<small class="sent">✔ أُرسل تذكير واتساب (${show(m.lastWa.at)})</small>` : (m.phone ? '' : '<small>⚠️ لا يوجد رقم هاتف</small>')}</div>
    <div class="acts">
      <button class="btn wa ${sent ? 'sent' : ''}" data-wa="${m.id}" ${m.phone ? '' : 'disabled'}>${sent ? '📲 إعادة' : '📲 واتساب'}</button>
      <button class="btn primary" data-renew="${m.id}">🔄 تجديد</button>
    </div>
  </div>`;
}
function renderAlerts() {
  const exp = members.filter(m => status(m).k === 'bad').sort((a, b) => parse(a.end) - parse(b.end));
  const soon = members.filter(m => status(m).k === 'warn').sort((a, b) => parse(a.end) - parse(b.end));
  let h = '';
  if (exp.length || soon.length) h += `<button class="btn wa" data-wa-all>📲 إرسال تذكير واتساب للجميع (${exp.length + soon.length})</button>`;
  if (exp.length) h +=`<div class="alert-group bad"><h3>⛔ اشتراكات منتهية (${exp.length})</h3>${exp.map(alertItem).join('')}</div>`;
  if (soon.length) h += `<div class="alert-group warn"><h3>⏳ على وشك الانتهاء (${soon.length})</h3>${soon.map(alertItem).join('')}</div>`;
  $('#alerts').innerHTML = h || '<div class="empty">✅ لا توجد تنبيهات. جميع الاشتراكات سارية.</div>';
}
$('#alerts').onclick = actions;

// قائمة الإرسال الجماعي: واتساب لا يسمح بفتح عدة محادثات دفعة واحدة، فيُرسَل لكل مشترك بضغطة
function openBulk() {
  const list = members.filter(m => status(m).k !== 'ok').sort((a, b) => parse(a.end) - parse(b.end));
  if (!list.length) return toast('لا توجد اشتراكات تحتاج تذكيراً');
  const rows = list.map(m => {
    const s = status(m), done = waSent(m) && m.lastWa.at === today();
    return `<div class="bulk-row" data-row="${m.id}">
      <div class="m-info"><div class="m-name">${esc(m.name)}</div><small>${s.t} · ${show(m.end)}${m.phone ? '' : ' · بدون رقم'}</small></div>
      <button class="btn wa ${done ? 'sent' : ''}" data-bulk="${m.id}" ${m.phone ? '' : 'disabled'}>${done ? '✔ أُرسل' : '📲 إرسال'}</button>
    </div>`;
  }).join('');
  openSheet(`<h3>📲 تذكير واتساب للمشتركين (${list.length})</h3>
    <p class="hint" style="margin-top:0">اضغط «إرسال» بجانب كل مشترك، فتُفتح محادثته في واتساب والرسالة جاهزة. اضغط إرسال داخل واتساب ثم ارجع إلى التطبيق وتابع مع المشترك التالي.</p>
    ${rows}<button class="btn" onclick="closeSheet()" style="margin-top:14px">إغلاق</button>`);
  $('#sheetBody').onclick = e => {
    const b = e.target.closest('[data-bulk]'); if (!b) return;
    if (sendWA(b.dataset.bulk)) { b.classList.add('sent'); b.textContent = '✔ أُرسل'; }
  };
}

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

let addPhoto = '';
function setAddPhoto(p) {
  addPhoto = p;
  $('#addPhotoBtn').innerHTML = p ? `<img src="${p}" alt="">` : '<span>📷<small>إضافة صورة</small></span>';
  $('#addPhotoDel').hidden = !p;
}
$('#addPhotoBtn').onclick = () => choosePhoto(setAddPhoto);
$('#addPhotoDel').onclick = () => setAddPhoto('');
setAddPhoto('');

$('#addForm').onsubmit = e => {
  e.preventDefault();
  const f = new FormData(e.target);
  const months = +f.get('months'), start = f.get('start');
  const price = f.get('price') ? +f.get('price') : null;
  const m = {
    id: uid(), name: f.get('name').trim(), phone: f.get('phone').trim(),
    age: f.get('age') || '', notes: f.get('notes').trim(), photo: addPhoto,
    start, end: addMonths(start, months), months, price,
    history: [{ at: today(), from: start, to: addMonths(start, months), months, price }]
  };
  members.push(m);
  if (!save()) { members.pop(); return; }
  e.target.reset(); $('#addStart').value = today(); addPreview(); setAddPhoto('');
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
  let ph = safePhoto(m.photo);
  const hist = (m.history || []).slice().reverse().map(h =>
    `<div>${show(h.from)} ← ${show(h.to)} · ${monthsLabel(h.months)}${h.price != null ? ' · ' + h.price : ''}</div>`).join('');
  const wa = (m.phone || '').replace(/\D/g, '');
  openSheet(`<h3>${esc(m.name)} <span class="badge ${s.k}">${s.t}</span></h3>
    <div class="form">
      <div class="photo-field">
        <button type="button" class="photo-pick" id="edPhotoBtn"></button>
        <button type="button" class="link-btn" id="edPhotoDel" hidden>حذف الصورة</button>
      </div>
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
    ${wa ? `<div class="row" style="margin-top:8px"><a class="btn sm" href="tel:${esc(m.phone)}">📞 اتصال</a><button class="btn wa sm" id="edWa">💬 تذكير واتساب</button></div>` : ''}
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
  if ($('#edWa')) $('#edWa').onclick = () => sendWA(m.id);
  // الصورة تُحفظ فور اختيارها أو حذفها
  const paint = () => {
    $('#edPhotoBtn').innerHTML = ph ? `<img src="${ph}" alt="">` : '<span>📷<small>إضافة صورة</small></span>';
    $('#edPhotoDel').hidden = !ph;
  };
  const commitPhoto = next => {
    const old = m.photo; m.photo = next;
    if (!save()) { m.photo = old; return false; }
    ph = next; paint(); renderList(); renderAlerts(); return true;
  };
  $('#edPhotoBtn').onclick = () => choosePhoto(url => { if (commitPhoto(url)) toast('تم حفظ الصورة ✅'); });
  $('#edPhotoDel').onclick = () => { if (commitPhoto('')) toast('تم حذف الصورة'); };
  paint();
}
window.closeSheet = closeSheet;

/* ---------- الإعدادات ---------- */
$('#warnDays').value = settings.warnDays;
$('#warnDays').onchange = e => {
  settings.warnDays = Math.max(1, Math.min(30, +e.target.value || 3));
  saveSettings(); renderList(); renderAlerts(); toast('تم الحفظ');
};

/* إعدادات رسائل واتساب */
const waFields = { waGym: '#waGym', waCC: '#waCC', tplSoon: '#tplSoon', tplExpired: '#tplExpired' };
function fillWaFields() { for (const k in waFields) $(waFields[k]).value = settings[k]; waPreview(); }
for (const k in waFields) {
  $(waFields[k]).oninput = e => { settings[k] = e.target.value; saveSettings(); waPreview(); };
}
$('#waReset').onclick = () => {
  if (!confirm('استرجاع الرسائل الافتراضية؟')) return;
  Object.assign(settings, { tplSoon: WA_DEFAULTS.tplSoon, tplExpired: WA_DEFAULTS.tplExpired });
  saveSettings(); fillWaFields(); toast('تم الاسترجاع');
};
fillWaFields();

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

/* ---------- واجهة البدء ---------- */
(function splashScreen() {
  const el = $('#splash'); if (!el) return;
  const hideNative = () => { try { window.Capacitor.Plugins.SplashScreen.hide(); } catch (e) {} };
  const img = el.querySelector('img');
  // نُخفي شاشة البدء الأصلية بعد أن تجهز الصورة داخل التطبيق لتبدو الشاشتان كواحدة
  (img.decode ? img.decode() : Promise.resolve()).catch(() => {}).then(hideNative);
  setTimeout(hideNative, 1500);
  setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 800); }, 2300);
})();

/* ---------- تشغيل ---------- */
renderList(); renderAlerts(); notifyExpired();
document.addEventListener('visibilitychange', () => { if (!document.hidden) { renderList(); renderAlerts(); } });

// للاختبار
window.__o2 = { addMonths, daysLeft, status };
