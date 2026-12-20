#!/bin/bash

set -e

APP_URL="http://127.0.0.1:8080/actuator/health"
MAX_ATTEMPTS=30

echo "Starting ValidateService hook..."

for attempt in $(seq 1 "$MAX_ATTEMPTS")
do
    RESPONSE=$(curl -s --connect-timeout 3 --max-time 5 "$APP_URL" || true)

    echo "Attempt $attempt: $RESPONSE"

    if echo "$RESPONSE" | jq -e '.status == "UP"' > /dev/null 2>&1; then

        echo "Application and database health check successful."
        echo "ValidateService completed successfully."
        exit 0
    fi

    sleep 2
done

echo "ERROR: Application or database health check failed."
echo "Reporting failure to AWS CodeDeploy."
exit 1
