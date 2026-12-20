# School app

One Flutter app (Android and Windows) with a Firebase backend (Firestore rules, hosting page) and a Cloudflare
Worker with R2 storage. One shared backend serves every school; the apps differ only in the school's name, logo,
badge and colour.

* `schools/<school>/` holds a school's `school.json`, `badge.png` and optional `logo.png`. See `docs/SCHOOLS.md`.
* `tool/configure_school.js` and `tool/make_icons_from_badge.py` apply a school to a working copy before a build.
* The source keeps placeholders (`configsch`, `CONFIGSCH`, `Configsch`, `@@SCHOOL_*@@`) where a school's identity shows. Never commit a configured working copy.
* Set up secrets and deploy: `docs/GITHUB_ACTIONS_SETUP.md` and `docs/SCHOOLS.md`.
