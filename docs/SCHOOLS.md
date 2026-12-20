# One app, many schools

All schools share one backend (Firebase project `school-256`, one Cloudflare Worker, one R2 bucket `schools`).
An APK for a school differs only in its name, logo, badge and colour. Android's application id stays
`com.schools.app` because that is what the Firebase app is registered for.

## Add a school

1. Copy `schools/default` to `schools/<school>` (lowercase letters, digits, dashes).
2. Edit `school.json`: `schoolName`, `shortName` (letters, digits, dashes; max 12; it prefixes reference numbers),
   `appName` (the launcher label), `brandColor` (`#RRGGBB`), `motto`, `address`, `website`.
   Characters `" \ $ ` < > & { } % @` are refused; a straight apostrophe becomes a curly one.
3. Replace `badge.png` (square PNG, transparent background). Add `logo.png` only if letters and PDFs should use a
   different image from the badge.
4. Push, then run the **CI** workflow from the Actions tab with `school` set to the folder name. The signed
   APKs (one per ABI) appear as the artifact `<school>-apks`. Run **Windows** the same way for the Windows build.

## Build one on your PC

    node tool/configure_school.js <school>
    pip install pillow
    python3 tool/make_icons_from_badge.py <school>
    flutter run        # or flutter build apk --release --split-per-abi
    git restore .      # undo the configuration; never commit a configured copy

`git status` should show a long list of changed files while configured. That is expected. Restore before committing.

## What is shared

The Worker (push notification titles, the admission form page, admission reference numbers) and the account-email
page in `hosting/` are deployed once, so they use one school's wording: the folder named by the repository variable
`DEPLOY_SCHOOL` (default: `default`). In-app screens and generated documents use the school you built.

## Secrets and variables (Settings, Secrets and variables, Actions)

Secrets: `FIREBASE_SERVICE_ACCOUNT`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_EMAIL`, `CLOUDFLARE_API_KEY`,
`ACCESS_CODE_KEY`, `STUDENT_PIN_KEY`, `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
`ANDROID_KEY_PASSWORD`. Variables: `STORAGE_URL` (the Worker address), optional `DEPLOY_SCHOOL`.
Never commit a service-account key or a keystore: this repository is public.
