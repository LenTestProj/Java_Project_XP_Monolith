#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
RELEASES_DIR="$APP_ROOT/releases"

CURRENT_LINK="$APP_ROOT/current"
LAST_KNOWN_GOOD="$APP_ROOT/last-known-good"
TEMP_LINK="$APP_ROOT/current.rollback"

APP_URL="http://127.0.0.1:8080/actuator/health"
MAX_ATTEMPTS=30

echo "Starting rollback..."

# Verify last-known-good symlink exists
if [ ! -L "$LAST_KNOWN_GOOD" ]; then
    echo "ERROR: Last-known-good symlink not found"
    exit 1
fi

# Resolve last-known-good release
PREVIOUS_RELEASE=$(readlink -f "$LAST_KNOWN_GOOD")

# Ensure target belongs to releases directory
case "$PREVIOUS_RELEASE" in
    "$RELEASES_DIR"/*)
        ;;
    *)
        echo "ERROR: Invalid last-known-good release path"
        exit 1
        ;;
esac

# Verify previous release JAR
if [ ! -f "$PREVIOUS_RELEASE/app.jar" ]; then
    echo "ERROR: Last-known-good JAR not found"
    exit 1
fi

echo "Restoring release: $PREVIOUS_RELEASE"

# Protect against unexpected temporary path
if [ -e "$TEMP_LINK" ] && [ ! -L "$TEMP_LINK" ]; then
    echo "ERROR: Temporary rollback path is not a symlink"
    exit 1
fi

# Create temporary symlink
rm -f "$TEMP_LINK"
ln -s "$PREVIOUS_RELEASE" "$TEMP_LINK"

# Atomically restore previous release
mv -Tf "$TEMP_LINK" "$CURRENT_LINK"

echo "Current release restored."

# Restart Spring Boot
systemctl restart java-xp-monolith

echo "Checking application and database health..."

# Verify HTTP health
for attempt in $(seq 1 "$MAX_ATTEMPTS")
do
    RESPONSE=$(curl -s --connect-timeout 3 --max-time 5 "$APP_URL" || true)

    echo "Attempt $attempt: $RESPONSE"

    if echo "$RESPONSE" | jq -e '.status == "UP"' > /dev/null 2>&1; then
        echo "Rollback successful."
        echo "Application and database are healthy."
        exit 0
    fi

    sleep 2
done

echo "ERROR: Rollback application health check failed."
exit 1