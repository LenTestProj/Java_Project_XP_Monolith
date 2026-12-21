#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
CURRENT_LINK="$APP_ROOT/current"
TEMP_LINK="$APP_ROOT/current.new"

echo "Starting ApplicationStart hook..."

# Verify deployment ID
if [ -z "$DEPLOYMENT_ID" ]; then
    echo "ERROR: DEPLOYMENT_ID is missing"
    exit 1
fi

RELEASE_DIR="$APP_ROOT/releases/$DEPLOYMENT_ID"

# Verify the new JAR exists
if [ ! -f "$RELEASE_DIR/app.jar" ]; then
    echo "ERROR: New application JAR not found: $RELEASE_DIR/app.jar"
    exit 1
fi

# Protect against unexpected temporary path
if [ -e "$TEMP_LINK" ] && [ ! -L "$TEMP_LINK" ]; then
    echo "ERROR: Temporary path exists but is not a symlink"
    exit 1
fi

# Create temporary symlink
rm -f "$TEMP_LINK"
ln -s "$RELEASE_DIR" "$TEMP_LINK"

# Atomically activate new release
mv -Tf "$TEMP_LINK" "$CURRENT_LINK"

echo "Activated release: $RELEASE_DIR"

# Restart Spring Boot
if ! systemctl restart java-xp-monolith; then
    echo "ERROR: Application restart failed"
    exit 1
fi

# Check systemd service state
if ! systemctl is-active --quiet java-xp-monolith; then
    echo "ERROR: Spring Boot service is not active"
    exit 1
fi

echo "ApplicationStart completed successfully."