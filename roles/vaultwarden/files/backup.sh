#!/bin/bash
set -euo pipefail

DATA_DIR="${1:?Data directory not specified}"
BACKUP_DIR="${2:?Backup directory not specified}"
RETENTION_DAYS="${3:?Retention days not specified}"

TIMESTAMP="$(date -u +%Y%m%d_%H%M%SZ)"
ARCHIVE_PATH="$BACKUP_DIR/vw_$TIMESTAMP.tar.gz"

TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

sqlite3 "$DATA_DIR/db.sqlite3" ".backup '$TEMP_DIR/db.sqlite3'"

# TODO: Create a notification system to alert if the integrity check fails
if ! sqlite3 "$TEMP_DIR/db.sqlite3" "PRAGMA integrity_check;" | grep -q "ok"; then
	echo "Database integrity check failed"
	exit 1
fi

if [[ -e "$BACKUP_DIR/attachments" ]]; then
	cp -r "$DATA_DIR/attachments" "$TEMP_DIR/"
fi

tar -czf "$ARCHIVE_PATH.tmp" -C "$TEMP_DIR" .
mv "$ARCHIVE_PATH.tmp" "$ARCHIVE_PATH"

# Remove old backups
find "$BACKUP_DIR" -maxdepth 1 -type f -name 'vw_*.tar.gz' -mtime +"$RETENTION_DAYS" -delete
