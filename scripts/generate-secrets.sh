#!/usr/bin/env sh
set -eu
printf 'JWT_ACCESS_SECRET=%s\n' "$(openssl rand -hex 48)"
printf 'OTP_PEPPER=%s\n' "$(openssl rand -hex 48)"
printf 'BOOTSTRAP_OWNER_SECRET=%s\n' "$(openssl rand -hex 48)"
