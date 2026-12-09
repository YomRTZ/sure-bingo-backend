# Sure Bingo Backend

This repository contains the player, room, and game services, plus the temporary Render Blueprint in `render.yaml`. The Mini App frontend is maintained separately in the `YomRTZ/Sure-Bingo` repository and continues to deploy to Netlify.

## Temporary Render test

Create a Render Blueprint from this repository and follow [the deployment steps](docs/bingo-game-flow.md#temporary-free-render-test). The Blueprint uses free services and a shared test database. Free services can sleep, the free database expires after 30 days, and Redis-compatible data is not persistent. Do not use real money or rely on this setup for persistent player balances.

The Render configuration disables bot/user test deposits but enables admin-only demo wallet credits for testing. This project does not have a real payment provider; demo credits are not money.

## Local development

See [the game flow and local setup](docs/bingo-game-flow.md) for service boundaries, environment variables, and Docker Compose commands. Clone the frontend repository separately into `Sure-Bingo` if you need to run the complete local stack.
