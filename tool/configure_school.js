#!/usr/bin/env node
// Applies one school's identity to a working copy, before a build or deploy.
//
//   node tool/configure_school.js <school>
//
// <school> is a folder in schools/ holding school.json (and badge.png, see
// tool/make_icons_from_badge.py). The source keeps placeholders where a school's
// name shows up; this script fills them in, in place:
//
//   configsch                       -> schoolName   (full name, in sentences and documents)
//   CONFIGSCH                       -> shortName    (short name and reference prefix, e.g. KSNM-2026-000001)
//   Configsch                       -> appName      (the name under the launcher icon)
//   @@SCHOOL_MOTTO@@ / _ADDRESS@@ / _WEBSITE@@ -> motto, address, website
//   @@SCHOOL_EMAIL@@                -> email (optional; contact on the privacy pages)
//
// It also sets the brand colour (lib/core/theme/app_colors.dart and the splash
// colour). It changes the working copy only: undo with `git restore .`
// Never commit the result. Technical ids (Firebase project, package name,
// Worker, bucket) are the same for every school and are not touched.
'use strict';
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const slug = process.argv[2];
if (!slug || !/^[a-z0-9][a-z0-9-]*$/.test(slug)) {
  console.error('Usage: node tool/configure_school.js <school>   (a folder name in schools/, lowercase letters, digits, dashes)');
  process.exit(2);
}
const file = path.join(root, 'schools', slug, 'school.json');
if (!fs.existsSync(file)) { console.error(`Missing ${path.relative(root, file)}`); process.exit(2); }
const cfg = JSON.parse(fs.readFileSync(file, 'utf8'));

// Text goes into Dart, JS, XML, C and installer scripts without escaping, so
// characters that would need it are refused. A straight apostrophe becomes a
// typographic one.
const BAD = /["\\$`<>&{}%@]/;
const fail = (m) => { console.error(`schools/${slug}/school.json: ${m}`); process.exit(2); };
const text = (key, { min = 1, max = 100, required = true } = {}) => {
  let v = cfg[key];
  if (v === undefined || v === '') { if (required) fail(`"${key}" is required`); return ''; }
  if (typeof v !== 'string') fail(`"${key}" must be text`);
  v = v.trim().replace(/'/g, '\u2019');
  if (v.length < min || v.length > max) fail(`"${key}" must be ${min} to ${max} characters`);
  if (BAD.test(v) || /[\r\n]/.test(v)) fail(`"${key}" has a character that is not allowed: " \\ $ \` < > & { } % @ or a line break`);
  return v;
};
const schoolName = text('schoolName', { min: 2, max: 80 });
const shortName = text('shortName', { min: 1, max: 12 });
if (!/^[A-Za-z0-9-]+$/.test(shortName)) fail('"shortName" may only have letters, digits and dashes (it prefixes reference numbers and file names)');
const appName = cfg.appName ? text('appName', { min: 1, max: 30 }) : shortName;
const motto = text('motto', { max: 120, required: false });
const address = text('address', { max: 120, required: false });
const website = text('website', { max: 80, required: false });
// Optional. Checked on its own: an address needs the @ that other text refuses.
const email = String(cfg.email || '').trim();
if (email && !/^[A-Za-z0-9._+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/.test(email)) fail('"email" must be an email address');
const brand = cfg.brandColor;
if (!/^#[0-9a-fA-F]{6}$/.test(brand || '')) fail('"brandColor" must look like #1F4E5F');

const SKIP_DIRS = new Set(['.git', 'node_modules', 'build', '.dart_tool', '.gradle', 'schools', 'rules-tests', 'docs', 'tool', '.github', 'dist']);
const TOKENS = [
  ['@@SCHOOL_MOTTO@@', motto], ['@@SCHOOL_ADDRESS@@', address], ['@@SCHOOL_WEBSITE@@', website], ['@@SCHOOL_EMAIL@@', email],
  ['CONFIGSCH', shortName], ['Configsch', appName], ['configsch', schoolName],
];

let files = 0, hits = 0;
const walk = (dir) => {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      // 'schools' is the school folders at the top; Android's com/schools/ package folder must still be configured.
      if (SKIP_DIRS.has(e.name) && !(e.name === 'schools' && dir !== root)) continue;
      walk(p); continue;
    }
    if (dir === root && e.name === 'README.md') continue;
    const buf = fs.readFileSync(p);
    if (buf.includes(0)) continue; // binary
    let s = buf.toString('utf8'), o = s;
    for (const [token, value] of TOKENS) {
      if (!s.includes(token)) continue;
      hits += s.split(token).length - 1;
      s = s.split(token).join(value);
    }
    if (s !== o) { fs.writeFileSync(p, s); files++; }
  }
};
walk(root);

// Brand colour: primary, a lighter and a darker shade, and the splash screen.
const mix = (hex, to, t) => {
  const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
  return '0xFF' + c.map((v) => Math.round(v + (to - v) * t).toString(16).padStart(2, '0')).join('').toUpperCase();
};
const primary = '0xFF' + brand.slice(1).toUpperCase();
const colors = path.join(root, 'lib/core/theme/app_colors.dart');
let c = fs.readFileSync(colors, 'utf8');
const swap = (name, value) => {
  const re = new RegExp(`(static const Color ${name} = Color\\()0x[0-9A-Fa-f]{8}(\\);)`);
  if (!re.test(c)) { console.error(`app_colors.dart has no "${name}"`); process.exit(1); }
  c = c.replace(re, `$1${value}$2`);
};
swap('primary', primary); swap('primaryLight', mix(brand, 255, 0.2)); swap('primaryDark', mix(brand, 0, 0.34));
fs.writeFileSync(colors, c);
const splash = path.join(root, 'android/app/src/main/res/values/splash_colors.xml');
fs.writeFileSync(splash, fs.readFileSync(splash, 'utf8').replace(/(<color name="splash_background">)#[0-9A-Fa-f]{6}(<\/color>)/, `$1${brand.toUpperCase()}$2`));

if (hits === 0) {
  console.error('No placeholders found: this working copy is already configured. Run `git restore .` and try again.');
  process.exit(1);
}
console.log(`Configured for "${schoolName}" (${shortName}): ${hits} placeholders in ${files} files, brand colour ${brand.toUpperCase()}.`);
console.log('Next: python3 tool/make_icons_from_badge.py ' + slug + '   (logo and icons from the badge)');
