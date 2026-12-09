# Bingo Game Flow

## Service boundaries

| Layer | Responsibility |
| --- | --- |
| Telegram Mini App | Sends Telegram's signed `initData`; displays the lobby, cartela grid, countdown, and the player's card. |
| Telegram bot | Opens the Mini App, verifies phone contacts, and reads player balances through the player service; uses polling locally and webhooks on Render. |
| Nginx | Routes `/api/players/`, `/api/rooms/`, and `/api/admin/` to their services and `/socket.io/` to the game service. |
| Player service | Verifies Telegram `initData` with the bot token, upserts the player, returns the authoritative Birr balance, and records stake debits transactionally. |
| Admin service | Verifies signed Telegram identity through the player service, permits only `ADMIN_TELEGRAM_IDS`, and exposes the admin API. |
| Room service | Creates or reuses one open session per stake tier, charges entrants, assigns one of 100 cartela numbers, and coordinates refunds for incomplete selections. |
| Redis | Stores live session state, reserved cartela numbers, player lobby data, and the two-stage timer schedule. |
| Game service | Runs a 120-second entry window and a 30-second cartela-selection window, locks the room, persists the match and cards, and calls a shuffled 75-ball sequence every 3.5 seconds over Socket.IO. |
| Mini App speech hook | Optionally speaks each live call with the Web Speech API after the player enables voice from a user gesture. |
| PostgreSQL | Persists players and wallet transactions, rooms and session entries, matches, and card data in service-owned databases. |

The admin Mini App lists only registered players whose phone number has been verified and whose account is not banned. The admin wallet-credit screen records demo/test credits only; the player's ledger records the admin Telegram ID for audit. Admin Telegram IDs are configured on the backend, are not displayed in the player picker, and must never be treated as proof of a real payment. Admin credits require `ENABLE_ADMIN_TEST_CREDITS=true` on the player service and a Telegram account in `ADMIN_TELEGRAM_IDS`. The separate bot/user test-credit flow remains limited to development with both `NODE_ENV=development` and `ENABLE_TEST_DEPOSITS=true`.

## Join flow

1. The Mini App sends `Telegram.WebApp.initData` to `GET /api/players/me`.
2. The player service validates Telegram's HMAC and `auth_date`; it never trusts `initDataUnsafe` for authentication.
3. The Mini App requests `GET /api/rooms/lobby?stake=10|20|50|100`. The room service creates or reuses an open session and registers it with the game service.
4. The Mini App checks the current balance and sends `POST /api/rooms/enter`. The room service reserves the player's entry; the player service deducts the stake transactionally with an idempotency key.
5. The room's 120-second entry window starts when the session is created. After it ends, the Mini App shows a separate 10×10 cartela-number screen for 30 seconds; players choose a free number with `POST /api/rooms/cartela`.
6. When number selection ends, the game service locks the room. Players who did not select a number are removed and their stake is refunded through an idempotent wallet transaction.
7. The game service records selected players' tickets and emits `game:started` plus a private `game:card` event containing each generated 5×5 card. The card appears when this selection phase ends.
8. The game service draws a non-repeating number every 3.5 seconds, persists it in the match, and emits `game:ball-called`. Voice announcements are opt-in; before every utterance, the Mini App cancels the speech queue to avoid Android WebView speech stalling.

Cards use standard 75-ball Bingo column ranges (`B: 1–15`, `I: 16–30`, `N: 31–45`, `G: 46–60`, `O: 61–75`) with a free center. One player may reserve one card per session.

## Environment and local run

The root `.env` must contain the existing database, Redis, service-port, and `INTERNAL_API_KEY` settings, plus:

```env
BOT_TOKEN=your_bot_token
WEB_APP_ORIGIN=http://localhost:5173
ADMIN_TELEGRAM_IDS=123456789,987654321
```

`ADMIN_TELEGRAM_IDS` is a comma-separated allowlist of administrator Telegram account IDs. Until it is configured, the admin screen and API remain unavailable. For local bot/user test credits, set `NODE_ENV=development` and `ENABLE_TEST_DEPOSITS=true` in the root `.env`. Both settings are required, and that flow remains unavailable in production. Admin-only demo wallet credits are enabled by default, separately from bot/user test deposits, and can be disabled with `ENABLE_ADMIN_TEST_CREDITS=false` on the player service. The admin service still requires the Telegram ID to be listed in `ADMIN_TELEGRAM_IDS`. The bot's **Register** action asks users to share their own Telegram contact; the player service stores the phone as verified only after the bot confirms the contact belongs to the sender. Test credits are labeled in the wallet history and are not real deposits.

For a single public Nginx gateway, set the GitHub Actions repository variable `VITE_API_BASE_URL` to its HTTPS origin. If the player, room, game, and admin services have separate public URLs, set `VITE_PLAYER_API_URL`, `VITE_ROOM_API_URL`, `VITE_GAME_API_URL`, and `VITE_ADMIN_API_URL` instead. The Netlify workflow embeds these values when it builds the Mini App. Set `WEB_APP_ORIGIN` on the API services to the exact Mini App origin.

## Temporary free Render test

The root `render.yaml` provisions the player, room, game, admin, and Telegram bot services, one shared PostgreSQL database, and a Redis-compatible Key Value instance on Render's free plans. The bot uses a Telegram webhook at its Render URL and a generated webhook secret, rather than `getUpdates` polling. This blueprint is for temporary testing only: free web services sleep after inactivity, the free database expires after 30 days, and free Key Value data can be lost when it restarts. Use an always-on service for production availability. Do not use this deployment for real money or persistent player data.

1. Push the backend project (including `render.yaml`) to the backend GitHub repository and create a Render Blueprint from that repository.
2. During setup, enter the player service's `TELEGRAM_BOT_TOKEN`, the bot service's `TELEGRAM_BOT_TOKEN`, the exact Netlify site origin (for example, `https://your-site.netlify.app`), and the numeric `ADMIN_TELEGRAM_IDS` allowlist when prompted. Keep the generated `INTERNAL_API_KEY` and `TELEGRAM_WEBHOOK_SECRET` private.
3. After the Render services are created, set their public HTTPS origins as `VITE_PLAYER_API_URL`, `VITE_ROOM_API_URL`, `VITE_GAME_API_URL`, and `VITE_ADMIN_API_URL` in the existing frontend repository's GitHub Actions variables. Update its Netlify workflow to pass those variables to the Vite build, then redeploy the Mini App.
4. The Blueprint deploys the bot as a webhook service. Do not run another bot instance polling with that same token. For a separate local bot, use a different bot token or stop the Render bot before switching the token to polling mode.

The temporary Render Blueprint keeps bot/user test deposits disabled and enables the separately gated admin-only demo credit feature. This project has no real payment provider; never treat test credits as money.

The Mini App source remains in its separate `YomRTZ/Sure-Bingo` repository; it is intentionally excluded from the backend repository. The Telegram bot image is included in the bot service so the backend repository does not need the frontend assets directory.

Start the backend services and Telegram bot together:

```powershell
docker compose up --build
```

In another terminal, run the Mini App locally:

```powershell
Set-Location .\Sure-Bingo
npm install
npm run dev
```

The local Vite origin is allowed by default. The bot starts with the backend stack once `BOT_TOKEN` and `MINI_APP_URL` are configured in the root `.env`.

## Current scope

This flow implements Telegram and shared-phone verification, lobby/session creation, ticket reservation, stake deduction, the countdown, room locking, private card delivery, and 75-ball calling. Local test credits are available only when explicitly enabled in development. A real payment provider, bingo claims, winner selection, refunds after cancellations, and prize payouts are not implemented. Do not use real money until those transaction and game-settlement rules are completed and reviewed.

New players start with a zero balance. Real deposits are not available; never enable public money play until a payment provider and reviewed cancellation/refund and prize-settlement flows are added.
