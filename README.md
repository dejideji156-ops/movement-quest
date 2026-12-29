# ATHLETIQ

ATHLETIQ is a mobile-first, installable movement and fitness companion, evolved from the original Movement Quest project.

## Included in this build
- Responsive dashboard and bottom navigation for phones.
- Personalised weekly movement plan based on experience, available time, equipment and schedule.
- Exercise library with instructions, easier variations and safety cues.
- Guided session flow with movement checklist and elapsed timer.
- Progress history, weekly activity chart and consistency streak.
- Offline, rule-based coach for common routine and technique questions.
- Local-first storage, JSON export/import and reset controls.
- PWA manifest, icon and service-worker offline caching.
- No account, API key, paid service or backend required for the core experience.

## Publish with GitHub Pages
1. Open repository Settings → Pages.
2. Under Build and deployment, set Source to **GitHub Actions**.
3. The included `.github/workflows/pages.yml` publishes the static site on pushes to `main`.
4. After the first successful workflow, the Pages panel shows the live URL.

GitHub Pages is not enabled on this repository yet, so the one-time Source setting still needs to be selected by the repository owner. No paid host or backend is required for the core app.

## Important technical boundaries
- The coach is an offline rules-based helper, not a live generative AI model.
- Activity data stays in the current browser's local storage. It does not sync across devices.
- Health-platform integrations (Samsung Health, Health Connect, Oraimo Health), shared team challenges, accounts and cloud backups require separate supported integrations and permissions; this build does not pretend they are connected.
- The original SQL schema remains in the repository for reference to the earlier team challenge backend. The current core app does not require Supabase credentials.
- For backups, use Settings → Export my data. Browser storage can be cleared by the operating system or user.

## Safety
ATHLETIQ focuses on general movement, skill, enjoyment and consistency. It does not offer weight-loss targets, body measurements or medical diagnosis. Choose comfortable movement, take breaks, use stable equipment and stop if you feel pain, dizziness or unwell. Consult a trusted adult or qualified health professional for health concerns.

## Local development
Open `index.html` in a browser for basic use. For PWA/service-worker testing, serve the folder from localhost or GitHub Pages (service workers require a secure context).


## Android APK build
The repository includes a GitHub Actions workflow at `.github/workflows/android-apk.yml`. A push to `main` builds a debug APK using Capacitor and uploads it as the `ATHLETIQ-debug-apk` artifact. Open Actions → Build ATHLETIQ Android APK → latest run → Artifacts to download it. This is a debug APK for testing, not a Play Store-signed release.

## Steps leaderboard
The Steps screen supports nickname-based daily step check-ins and a rolling seven-day ranking. This first version stores entries only on the current device; it is not a shared online leaderboard and does not automatically read Health Connect/Samsung Health. A shared leaderboard and automatic step import require a backend, account/consent flow and native Health Connect integration. The board has no step target or streak rewards.
