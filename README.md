# Movement Quest

## Setup
1. Create a Supabase project.
2. In Authentication settings, enable anonymous sign-ins.
3. In the SQL Editor, paste and run `schema.sql` once.
4. Put the project URL and anon (public) key in `config.js`. Never put a service-role key in frontend code.
5. On GitHub: Settings > Pages > deploy from branch `main`, folder root.

## Before inviting users
- Configure CAPTCHA and rate limits for anonymous authentication (see below).
- Test with two separate browser profiles and a disposable Supabase project.
- The app uses anonymous accounts; clearing browser storage can lose access to that anonymous identity.

## CAPTCHA and rate limits
1. In the Supabase Dashboard, open **Authentication → Bot and Abuse Protection** (the exact menu label may vary by dashboard version).
2. Enable CAPTCHA and select a supported provider shown in the dashboard (for example, Cloudflare Turnstile or hCaptcha, if offered for the project).
3. Create a site/widget for the app's deployed origin with that provider. Keep the provider's **secret key** private and enter it only in Supabase's CAPTCHA configuration. The **site key** is public.
4. Add the provider's browser integration to the app and render its challenge before anonymous sign-in. Pass the resulting CAPTCHA token in the Supabase Auth sign-in request's `options.captchaToken`. Do not call `signInAnonymously()` until a token is available. Re-run the challenge when a token expires or is rejected.
5. In **Authentication → Rate Limits**, review and lower the available limits for anonymous sign-ins and token issuance to suit expected traffic. Dashboard options can vary by plan.
6. For team creation and invite joins, add server-side throttling as well. These are database RPC calls, so Auth rate limits alone do not protect them. A production deployment should route these actions through a trusted Edge Function/API layer that enforces per-user and per-IP limits; keep any provider secrets server-side. Do not rely on client-side timers or hidden buttons as security controls.
7. Verify the CAPTCHA and limits in a disposable project before launch. Test repeated sign-in, team creation, and invite attempts; confirm requests are rejected server-side.

## Database changes in this version
- A member opening a different team's invite is explicitly offered a switch. The `switch_team()` RPC performs the switch atomically, so an expired/full invite does not first remove them from their current team; ordinary `join_team()` rejects users who already belong to a team.
- Invalid invite links now offer a path to start a new team.
- Removing a member rotates the team's invite token.
- `leave_team()` locks the team row before changing membership to serialize it against joins and other leaves.
