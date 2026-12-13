#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
RELEASE_DIR="$APP_ROOT/releases/$DEPLOYMENT_ID"
CURRENT_LINK="$APP_ROOT/current"
TEMP_LINK="$APP_ROOT/current.new"

echo "Starting ApplicationStart hook..."

# Verify the new JAR exists
if [ ! -f "$RELEASE_DIR/app.jar" ]; then
    echo "ERROR: New application JAR not found"
    exit 1
fi

# Create temporary symlink
rm -f "$TEMP_LINK"
ln -s "$RELEASE_DIR" "$TEMP_LINK"

# Activate new release
mv -Tf "$TEMP_LINK" "$CURRENT_LINK"

echo "Activated release: $RELEASE_DIR"

# Restart Spring Boot
if ! systemctl restart java-xp-monolith; then
    echo "ERROR: Application restart failed"
    /bin/bash "$APP_ROOT/deployment-scripts/rollback.sh"
    exit 1
fi

# Check systemd service state
if ! systemctl is-active --quiet java-xp-monolith; then
    echo "ERROR: Spring Boot service is not active"
    /bin/bash "$APP_ROOT/deployment-scripts/rollback.sh"
    exit 1
fi

echo "ApplicationStart completed successfully."
