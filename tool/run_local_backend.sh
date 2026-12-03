#!/usr/bin/env bash
# Runs ../main-websie/server for app development, set up like production where it matters:
#   APP_ENV=local        requests without an Origin are allowed (the app sends none; BLOCKERS.md)
#   COOKIE_SECURE=false  so fmd_access / fmd_refresh travel over plain-http local requests
#   KYC_PROVIDER=manual  identity is confirmed by staff, as in production
#   SMS/EMAIL_PROVIDER=log  codes print in this terminal (and in $FMD_API_LOG if set)
# Listens on 0.0.0.0 so a phone on the same Wi-Fi can reach it.
# Extra env (e.g. DB_PORT, DB_PASSWORD, REDIS_URL=memory://) passes straight through.
set -euo pipefail
cd "$(dirname "$0")/../../main-websie/server"
export APP_ENV=local COOKIE_SECURE=false KYC_PROVIDER=manual SMS_PROVIDER=log EMAIL_PROVIDER=log
exec uv run uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}" 2>&1 | tee "${FMD_API_LOG:-/dev/null}"
