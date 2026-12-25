# Google Play Data safety: draft answers

Derived from `lib/services/telemetry_service.dart`, `lib/services/feedback_service.dart`, `lib/screens/base_game_screen.dart`, `lib/screens/feedback_screen.dart`, `lib/screens/settings_screen.dart` and the Android manifest. Draft only; verify against the shipped build and the live server before submitting.

| Question | Answer |
|---|---|
| Collects or shares required user data types? | Optional data only. Nothing is sold or shared with third parties. |
| Encrypted in transit? | Yes. Both endpoints are HTTPS (`error.jeremyclark.foo`). |
| Data deletion request? | Telemetry carries no user or device identifier, so there is nothing to look up. A feedback email can be deleted on request via the support contact. A GitHub issue is public and is removed by the repo owner on request. |
| Account creation | None. |
| Ads / Advertising ID | No ads; no ad SDK. |
| In-app purchases | None. Settings has external donation links that open in the browser. |
| Permissions | `INTERNET` only (telemetry and feedback, both optional; the games work offline). |

## What is collected

### 1. Anonymous usage stats (optional, off by default)
- **Consent**: a first-run dialog; the choice is saved on the device and can be changed in Settings > Privacy. Turning it off deletes any queued events.
- **When**: one event when a game ends (win or game over) or is quit. Events are queued on the device and sent in batches (5 events, or at app start / when backgrounded). Offline, the queue is capped at 200 events.
- **Fields per event**: `gameId`, start time, duration in seconds, status (`victory`, `game_over` or quit), the game's setup options (`config`), and a timestamp. Each batch also carries `app_id` and `app_version`.
- **Not sent**: no user, device or advertising identifier, no crash logs, no location.
- **Data types**: App activity > App interactions. Purpose: Analytics. Not shared. Optional.

### 2. Feedback (user-initiated)
- **When**: only when the user submits the Feedback form.
- **Fields**: title, message, feedback type, `app_id`, `app_version`, OS name and version, fixed `device_model` ("Native Client" on mobile), `connection_type` ("Native Network"), a random `session_id` generated per launch and never saved.
- **Optional email**: sent in the private telemetry field. Per the in-code comment the server strips it from the public issue and stores it privately; this is server behaviour that is not verified here.
- **Optional diagnostics** (switch on the form, on by default): high scores per game, palette type, theme mode.
- **Public**: the title and message become a public GitHub issue. The form must warn users not to include personal data (check the screen text before release).
- **Data types**: Personal info > Email address (optional); App activity > Other user-generated content; App info and performance > Diagnostics. Purpose: App functionality. Not shared.

### Stays on the device only
High scores, settings, palette, Career stats and achievements (SharedPreferences). Not sent anywhere.

## Not collected
Location, contacts, photos, files, audio, health, financial info, device or advertising IDs.

## Could not verify
- Server-side retention, logging (for example IP addresses in server or proxy logs) and the email-stripping behaviour. Only the client code is in this repo.
- Whether `config` can ever hold free text. In the code it is the game's setup options.
- Whether the privacy policy page text matches this document; it was not fetched.
- Whether release builds are always given `TELEMETRY_TOKEN` / `FEEDBACK_API_KEY` (build-time defines). Without them the requests are sent unauthenticated and are likely rejected.
