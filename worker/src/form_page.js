// GET /f : the page behind the admission-form link. Nothing is fetched until
// the student taps the button (so a link preview cannot use the link up), then
// the details are shown once with a Print / Save as PDF button and the app
// download buttons. The token is in the #fragment.

const CSP = "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; " +
  "connect-src 'self'; img-src data:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'";

const safeUrl = (v) => (typeof v === 'string' && /^https:\/\/[^\s"'<>]+$/.test(v) ? v : '');

const PAGE = `<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="no-referrer"><title>CONFIGSCH admission details</title>
<style>
:root{--bg:#f5f7fa;--card:#fff;--text:#1c2430;--muted:#5b6675;--line:#cfd6df;--accent:#0b5cad;--bad:#b3261e}
@media(prefers-color-scheme:dark){:root{--bg:#111418;--card:#1a1f26;--text:#e8ecf1;--muted:#9aa5b3;--line:#35404d;--accent:#6aa8ee;--bad:#f2827a}}
body{margin:0;font:16px/1.45 system-ui,sans-serif;background:var(--bg);color:var(--text);padding:16px}
main{max-width:520px;margin:0 auto;background:var(--card);border:1px solid var(--line);border-radius:12px;padding:20px}
h1{font-size:20px;margin:0 0 4px}p{color:var(--muted);margin:6px 0}
button,a.btn{display:block;width:100%;box-sizing:border-box;text-align:center;text-decoration:none;font:inherit;font-weight:600;padding:12px;margin:10px 0;border-radius:8px;border:1px solid var(--accent);background:var(--accent);color:#fff;cursor:pointer}
a.btn.alt,button.alt{background:transparent;color:var(--accent)}
dl{margin:14px 0}dt{color:var(--muted);font-size:13px;margin-top:10px}dd{margin:0;font-weight:600}
.code{font:700 28px/1.2 ui-monospace,monospace;letter-spacing:3px;text-align:center;margin:12px 0;padding:12px;border:2px dashed var(--accent);border-radius:8px}
.err{color:var(--bad)}.hide{display:none}
@media print{body{background:#fff;color:#000}button,a.btn{display:none}main{border:0}}
</style></head><body><main>
<h1>CONFIGSCH admission details</h1>
<p id="intro">Open your details once. After that, this link no longer works, so print or save the page.</p>
<button id="open">Show my admission details</button>
<p id="msg" class="err"></p>
<section id="card" class="hide">
<dl><dt>Name</dt><dd id="name"></dd><dt>Admission number</dt><dd id="num"></dd>
<dt id="emailT">Email</dt><dd id="email"></dd><dt id="phoneT">Phone</dt><dd id="phone"></dd></dl>
<p>Your activation code (works once, expires <span id="exp"></span>):</p>
<div class="code" id="code"></div>
<p>1. Install the CONFIGSCH app. 2. Tap <b>First time? Activate with your admission code</b>. 3. Enter your admission number, full names and this code, then choose a password.</p>
<button id="print" class="alt">Print or save as PDF</button>
</section>
<div id="stores"></div>
<script>
var STORES=__STORES__;
var $=function(i){return document.getElementById(i)};
var s=$('stores');
STORES.forEach(function(x){var a=document.createElement('a');a.className='btn alt';a.href=x[1];a.textContent=x[0];a.rel='noopener';s.appendChild(a)});
var token=location.hash.slice(1);
if(!token){$('open').classList.add('hide');$('msg').textContent='This link is incomplete. Ask the Registrar to send it again.'}
$('print').onclick=function(){window.print()};
$('open').onclick=function(){
  $('open').disabled=true;$('msg').textContent='';
  fetch('/form/redeem',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({token:token})})
  .then(function(r){return r.json().then(function(j){if(!r.ok){var e=new Error(j.error||j.message||'Could not open.');e.gone=r.status===410;throw e}return j})})
  .then(function(d){
    history.replaceState(null,'',location.pathname);
    $('name').textContent=d.name;$('num').textContent=d.admissionNumber;
    $('email').textContent=d.email||'';$('phone').textContent=d.phone||'';
    if(!d.email){$('emailT').classList.add('hide');$('email').classList.add('hide')}
    if(!d.phone){$('phoneT').classList.add('hide');$('phone').classList.add('hide')}
    var c=d.code;$('code').textContent=c.slice(0,4)+'-'+c.slice(4);
    $('exp').textContent=new Date(d.expiresAt).toLocaleString();
    $('card').classList.remove('hide');$('open').classList.add('hide');$('intro').classList.add('hide');
  })
  .catch(function(e){$('msg').textContent=e.message;if(e.gone){$('open').classList.add('hide');$('intro').classList.add('hide')}else{$('open').disabled=false}});
};
</script></main></body></html>`;

export function formPage(env) {
  const stores = [
    ['Get it on Google Play', safeUrl(env.PLAY_STORE_URL)],
    ['Get it on Palm Store', safeUrl(env.PALM_STORE_URL)],
    ['Download the Android app (APK)', safeUrl(env.APK_URL)],
    ['Download for Windows', safeUrl(env.WINDOWS_URL)],
  ].filter(([, url]) => url);
  const json = JSON.stringify(stores).replace(/</g, '\\u003c');
  return new Response(PAGE.replace('__STORES__', json), {
    headers: {
      'Content-Type': 'text/html; charset=utf-8', 'Content-Security-Policy': CSP,
      'Cache-Control': 'no-store', 'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
    },
  });
}
