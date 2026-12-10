
#!/bin/bash

# Application Health Checker

URL="$1"
INTERVAL="${2:-30}"
TIMEOUT=10
LOG_FILE="./application-health.log"

if [[ -z "$URL" ]]; then
    echo "Usage: $0 <application-url> [interval-in-seconds]"
    echo "Example: $0 https://example.com 30"
    exit 1
fi

if ! [[ "$INTERVAL" =~ ^[0-9]+$ ]] || (( INTERVAL < 1 )); then
    echo "ERROR: Interval must be a positive integer."
    exit 1
fi

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "Application Health Monitoring Started"
log_message "Target URL: $URL"
log_message "Check Interval: ${INTERVAL} seconds"

while true; do

    HTTP_CODE=$(curl -L -sS -o /dev/null \
        -w "%{http_code}" \
        --connect-timeout "$TIMEOUT" \
        --max-time "$TIMEOUT" \
        "$URL" 2>/dev/null)

    CURL_STATUS=$?

    if (( CURL_STATUS == 0 )) && [[ "$HTTP_CODE" =~ ^[0-9]{3}$ ]] \
       && (( 10#$HTTP_CODE >= 200 && 10#$HTTP_CODE < 400 )); then

        log_message "UP: Application is healthy | HTTP Status: $HTTP_CODE"

    else

        if (( CURL_STATUS != 0 )); then
            HTTP_CODE="000"
        fi

        log_message "DOWN: Application is unavailable | HTTP Status: $HTTP_CODE"
    fi

    sleep "$INTERVAL"

done
