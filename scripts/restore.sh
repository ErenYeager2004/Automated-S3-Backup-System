#!/bin/bash
set -euo pipefail
PROJECT_DIR="$HOME/automated-s3-backup"
RESTORE_BASE="$PROJECT_DIR/restored"
# Check backup filename argument
if [ "$#" -ne 1 ]; then
   echo "Usage: ./scripts/restore.sh BACKUP_FILENAME.tar.gz"
   exit 1
fi
BACKUP_FILE="$1"
# Accept only a filename, not a path
if [[ "$BACKUP_FILE" == */* || "$BACKUP_FILE" != *.tar.gz ]]; then
   echo "ERROR: Provide a valid backup filename ending in .tar.gz"
   exit 1
fi
# Get S3 bucket name
BUCKET_NAME=$(cd "$PROJECT_DIR/terraform" && \
   terraform output -raw backup_bucket_name)
S3_PATH="s3://$BUCKET_NAME/backups"
# Create a unique restoration directory
RESTORE_DIR="$RESTORE_BASE/${BACKUP_FILE%.tar.gz}"
if [ -e "$RESTORE_DIR" ]; then
   echo "ERROR: Restore directory already exists: $RESTORE_DIR"
   exit 1
fi
mkdir -p "$RESTORE_BASE"
# Temporary download directory
TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT
echo "Starting restoration of $BACKUP_FILE"
# Download archive
aws s3 cp "$S3_PATH/$BACKUP_FILE" "$TEMP_DIR/$BACKUP_FILE"
# Download checksum
aws s3 cp "$S3_PATH/$BACKUP_FILE.sha256" \
   "$TEMP_DIR/$BACKUP_FILE.sha256"
# Verify integrity
cd "$TEMP_DIR"
if ! sha256sum -c "$BACKUP_FILE.sha256"; then
   echo "ERROR: Checksum verification failed!"
   exit 1
fi
echo "Checksum verification successful."
# Extract only after verification
mkdir -p "$RESTORE_DIR"
tar -xzf "$TEMP_DIR/$BACKUP_FILE" -C "$RESTORE_DIR"
echo "Restoration completed successfully!"
echo "Restored files are available at: $RESTORE_DIR"
echo "Restored contents:"
ls -lah "$RESTORE_DIR"
