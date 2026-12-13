#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
RELEASES_DIR="$APP_ROOT/releases"
STATE_DIR="$APP_ROOT/deployment-state"
CURRENT_LINK="$APP_ROOT/current"

echo "Starting BeforeInstall hook..."

# Verify CodeDeploy deployment ID
if [ -z "$DEPLOYMENT_ID" ]; then
    echo "ERROR: DEPLOYMENT_ID is missing"
    exit 1
fi

# Create required directories
mkdir -p "$RELEASES_DIR"
mkdir -p "$STATE_DIR"
mkdir -p "$APP_ROOT/staging"
mkdir -p "$APP_ROOT/deployment-scripts"

# Define this deployment's release and state files
RELEASE_DIR="$RELEASES_DIR/$DEPLOYMENT_ID"
PREVIOUS_RELEASE_FILE="$STATE_DIR/$DEPLOYMENT_ID.previous"

# Record the currently active release
if [ -L "$CURRENT_LINK" ]; then

    PREVIOUS_RELEASE=$(readlink -f "$CURRENT_LINK")

    if [ ! -f "$PREVIOUS_RELEASE/app.jar" ]; then
        echo "ERROR: Previous release JAR not found"
        exit 1
    fi

    echo "$PREVIOUS_RELEASE" > "$PREVIOUS_RELEASE_FILE"

    echo "Previous release recorded: $PREVIOUS_RELEASE"

elif [ -e "$CURRENT_LINK" ]; then

    echo "ERROR: Current path exists but is not a symlink"
    exit 1

else

    # No previous release exists (first deployment)
    : > "$PREVIOUS_RELEASE_FILE"

    echo "No previous release found."

fi

# Create the new release directory
mkdir -p "$RELEASE_DIR"

echo "Prepared release directory: $RELEASE_DIR"
echo "BeforeInstall completed successfully."
