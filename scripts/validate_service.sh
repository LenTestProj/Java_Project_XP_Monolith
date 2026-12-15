#!/bin/bash

set -e

APP_ROOT="/opt/java-xp-monolith"
APP_URL="http://127.0.0.1:8080/actuator/health"
MAX_ATTEMPTS=30

echo "Starting ValidateService hook..."

# Check whether Spring Boot health endpoint responds
for attempt in $(seq 1 "$MAX_ATTEMPTS")
do
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
        --connect-timeout 3 \
        --max-time 5 \
        "$APP_URL" || true)

    echo "Attempt $attempt: HTTP status $HTTP_CODE"

    if [ "$HTTP_CODE" = "200" ]; then
        echo "Application health check successful."
        echo "ValidateService completed successfully."
        exit 0
    fi

    sleep 2
done

echo "ERROR: Application health check failed."
echo "Initiating rollback to the previous release..."

# Restore the previous release
/bin/bash "$APP_ROOT/deployment-scripts/rollback.sh"

echo "Rollback command completed."

# Mark deployment validation as failed
exit 1
