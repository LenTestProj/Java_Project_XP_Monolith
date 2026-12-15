#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
CURRENT_LINK="$APP_ROOT/current"
TEMP_LINK="$APP_ROOT/current.rollback"

echo "Starting rollback..."

# Check deployment ID
if [ -z "$DEPLOYMENT_ID" ]; then
    echo "ERROR: DEPLOYMENT_ID is missing"
    exit 1
fi

STATE_FILE="$APP_ROOT/deployment-state/$DEPLOYMENT_ID.previous"

# Check whether previous release information exists
if [ ! -f "$STATE_FILE" ]; then
    echo "ERROR: Previous release information not found"
    exit 1
fi

PREVIOUS_RELEASE=$(cat "$STATE_FILE")

# Handle first deployment (no previous release)
if [ -z "$PREVIOUS_RELEASE" ]; then
    echo "No previous release available."
    echo "Stopping application..."

    systemctl stop java-xp-monolith || true

    # Remove failed current symlink
    if [ -L "$CURRENT_LINK" ]; then
        rm -f "$CURRENT_LINK"
    fi

    echo "First deployment rollback completed."
    exit 0
fi

# Verify previous release
if [ ! -f "$PREVIOUS_RELEASE/app.jar" ]; then
    echo "ERROR: Previous release JAR not found"
    exit 1
fi

# Create temporary symlink to previous release
rm -f "$TEMP_LINK"
ln -s "$PREVIOUS_RELEASE" "$TEMP_LINK"

# Atomically restore previous release
mv -Tf "$TEMP_LINK" "$CURRENT_LINK"

echo "Restored previous release: $PREVIOUS_RELEASE"

# Restart Spring Boot using previous release
systemctl restart java-xp-monolith

# Verify previous application is active
if ! systemctl is-active --quiet java-xp-monolith; then
    echo "ERROR: Previous application failed to start"
    exit 1
fi

echo "Rollback completed successfully."
