#!/usr/bin/env bash
# Assemble Dramaturg editions and webapps, then optionally upload them.
# Default is local assemble only. Pass --upload to rsync to the server.
set -euo pipefail

if ! command -v rsync >/dev/null 2>&1; then
  echo "rsync is required. Install it and run this script again." >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SITE_DIR="${DRAMATURG_SITE_DIR:-$ROOT/_site}"
PREVIEW_DIR="${DRAMATURG_PREVIEW_DIR:-$ROOT/_preview}"
REMOTE_HOST="${DRAMATURG_REMOTE_HOST:-cblackwell@folio3.furman.edu}"
REMOTE_DIR="${DRAMATURG_REMOTE_DIR:-~/dramaturg/}"

RSYNC_EXCLUDES=(
  --exclude='ai_queries'
  --exclude='.git'
  --exclude='.gitignore'
  --exclude='.DS_Store'
  --exclude='server.sh'
)

usage() {
  cat <<'EOF'
Usage: ./sync.sh [--assemble] [--upload]

  (no args)     Assemble the local publish tree in _site/ (does not upload).
  --assemble    Same as no args.
  --upload      Assemble, then rsync _site/ to the server staging directory.

Environment overrides:
  DRAMATURG_SITE_DIR      Local assemble directory (default: <repo>/_site)
  DRAMATURG_PREVIEW_DIR   Local preview root with /dramaturg/ and /ot/ (default: <repo>/_preview)
  DRAMATURG_REMOTE_HOST   SSH destination (default: cblackwell@folio3.furman.edu)
  DRAMATURG_REMOTE_DIR    Remote staging path (default: ~/dramaturg/)

This script never copies files into Apache. A separate script on the server
does that. See docs/Publishing.md for the expected public layout.
EOF
}

copy_tree() {
  local src="$1"
  local dest="$2"
  mkdir -p "$dest"
  rsync -a --delete "${RSYNC_EXCLUDES[@]}" "$src"/ "$dest"/
}

assemble() {
  if [[ ! -f "$ROOT/editions/html/index.html" ]]; then
    echo "Missing editions/html/index.html. Generate or restore the editions site first." >&2
    exit 1
  fi

  mkdir -p "$SITE_DIR"
  # Keep generated text directories; refresh shared files and webapps.
  rsync -a --delete \
    --exclude='ai_queries' \
    --exclude='.git' \
    --exclude='.gitignore' \
    --exclude='.DS_Store' \
    "$ROOT/editions/html"/ "$SITE_DIR"/

  # Lexicon and POS generator stay with the Dramaturg tree. The 2020 Oedipus
  # site is published separately at /ot/pages/ and is not copied into _site/.
  copy_tree "$ROOT/webapps/lsj-lexicon" "$SITE_DIR/lsj"
  copy_tree "$ROOT/webapps/pos-generator" "$SITE_DIR/pos-generator"
  if [[ -d "$SITE_DIR/ot" ]]; then
    rm -rf "$SITE_DIR/ot"
  fi

  mkdir -p "$PREVIEW_DIR/dramaturg"
  rsync -a --delete \
    --exclude='ai_queries' \
    --exclude='.git' \
    --exclude='.gitignore' \
    --exclude='.DS_Store' \
    "$SITE_DIR"/ "$PREVIEW_DIR/dramaturg"/
  copy_tree "$ROOT/webapps/Oedipus2020/html" "$PREVIEW_DIR/ot"

  cat <<EOF
Assembled Dramaturg publish tree: $SITE_DIR
Assembled local preview root:     $PREVIEW_DIR

Expected public layout after the server copy step:
  /dramaturg/                 editions homepage and texts
  /dramaturg/lsj/             LSJ lexicon from webapps/lsj-lexicon
  /dramaturg/pos-generator/   POS-tag generator
  /ot/pages/                  legacy Oedipus 2020 edition, published separately

The 2020 Oedipus site is not part of ~/dramaturg/. This script does not
upload it. See docs/Publishing.md.

Canonical reader-page lexicon links still use https://folio3.furman.edu/lsj/.
Confirm whether that sibling path should also be refreshed before a real upload.

Preview locally:
  python3 -m http.server 8080 --directory "$PREVIEW_DIR"
  then open http://127.0.0.1:8080/dramaturg/
EOF
}

upload() {
  echo "Uploading $SITE_DIR/ to ${REMOTE_HOST}:${REMOTE_DIR}"
  echo "This writes only to the staging directory. It does not run the Apache copy script."
  rsync -avz --progress "${RSYNC_EXCLUDES[@]}" "$SITE_DIR"/ "${REMOTE_HOST}:${REMOTE_DIR}"
}

do_assemble=0
do_upload=0

if [[ $# -eq 0 ]]; then
  do_assemble=1
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --assemble) do_assemble=1 ;;
    --upload) do_assemble=1; do_upload=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
  shift
done

if [[ "$do_assemble" -eq 1 ]]; then
  assemble
fi

if [[ "$do_upload" -eq 1 ]]; then
  upload
fi
