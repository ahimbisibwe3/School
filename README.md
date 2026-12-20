# School app

One Flutter app (Android and Windows) with a Firebase backend (Firestore rules, hosting page) and a Cloudflare
Worker with R2 storage. One shared backend serves every school; the apps differ only in the school's name, logo,
badge and colour.

* `schools/<school>/` holds a school's `school.json`, `badge.png` and optional `logo.png`. See "Add a school" below.
* `tool/configure_school.js` and `tool/make_icons_from_badge.py` apply a school to a working copy before a build.
* The source keeps placeholders (`configsch`, `CONFIGSCH`, `Configsch`, `@@SCHOOL_*@@`) where a school's identity shows. Never commit a configured working copy.
* Set up secrets and deploy: `docs/GITHUB_ACTIONS_SETUP.md`.

## Add a school

1. Create `schools/<school>/` (lowercase letters, digits, dashes) with a `school.json` and a square `badge.png` (copy `schools/default` to start).
2. In `school.json` set `schoolName`, `shortName` (max 12), `appName`, `brandColor` (`#RRGGBB`), `motto`, `address`, `website`.
3. Actions, **CI**, Run workflow: set `school` to the folder name and `What to build` to release (split per ABI) or debug. The APKs appear as the artifact `<school>-apks`.
4. The Worker and the account-email page use the folder named by the repository variable `DEPLOY_SCHOOL` (default `default`).
