# Menu.ca website onboarding

Public optional intake for restaurant websites, with a private staff dashboard.

- Public form: https://onboarding.menuconnect.ca (Menu Connect). Since 2026-12-30 / and /onboarding on https://onboarding.menu.ca (Netlify site menu-onboarding) redirect there; only the staff pages stay here.
- Original Netlify hostname: https://menu-onboarding.netlify.app.
- Old client form (redirected, public/_redirects): /onboarding. Every field is optional; existing websites/social links and menu files are useful starting material.
- Staff dashboard: /admin. Only brian@pureconcepts.com is approved. Use its emailed code; no public signup is needed for intake.
- Lovable project: https://lovable.dev/projects/5435f92b-60b8-4414-8da8-eb6db3e48176
- Supabase project wuufuewpbgciitslfvbl is shared with unrelated applications. Limit changes to onboarding resources.

## Development and checks

Use Node/npm, `npm ci`, `npm run build`, and `npx tsc --noEmit -p tsconfig.app.json`. Register local development with the fleet and use its .fleet URL; start Vite with `npm run dev -- --host 0.0.0.0`.

The security migration is `supabase/migrations/20261015185503_secure_client_onboarding.sql`. Run `supabase/tests/onboarding_access.sql` inside BEGIN/ROLLBACK after the migration: temporary QA fixtures and account verification are rolled back. These tests send no emails. Do not submit live test applications or request real login codes without authorization.

## Security and deployment

Public submissions and upload slots go through the onboarding-intake Edge Function (honeypot; 10 submissions and 120 uploads per IP per hour). Order matters: apply 20261201220000_onboarding_intake_limits.sql and deploy onboarding-intake first, with all four onboarding Edge Functions (onboarding-intake included) on JWT verification; then publish the front end by merging the reviewed PR to main, which triggers the existing Netlify GitHub integration; then apply 20261201220100_onboarding_intake_lockdown.sql (rollback: supabase/rollback/20261201_onboarding_intake_rollback.sql). Run supabase/tests/onboarding_intake.sql like onboarding_access.sql. Netlify management access was restored through user-approved CLI OAuth on 2026-10-15. Use the authenticated CLI; the older `Netlify CLI Token` vault item returned HTTP 401 and has not been replaced. Include public/_redirects and public/_headers in the build. Keep GitHub/Lovable source synchronized; publishing an old Lovable build would restore stale client behavior.

Public applications are create-only via submit_restaurant_application. Existing submissions, child rows, revisions, the public-named legacy view, and staff RPCs require a verified allowlisted account with email OTP authentication. Public users cannot look up or overwrite a restaurant by name. Staff reconcile duplicates. The authorization check reads trusted account data, not editable user metadata.

Uploads permit new UUID-named files only (10 MB maximum with image/PDF MIME restrictions); visitors cannot list, replace, or delete them. Existing restaurant-images and restaurant-pdfs buckets remain public to preserve published marketing assets. Do not upload confidential documents. They contain website/menu materials, not private submission records.

Notification delivery requires a one-use capability returned to the creator, or staff authorization. Login sends are allowlisted and throttled. Both mail functions use onboarding@send.menu.ca, verified on the existing Resend account. Submission notifications retain the existing brian@worklocal.ca recipient; staff sign-in codes go only to the approved pureconcepts mailbox. RESEND_API_KEY and Supabase service keys stay in the Edge Function environment.

Keep the previous Netlify deployment and DNS record as rollback evidence. Never restore anonymous read/update permissions as a rollback. If an application regression occurs, keep the database locked down and forward-fix or temporarily suspend intake. The old client cannot use the secured public save route.

## Custom hostname

Netlify site `11369d9d-e5c1-4773-b248-7c11011d2113` owns `onboarding.menu.ca`. Cloudflare manages DNS with a DNS-only CNAME to `menu-onboarding.netlify.app` (TTL300). Netlify manages the HTTPS certificate. This replaces the former Lovable A record; publish current source through the GitHub integration. The Netlify hostname in notification emails remains valid.
