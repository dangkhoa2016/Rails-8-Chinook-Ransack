#!/usr/bin/env bash
set -euo pipefail
test "$(id -u)" -ne 0
ruby -e 'abort RUBY_PLATFORM unless RUBY_PLATFORM.include?(ARGV.fetch(0)); puts RUBY_PLATFORM' "$1"
ruby --version
bundle --version
bundle check
bundle exec ruby -e 'require "sqlite3"; require "json"; require "puma"; require "bcrypt"; require "msgpack"; require "openssl"; require "psych"; require "zlib"; puts "NATIVE_GEMS_PASS"; puts({sqlite: SQLite3::SQLITE_VERSION, openssl: OpenSSL::OPENSSL_VERSION, openssl_runtime: OpenSSL::OPENSSL_LIBRARY_VERSION, libyaml: Psych.libyaml_version, zlib: Zlib.zlib_version}.to_json)'
export CHINOOK_DEMO_SEED=0
SECRET_KEY_BASE="$(ruby -rsecurerandom -e 'print SecureRandom.hex(64)')"
export SECRET_KEY_BASE
export PORT=3000 WEB_CONCURRENCY=1
test ! -e storage/production.sqlite3
/rails/bin/docker-entrypoint ./bin/rails server >/tmp/chinook-smoke-server.log 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true' EXIT
ready=0
for _ in {1..120}; do
    if [ "$(curl -s --max-time 3 -H 'X-Forwarded-Proto: https' -o /tmp/chinook-health.html -w '%{http_code}' http://127.0.0.1:3000/up || true)" = 200 ]; then ready=1; break; fi
    if ! kill -0 "$server" 2>/dev/null; then break; fi
    sleep 2
done
if [ "$ready" != 1 ]; then tail -30 /tmp/chinook-smoke-server.log; exit 1; fi
echo ENTRYPOINT_HEALTH_PASS
test -s storage/production.sqlite3
test "$(curl -sS --max-time 20 -H 'X-Forwarded-Proto: https' -o /tmp/chinook-signin.html -w '%{http_code}' http://127.0.0.1:3000/users/sign_in)" = 200
grep -q 'user\[email\]' /tmp/chinook-signin.html
grep -q 'user\[password\]' /tmp/chinook-signin.html
echo SIGNIN_FORM_PASS
curl -fsS --max-time 20 -D /tmp/chinook-security-headers.txt -o /tmp/chinook-security-signin.html -H 'X-Forwarded-Proto: https' http://127.0.0.1:3000/users/sign_in
grep -qi '^Content-Security-Policy:.*nonce-' /tmp/chinook-security-headers.txt
grep -qi '^Permissions-Policy:.*camera=()' /tmp/chinook-security-headers.txt
echo SECURITY_HEADERS_PASS
test "$(curl -sS --max-time 20 -H 'X-Forwarded-Proto: https' -H 'Host: rejected.example.invalid' -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/users/sign_in)" = 403
echo HOST_AUTHORIZATION_PASS
test "$(curl -sS --max-time 20 -H 'X-Forwarded-Proto: https' -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/users/sign_up)" = 403
echo REGISTRATION_DEFAULT_DENIED_PASS
ruby -rjson -e 'm=JSON.parse(File.read(Dir["public/assets/.sprockets-manifest-*.json"].fetch(0))); %w[application.css choices.js report-chart.js].each { |key| puts m.fetch("assets").fetch(key) }' > /tmp/chinook-assets.txt
while IFS= read -r asset; do
    test "$(curl -sS --max-time 20 -H 'X-Forwarded-Proto: https' -o /tmp/chinook-asset-body -w '%{http_code}' "http://127.0.0.1:3000/assets/$asset")" = 200
    test -s /tmp/chinook-asset-body
    echo "ASSET_HTTP_PASS $asset"
done < /tmp/chinook-assets.txt
bundle exec rails runner /tmp/catalog-check.rb
echo RUNTIME_SMOKE_PASS
