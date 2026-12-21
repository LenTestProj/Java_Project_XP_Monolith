#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
RELEASES_DIR="$APP_ROOT/releases"
STATE_DIR="$APP_ROOT/deployment-state"
LAST_KNOWN_GOOD="$APP_ROOT/last-known-good"

echo "Starting BeforeInstall hook..."

# Verify CodeDeploy deployment ID
if [ -z "$DEPLOYMENT_ID" ]; then
    echo "ERROR: DEPLOYMENT_ID is missing"
    exit 1
fi

# Validate deployment ID format
case "$DEPLOYMENT_ID" in
    d-*) ;;
    *)
        echo "ERROR: Invalid deployment ID format"
        exit 1
        ;;
esac

# Create required directories
mkdir -p "$RELEASES_DIR"
mkdir -p "$STATE_DIR"
mkdir -p "$APP_ROOT/staging"
mkdir -p "$APP_ROOT/deployment-scripts"

RELEASE_DIR="$RELEASES_DIR/$DEPLOYMENT_ID"
PREVIOUS_RELEASE_FILE="$STATE_DIR/$DEPLOYMENT_ID.previous"

# Require an existing last-known-good symlink
if [ ! -L "$LAST_KNOWN_GOOD" ]; then
    echo "ERROR: Last-known-good symlink is missing."
    echo "Deployment cannot continue without a verified rollback release."
    exit 1
fi

# Resolve last-known-good release
PREVIOUS_RELEASE=$(readlink -f "$LAST_KNOWN_GOOD")

# Ensure the target belongs to the releases directory
case "$PREVIOUS_RELEASE" in
    "$RELEASES_DIR"/*)
        ;;
    *)
        echo "ERROR: Invalid last-known-good target"
        exit 1
        ;;
esac

# Verify previous release JAR
if [ ! -f "$PREVIOUS_RELEASE/app.jar" ]; then
    echo "ERROR: Last-known-good JAR not found"
    exit 1
fi

# Record previous known-good release
echo "$PREVIOUS_RELEASE" > "$PREVIOUS_RELEASE_FILE"

echo "Last-known-good release recorded: $PREVIOUS_RELEASE"

# Create the new release directory
mkdir -p "$RELEASE_DIR"

echo "Prepared release directory: $RELEASE_DIR"
echo "BeforeInstall completed successfully."