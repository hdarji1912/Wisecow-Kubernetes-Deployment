
#!/bin/bash

# System Health Monitoring Script

LOG_FILE="./system-health.log"

CPU_THRESHOLD=80
MEMORY_THRESHOLD=80
DISK_THRESHOLD=80
PROCESS_THRESHOLD=300

# Log messages to console and log file
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "========== SYSTEM HEALTH CHECK STARTED =========="

# 1. CPU Usage
CPU_IDLE=$(top -bn1 | awk -F',' '/Cpu\(s\)/ {for(i=1;i<=NF;i++) if($i ~ /id/) {gsub(/[^0-9.]/,"",$i); print $i; exit}}')

if [[ -z "$CPU_IDLE" ]]; then
    log_message "WARNING: Unable to read CPU usage"
else
    CPU_USAGE=$(awk -v idle="$CPU_IDLE" 'BEGIN {printf "%.0f", 100-idle}')
    log_message "CPU Usage: ${CPU_USAGE}%"

    if (( CPU_USAGE > CPU_THRESHOLD )); then
        log_message "ALERT: CPU usage exceeded ${CPU_THRESHOLD}%!"
    fi
fi

# 2. Memory Usage
MEMORY_USAGE=$(free | awk '/Mem:/ {printf "%.0f", ($3/$2)*100}')

log_message "Memory Usage: ${MEMORY_USAGE}%"

if (( MEMORY_USAGE > MEMORY_THRESHOLD )); then
    log_message "ALERT: Memory usage exceeded ${MEMORY_THRESHOLD}%!"
fi

# 3. Disk Usage
DISK_USAGE=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

log_message "Root Disk Usage: ${DISK_USAGE}%"

if (( DISK_USAGE > DISK_THRESHOLD )); then
    log_message "ALERT: Disk usage exceeded ${DISK_THRESHOLD}%!"
fi

# 4. Running Processes
PROCESS_COUNT=$(ps -e --no-headers | wc -l)

log_message "Running Processes: ${PROCESS_COUNT}"

if (( PROCESS_COUNT > PROCESS_THRESHOLD )); then
    log_message "ALERT: Running process count exceeded ${PROCESS_THRESHOLD}!"
fi

# 5. Important Service Checks

# Docker Service Check
if systemctl is-active --quiet docker; then
    log_message "Docker Status: RUNNING"
else
    log_message "WARNING: Docker is NOT RUNNING"
fi

# Kubelet Process Check
if pgrep -x kubelet > /dev/null; then
    log_message "Process Status: kubelet is RUNNING"
else
    log_message "WARNING: kubelet is NOT RUNNING"
fi

log_message "========== SYSTEM HEALTH CHECK COMPLETED =========="
