#!/bin/bash

set -Eeuo pipefail

APP_ROOT="/opt/java-xp-monolith"
RELEASES_DIR="$APP_ROOT/releases"

CURRENT_LINK="$APP_ROOT/current"
LAST_KNOWN_GOOD="$APP_ROOT/last-known-good"
TEMP_LINK="$APP_ROOT/current.rollback"

APP_URL="http://127.0.0.1:8080/actuator/health"
SERVICE_NAME="java-xp-monolith"
MAX_ATTEMPTS=30

# Require exactly one deployment ID
if [ "$#" -ne 1 ]; then
    echo "Usage: sudo ./rollback.sh <deployment-id>"
    exit 1
fi

DEPLOYMENT_ID="$1"

# Validate deployment ID format
if [[ ! "$DEPLOYMENT_ID" =~ ^d-[A-Za-z0-9]+$ ]]; then
    echo "ERROR: Invalid deployment ID format."
    exit 1
fi

TARGET_RELEASE="$RELEASES_DIR/$DEPLOYMENT_ID"

echo "Starting rollback..."
echo "Target release: $TARGET_RELEASE"

# Verify target release directory
if [ ! -d "$TARGET_RELEASE" ]; then
    echo "ERROR: Target release does not exist."
    exit 1
fi

# Verify target JAR
if [ ! -f "$TARGET_RELEASE/app.jar" ]; then
    echo "ERROR: Target app.jar not found."
    exit 1
fi

# Resolve current release
CURRENT_RELEASE=$(readlink -f "$CURRENT_LINK")

if [ -z "$CURRENT_RELEASE" ] || [ ! -f "$CURRENT_RELEASE/app.jar" ]; then
    echo "ERROR: Current release is invalid."
    exit 1
fi

# Do not roll back to the same release
if [ "$CURRENT_RELEASE" = "$TARGET_RELEASE" ]; then
    echo "ERROR: Target release is already active."
    exit 1
fi

echo "Current release: $CURRENT_RELEASE"
echo "Rollback target: $TARGET_RELEASE"

# Protect against unexpected temporary path
if [ -e "$TEMP_LINK" ] && [ ! -L "$TEMP_LINK" ]; then
    echo "ERROR: Temporary rollback path is not a symlink."
    exit 1
fi

# Create temporary symlink
rm -f "$TEMP_LINK"
ln -s "$TARGET_RELEASE" "$TEMP_LINK"

# Atomically switch current release
mv -Tf "$TEMP_LINK" "$CURRENT_LINK"

echo "Current release switched."

# Function to restore the original release
restore_original_release() {
    echo "Restoring original release: $CURRENT_RELEASE"

    rm -f "$TEMP_LINK"
    ln -s "$CURRENT_RELEASE" "$TEMP_LINK"
    mv -Tf "$TEMP_LINK" "$CURRENT_LINK"

    if systemctl restart "$SERVICE_NAME"; then
        echo "Original release restored."
    else
        echo "CRITICAL ERROR: Original release restored, but service restart failed."
    fi
}

# Restart application
if ! systemctl restart "$SERVICE_NAME"; then
    echo "ERROR: Service restart failed."
    restore_original_release
    exit 1
fi

echo "Checking application health..."

HEALTHY=false

# Verify application health
for attempt in $(seq 1 "$MAX_ATTEMPTS")
do
    RESPONSE=$(curl -s --connect-timeout 3 --max-time 5 "$APP_URL" || true)

    echo "Attempt $attempt: $RESPONSE"

    if echo "$RESPONSE" | jq -e '.status == "UP"' > /dev/null 2>&1; then
        HEALTHY=true
        break
    fi

    sleep 2
done

# Restore original release if health check fails
if [ "$HEALTHY" != true ]; then
    echo "ERROR: Rollback health check failed."
    restore_original_release
    exit 1
fi

# Update last-known-good after successful validation
rm -f "$TEMP_LINK"
ln -s "$TARGET_RELEASE" "$TEMP_LINK"
mv -Tf "$TEMP_LINK" "$LAST_KNOWN_GOOD"

echo "=================================="
echo "Rollback successful."
echo "Active release: $TARGET_RELEASE"
echo "Last-known-good updated."
echo "=================================="
