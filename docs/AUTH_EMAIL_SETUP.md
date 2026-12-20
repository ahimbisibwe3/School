# Password emails from your own domain

The domain is `editpro.site`; the page and links use the subdomain `auth.editpro.site`; the sender uses `editpro.site` (step 5).

## Why it looked wrong

- The app has no separate "invite" email. A new staff account gets Firebase's
  **password reset** email, so the subject and page say "reset".
- The page Firebase opens is its built-in one: one password box, no retype.
  It cannot be changed. The fix is our own page (`hosting/index.html`) on your
  domain, with "Set your password" for new accounts, a retype box and a
  show-passwords tick.
- Mail goes out from `noreply@configsch-app.firebaseapp.com`, a shared address with no
  sender name on the reset template, so inboxes treat it as junk.

## Steps (in this order)

1. **Deploy the page.** Actions > Deploy Firebase > Run workflow. If the step
   "Deploy account email page (Hosting)" fails with a permission error, give the
   service account in the `FIREBASE_SERVICE_ACCOUNT` secret the role **Firebase
   Hosting Admin** (Google Cloud console > IAM) and run it again.
2. **Connect the domain.** Firebase console > Hosting > Add custom domain >
   `auth.editpro.site`. Add the DNS records it shows at your registrar and wait
   for the certificate (minutes to a day).
3. **Authorize it.** Authentication > Settings > Authorized domains > Add domain >
   `auth.editpro.site`.
4. **Action URL.** Authentication > Templates > pencil on any template >
   Customize action URL > `https://auth.editpro.site/` > Save. It applies to
   every template.
5. **Sender domain.** The sender cannot use `auth.editpro.site`: that name holds
   the CNAME for the page, and a CNAME cannot share a name with the SPF TXT record
   that mail needs. Use `editpro.site` itself (From `noreply@editpro.site`), or
   `mail.editpro.site` if another service already sends mail for `editpro.site`
   (only one SPF record is allowed per name). Templates > pencil next to **From** >
   Customize domain > enter that domain. Add the TXT and CNAME records Firebase
   lists, in Namecheap Advanced DNS, with the host written without the trailing
   `.editpro.site`. Wait for "Verification complete" (up to 24 hours), press Apply
   Custom Domain, and repeat for each template. Then set From to the address and
   Sender name to `CONFIGSCH` on every template. Also add a `_dmarc` TXT record:
   `v=DMARC1; p=none`. A domain that has never sent mail can still land in junk
   for the first days: mark the first emails "not junk".
   (Alternative: Templates > SMTP settings with your own mail provider.)
6. **Wording.** Password reset template: subject `Set or reset your %APP_NAME%
   password`; message: "Hello, follow this link to set or reset your %APP_NAME%
   password for your %EMAIL% account." followed by `%LINK%`.
7. **The app.** `kAuthLinkBase` in `lib/data/services/auth_links.dart` is already
   `https://auth.editpro.site`; build after steps 2 and 3. Do this only after steps 2
   and 3, or sending fails with "unauthorized-continue-uri". Until then the app
   sends Firebase's standard email, exactly as before.

New accounts (invites, resend invite, replacement email) then show "Set your
password"; the Forgot password button shows "Reset your password".
