#!/bin/bash
set -euo pipefail

INSTANCE="${1:?Instance name is required as the first argument}"
CONF_FILE="/etc/backup-pull.d/${INSTANCE}.conf"
DATE=$(date +%Y-%m-%d)

if [[ ! -f "${CONF_FILE}" ]]; then
	echo "Configuration file ${CONF_FILE} does not exist." >&2
	exit 1
fi

# Load the configuration file
source "${CONF_FILE}"

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "${TEMP_DIR}"' EXIT

rsync -a --delete \
	-e "ssh -i ${SSH_KEY} -o BatchMode=yes -o StrictHostKeyChecking=accept-new" \
	"${REMOTE_USER}@${REMOTE_HOST}:/" "${TEMP_DIR}/" # No REMOTE_DIR specified, rrsync chroot to the correct directory

export RESTIC_PASSWORD RESTIC_REPOSITORY
mkdir -p "${RESTIC_REPOSITORY}"

restic snapshots >/dev/null 2>&1 || {
	echo "Restic repository not initialized. Initializing..."
	restic init
}

(
	cd "${TEMP_DIR}"
	restic backup . --tag "${INSTANCE}" --tag "backup_pull" --tag "${DATE}"
	restic forget --prune \
		--keep-daily "${KEEP_DAILY:-14}" \
		--keep-weekly "${KEEP_WEEKLY:-8}" \
		--keep-monthly "${KEEP_MONTHLY:-6}" \
		--tag "${INSTANCE}"
)
