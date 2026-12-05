#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DIR="$SCRIPT_DIR/database"
ENV_FILE="$SCRIPT_DIR/.env"

PHP_BIN="$(command -v php || true)"
if [[ -z "$PHP_BIN" && -x "/opt/homebrew/bin/php" ]]; then
  PHP_BIN="/opt/homebrew/bin/php"
fi
if [[ -z "$PHP_BIN" ]]; then
  echo "Error: PHP is not installed or not in PATH." >&2
  exit 1
fi

# First-time setup: create gitignored .env with your local MySQL credentials
if [[ ! -f "$ENV_FILE" && -z "${DB_PASS+x}" ]]; then
  echo "First-time backend setup (.env not found)."
  read -r -p "MySQL Host [127.0.0.1]: " INPUT_HOST
  read -r -p "MySQL Port [3306]: " INPUT_PORT
  read -r -p "MySQL User [root]: " INPUT_USER
  read -r -s -p "MySQL Password (leave blank if none): " INPUT_PASS
  echo ""
  read -r -p "Database Name [uniscout_db]: " INPUT_NAME

  cat > "$ENV_FILE" <<EOF
DB_HOST=${INPUT_HOST:-127.0.0.1}
DB_PORT=${INPUT_PORT:-3306}
DB_USER=${INPUT_USER:-root}
DB_PASS=${INPUT_PASS}
DB_NAME=${INPUT_NAME:-uniscout_db}
EOF
  chmod 600 "$ENV_FILE"
  echo "Saved MySQL configuration to .env (gitignored)."
fi

if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

echo "Starting UniScout PHP REST API on http://0.0.0.0:8080 ..."
echo "  -> Database             : ${DB_USER:-root}@${DB_HOST:-127.0.0.1}:${DB_PORT:-3306}/${DB_NAME:-uniscout_db}"
echo "  -> macOS / Chrome URL   : http://127.0.0.1:8080/api.php"
echo "  -> Android Emulator URL : http://10.0.2.2:8080/api.php"
exec "$PHP_BIN" -S 0.0.0.0:8080 -t "$DIR"
