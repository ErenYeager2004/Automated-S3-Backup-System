#!/bin/bash
set -e
# Configuration
PROJECT_DIR="$HOME/automated-s3-backup"
SOURCE_DIR="$PROJECT_DIR/sample-data"
BACKUP_DIR="$PROJECT_DIR/backups"
LOG_FILE="$PROJECT_DIR/logs/backup.log"
# Get bucket name from Terraform
BUCKET_NAME=$(cd "$PROJECT_DIR/terraform" && terraform output -raw backup_bucket_name)
# Generate timestamp
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
BACKUP_FILE="backup-$TIMESTAMP.tar.gz"
mkdir -p "$BACKUP_DIR"
echo "[$(date)] Starting backup..." >> "$LOG_FILE"
# Compress application data
tar -czf "$BACKUP_DIR/$BACKUP_FILE" -C "$SOURCE_DIR" .
echo "[$(date)] Compression successful: $BACKUP_FILE" >> "$LOG_FILE"
# Calculate local SHA-256 checksum
LOCAL_CHECKSUM=$(sha256sum "$BACKUP_DIR/$BACKUP_FILE" | awk '{print $1}')
echo "$LOCAL_CHECKSUM  $BACKUP_FILE" > "$BACKUP_DIR/$BACKUP_FILE.sha256"
# Upload archive and checksum
aws s3 cp "$BACKUP_DIR/$BACKUP_FILE" \
 "s3://$BUCKET_NAME/backups/$BACKUP_FILE"
aws s3 cp "$BACKUP_DIR/$BACKUP_FILE.sha256" \
 "s3://$BUCKET_NAME/backups/$BACKUP_FILE.sha256"
echo "[$(date)] Upload completed. Starting integrity verification..." >> "$LOG_FILE"
# Download uploaded archive into a temporary directory
VERIFY_DIR=$(mktemp -d)
trap 'rm -rf "$VERIFY_DIR"' EXIT
aws s3 cp "s3://$BUCKET_NAME/backups/$BACKUP_FILE" \
 "$VERIFY_DIR/$BACKUP_FILE"
# Calculate downloaded file checksum
REMOTE_CHECKSUM=$(sha256sum "$VERIFY_DIR/$BACKUP_FILE" | awk '{print $1}')
# Compare checksums
if [ "$LOCAL_CHECKSUM" = "$REMOTE_CHECKSUM" ]; then
   echo "[$(date)] SUCCESS: SHA-256 verification passed for $BACKUP_FILE" >> "$LOG_FILE"
   echo "Backup completed and verified successfully."
else
   echo "[$(date)] ERROR: SHA-256 verification failed for $BACKUP_FILE" >> "$LOG_FILE"
   echo "Backup integrity verification failed!"
   exit 1
fi


