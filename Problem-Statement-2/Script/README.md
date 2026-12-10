# AccuKnox DevOps Trainee Assessment – Problem Statement 2

## Overview

This project implements two objectives from Problem Statement 2 of the AccuKnox DevOps Trainee Practical Assessment using Bash scripting on Ubuntu Linux.

### Selected Objectives

1. **System Health Monitoring Script**
   - Monitor CPU usage.
   - Monitor memory usage.
   - Monitor disk space.
   - Monitor running processes.
   - Generate alerts when predefined thresholds are exceeded.
   - Save monitoring results in a log file.

2. **Application Health Checker**
   - Check application availability using HTTP status codes.
   - Identify whether an application is UP or DOWN.
   - Detect connection failures and timeouts.
   - Perform continuous health checks.
   - Save application monitoring results in a log file.

---

# 1. Environment Setup

## 1.1 Infrastructure

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| Compute Service | Amazon EC2 |
| Operating System | Ubuntu Linux |
| Scripting Language | Bash |
| Monitoring Utilities | top, free, df, ps, pgrep |
| HTTP Client | curl |
| Version Control | Git |
| Repository Hosting | GitHub |

## 1.2 Connect to EC2 Instance

Connect to your Ubuntu EC2 instance:

```bash
ssh -i "wisecow-Deployment.pem" ubuntu@YOUR_EC2_PUBLIC_DNS
```

Update the system:

```bash
sudo apt update
sudo apt upgrade -y
```

Install required utilities:

```bash
sudo apt install -y curl procps
```

Verify the installations:

```bash
curl --version
top -v
free --version
```

---

# 2. Project Directory Structure

Navigate to your existing project repository:

```bash
cd ~/Wisecow-Kubernetes-Deployment
```

Create the Problem Statement 2 directory:

```bash
mkdir -p problem-statement-2
cd problem-statement-2
```

Create the following files:

```text
problem-statement-2/
│
├── system-health-monitor.sh
├── application-health-checker.sh
├── README.md
│
├── system-health.log
└── application-health.log
```

The log files are generated automatically when the scripts execute.

---

# 3. Objective 1 – System Health Monitoring Script

## 3.1 Objective

Develop a Bash script that monitors the health of a Linux system.

The script checks:

- CPU utilization.
- Memory utilization.
- Disk utilization.
- Running process count.
- Important process availability.

If a metric exceeds its configured threshold, the script generates an alert in the console and log file.

## 3.2 Monitoring Thresholds

| Metric | Threshold |
|---|---:|
| CPU Usage | 80% |
| Memory Usage | 80% |
| Disk Usage | 80% |
| Running Processes | 300 |

These thresholds can be customized according to system requirements.

## 3.3 Create the Monitoring Script

Create the script:

```bash
nano system-health-monitor.sh
```

Add the following code:

```bash
#!/bin/bash

# System Health Monitoring Script
# AccuKnox DevOps Assessment

LOG_FILE="./system-health.log"

CPU_THRESHOLD=80
MEMORY_THRESHOLD=80
DISK_THRESHOLD=80
PROCESS_THRESHOLD=300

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

# 5. Important Process Checks
for PROCESS in docker kubelet; do
    if pgrep -x "$PROCESS" > /dev/null; then
        log_message "Process Status: $PROCESS is RUNNING"
    else
        log_message "WARNING: $PROCESS is NOT RUNNING"
    fi
done

log_message "========== SYSTEM HEALTH CHECK COMPLETED =========="
```

Save the file.

## 3.4 Give Execution Permission

```bash
chmod +x system-health-monitor.sh
```

## 3.5 Execute the Script

```bash
./system-health-monitor.sh
```

## 3.6 Expected Output

Example output:

```text
========== SYSTEM HEALTH CHECK STARTED ==========

CPU Usage: 14%
Memory Usage: 38%
Root Disk Usage: 47%
Running Processes: 192

Process Status: docker is RUNNING
Process Status: kubelet is RUNNING

========== SYSTEM HEALTH CHECK COMPLETED ==========

```

Ouput:

## System Health Monitor

![System Health Monitor](../../images/system-health.png)

Actual values depend on your EC2 instance.

## 3.7 Verify the Log File

```bash
cat system-health.log
```

Monitor the log continuously:

```bash
tail -f system-health.log
```

## 3.8 Test Alert Functionality

Temporarily change the thresholds:

```bash
CPU_THRESHOLD=10
MEMORY_THRESHOLD=10
DISK_THRESHOLD=10
```

Execute the script again:

```bash
./system-health-monitor.sh
```

When a metric exceeds the temporary threshold, an alert should appear.

After testing, restore the original thresholds.

---

# 4. Objective 2 – Application Health Checker

## 4.1 Objective

Develop a Bash script that checks whether an application is available and functioning by checking its HTTP response status code.

The script:

- Accepts an application URL.
- Sends an HTTP request using curl.
- Checks the HTTP response code.
- Identifies application status as UP or DOWN.
- Detects connection failures and timeouts.
- Performs continuous monitoring.
- Records results in a log file.

## 4.2 HTTP Status Conditions

| HTTP Response | Application Status |
|---|---|
| 200 OK | UP |
| 301 Redirect | UP |
| 302 Redirect | UP |
| 404 Not Found | DOWN |
| 500 Internal Server Error | DOWN |
| 503 Service Unavailable | DOWN |
| 000 Connection Failure | DOWN |

The script treats HTTP 2xx and 3xx responses as UP.

## 4.3 Create the Application Health Checker

Create the file:

```bash
nano application-health-checker.sh
```

Add the following code:

```bash
#!/bin/bash

# Application Health Checker
# AccuKnox DevOps Assessment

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
```

Save the file.

## 4.4 Give Execution Permission

```bash
chmod +x application-health-checker.sh
```

## 4.5 Test with the Wisecow Application

Use the deployed Wisecow application URL:

```bash
./application-health-checker.sh https://16.59.21.208.nip.io 30
```

This checks the application every 30 seconds.

## 4.6 Expected Output – Application UP

```text
Application Health Monitoring Started

Target URL: https://16.59.21.208.nip.io
Check Interval: 30 seconds

UP: Application is healthy | HTTP Status: 200
UP: Application is healthy | HTTP Status: 200
UP: Application is healthy | HTTP Status: 200
```
Ouput:

## Application Health Checker

![Application Health Checker](../../images/application-health.png)

## 4.7 Test Application DOWN Condition

Use an unavailable local port for testing:

```bash
./application-health-checker.sh http://127.0.0.1:9999 10
```

Expected output:

```text
DOWN: Application is unavailable | HTTP Status: 000
DOWN: Application is unavailable | HTTP Status: 000
```

HTTP status `000` indicates that curl could not obtain an HTTP response.

## 4.8 Verify Application Health Logs

```bash
cat application-health.log
```

Monitor logs continuously:

```bash
tail -f application-health.log
```

Stop continuous monitoring using:

```text
CTRL + C
```

**Note:** This script checks HTTP availability. It does not verify internal business functionality. For deeper health checks, use a dedicated application health endpoint if available.

---

# 5. Final Verification

Run these commands from the `problem-statement-2` directory.

## 5.1 Verify Script Files

```bash
ls -lh
```

## 5.2 Verify Execution Permissions

```bash
ls -l *.sh
```

## 5.3 Execute System Monitoring

```bash
./system-health-monitor.sh
```

## 5.4 Execute Application Monitoring

```bash
./application-health-checker.sh https://16.59.21.208.nip.io 30
```

## 5.5 Verify Log Files

```bash
cat system-health.log
cat application-health.log
```

---

# 6. GitHub Repository Upload

Navigate to the project root:

```bash
cd ~/Wisecow-Kubernetes-Deployment
```

---

# 7. Expected GitHub Directory Structure

```text
Wisecow-Kubernetes-Deployment/
│
├── problem-statement-2/
│   │
│   ├── system-health-monitor.sh
│   ├── application-health-checker.sh
│   ├── README.md
│   ├── system-health.log
│   └── application-health.log
│
├── images/
│
│
├── k8s/
│
├── .github/
│
└── Dockerfile
```

---

# 8. Assessment Requirements Checklist

## Objective 1 – System Health Monitoring

- [x] CPU usage monitoring
- [x] Memory usage monitoring
- [x] Disk space monitoring
- [x] Running process monitoring
- [x] Configurable thresholds
- [x] Console alerts
- [x] Log file reporting

## Objective 2 – Application Health Checker

- [x] Application URL checking
- [x] HTTP status code verification
- [x] UP/DOWN detection
- [x] Connection failure detection
- [x] Timeout handling
- [x] Continuous health monitoring
- [x] Log file reporting

---

# 9. Conclusion

Successfully implemented two objectives from the AccuKnox DevOps Trainee Practical Assessment using Bash scripting on Ubuntu Linux.

**Objective 1:** System Health Monitoring Script monitors CPU, memory, disk usage, and running processes and generates alerts when configured thresholds are exceeded.

**Objective 2:** Application Health Checker monitors application availability using HTTP status codes and identifies whether the application is UP or DOWN.

Both scripts are designed to execute on Linux systems and can be extended for automated monitoring and operational alerting.
