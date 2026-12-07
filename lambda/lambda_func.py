import boto3
import os
import logging
from datetime import datetime, timezone, timedelta

s3 = boto3.client("s3")
logger = logging.getLogger()
logger.setLevel(logging.INFO)
BUCKET_NAME = os.environ["BUCKET_NAME"]
BACKUP_PREFIX = "backups/"
MAX_BACKUP_AGE_HOURS = int(
    os.environ.get("MAX_BACKUP_AGE_HOURS", "24")
)

    
def lambda_handler(event, context):
    logger.info("Starting S3 backup health check")
    response = s3.list_objects_v2(
        Bucket=BUCKET_NAME,
        Prefix=BACKUP_PREFIX
    )
    objects = response.get("Contents", [])
    backups = [
        obj for obj in objects
        if obj["Key"].endswith(".tar.gz")
    ]
    if not backups:
        logger.error("No backup archives found in S3")
        raise Exception("Backup check failed: no backups found")
    latest_backup = max(
        backups,
        key=lambda obj: obj["LastModified"]
    )
    backup_time = latest_backup["LastModified"]
    current_time = datetime.now(timezone.utc)
    backup_age = current_time - backup_time
    logger.info("Latest backup: %s", latest_backup["Key"])
    logger.info("Backup timestamp: %s", backup_time)
    logger.info("Backup age: %s", backup_age)
    if backup_age > timedelta(hours=MAX_BACKUP_AGE_HOURS):
        logger.error("Latest backup is older than allowed limit")
        raise Exception("Backup check failed: backup is too old")
    logger.info("SUCCESS: Recent backup is available in S3")
    return {
        "status": "SUCCESS",
        "latest_backup": latest_backup["Key"],
        "backup_age_hours": round(
            backup_age.total_seconds() / 3600, 2
        )
    }
