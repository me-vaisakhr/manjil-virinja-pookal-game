#!/bin/sh
set -eu
cd "$(dirname "$0")"
printf '%s\n' 'This serves only the test game on your local network until you press Control+C. Use a trusted Wi-Fi network.'
exec python3 -B test_phone.py
