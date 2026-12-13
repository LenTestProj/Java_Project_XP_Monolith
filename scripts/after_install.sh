#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
STAGING_JAR="$APP_ROOT/staging/app.jar"
RELEASE_DIR="$APP_ROOT/releases/$DEPLOYMENT_ID"

echo "Starting AfterInstall hook..."

# Verify that the staged JAR exists
if [ ! -f "$STAGING_JAR" ]; then
    echo "ERROR: Application JAR not found: $STAGING_JAR"
    exit 1
fi

# Verify that the release directory exists
if [ ! -d "$RELEASE_DIR" ]; then
    echo "ERROR: Release directory not found: $RELEASE_DIR"
    exit 1
fi

# Copy the JAR into the new release directory
cp "$STAGING_JAR" "$RELEASE_DIR/app.jar"

# Set ownership and permissions
chown ubuntu:ubuntu "$RELEASE_DIR/app.jar"
chmod 644 "$RELEASE_DIR/app.jar"

echo "Application JAR copied to: $RELEASE_DIR/app.jar"
echo "AfterInstall completed successfully."
