#!/usr/bin/env bash
set -euo pipefail

WP_DIR="./wordpress"
ENV_FILE=".env"
ENV_EXAMPLE=".env.example"

ensure_env() {
  if [ ! -f "$ENV_FILE" ]; then
    if [ -f "$ENV_EXAMPLE" ]; then
      echo "WARNING: $ENV_FILE not found. Copying from $ENV_EXAMPLE..."
      cp "$ENV_EXAMPLE" "$ENV_FILE"
      echo "Created $ENV_FILE. Please edit it before starting the stack."
    else
      echo "ERROR: $ENV_FILE is missing and $ENV_EXAMPLE does not exist." >&2
      echo "Create a .env file with DB_NAME, DB_USER, DB_PASSWORD, DB_ROOT_PASSWORD, and DB_PREFIX." >&2
      exit 1
    fi
  fi
}

clone_wordpress() {
  echo "WordPress folder is missing or incomplete. Cloning official WordPress repository..."
  rm -rf "$WP_DIR"
  mkdir -p "$WP_DIR"
  if ! command -v git >/dev/null 2>&1; then
    echo "ERROR: git is required to clone WordPress. Install git and try again." >&2
    exit 1
  fi
  git clone --depth 1 https://github.com/WordPress/WordPress.git "$WP_DIR"
  echo "WordPress files downloaded into $WP_DIR"
}

check_wordpress_dir() {
  if [ ! -d "$WP_DIR" ] || [ ! -f "$WP_DIR/index.php" ] || [ ! -d "$WP_DIR/wp-admin" ]; then
    clone_wordpress
  else
    echo "WordPress directory exists and appears valid."
  fi
}

check_permissions() {
  local uid gid
  uid=$(stat -c '%u' "$WP_DIR")
  gid=$(stat -c '%g' "$WP_DIR")

  if [ "$uid" -ne 82 ] || [ "$gid" -ne 82 ]; then
    echo "WARNING: $WP_DIR is owned by $uid:$gid but php_wp expects UID:GID 82:82."
    if [ "$(id -u)" -eq 0 ]; then
      echo "Fixing ownership to 82:82..."
      chown -R 82:82 "$WP_DIR"
    else
      echo "Run this command and retry:"
      echo "  sudo chown -R 82:82 \"$WP_DIR\""
      exit 1
    fi
  else
    echo "Ownership of $WP_DIR is correct (82:82)."
  fi
}

ensure_env
check_wordpress_dir
check_permissions

echo "All checks passed. Run: docker compose up --build -d"