#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
APP_URL="http://127.0.0.1:8080/actuator/health"
MAX_ATTEMPTS=30

CURRENT_LINK="$APP_ROOT/current"
LAST_KNOWN_GOOD="$APP_ROOT/last-known-good"
TEMP_LINK="$APP_ROOT/last-known-good.new"

echo "Starting ValidateService hook..."

# Verify deployment ID
if [ -z "$DEPLOYMENT_ID" ]; then
    echo "ERROR: DEPLOYMENT_ID is missing"
    exit 1
fi

RELEASE_DIR="$APP_ROOT/releases/$DEPLOYMENT_ID"

# Verify release JAR
if [ ! -f "$RELEASE_DIR/app.jar" ]; then
    echo "ERROR: Current release JAR not found"
    exit 1
fi

# Verify current symlink points to this deployment
if [ ! -L "$CURRENT_LINK" ]; then
    echo "ERROR: Current path is not a symlink"
    exit 1
fi

CURRENT_RELEASE=$(readlink -f "$CURRENT_LINK")
EXPECTED_RELEASE=$(readlink -f "$RELEASE_DIR")

if [ "$CURRENT_RELEASE" != "$EXPECTED_RELEASE" ]; then
    echo "ERROR: Current symlink does not point to this deployment"
    exit 1
fi

# Ensure last-known-good is not an unexpected file or directory
if { [ -e "$LAST_KNOWN_GOOD" ] || [ -L "$LAST_KNOWN_GOOD" ]; } && [ ! -L "$LAST_KNOWN_GOOD" ]; then
    echo "ERROR: Last-known-good exists but is not a symlink"
    exit 1
fi

echo "Checking application and database health..."

for attempt in $(seq 1 "$MAX_ATTEMPTS")
do
    RESPONSE=$(curl -s --connect-timeout 3 --max-time 5 "$APP_URL" || true)

    echo "Attempt $attempt: $RESPONSE"

    if echo "$RESPONSE" | jq -e '.status == "UP"' > /dev/null 2>&1; then

        echo "Application and database health check successful."

        # Update last-known-good atomically
        rm -f "$TEMP_LINK"
        ln -s "$RELEASE_DIR" "$TEMP_LINK"
        mv -Tf "$TEMP_LINK" "$LAST_KNOWN_GOOD"

        echo "Last-known-good updated: $RELEASE_DIR"
        echo "ValidateService completed successfully."
        exit 0
    fi

    sleep 2
done

echo "ERROR: Application or database health check failed."
echo "Reporting failure to AWS CodeDeploy."
exit 1