cat <<'EOF' > health_check.sh
#!/bin/bash
set -euo pipefail

# 磁盘空间
disk_usage=$(df / | tail -1 | awk '{print $5}')
# 负载
load_avg=$(uptime | awk -F'load average:' '{print $2}' | cut -d',' -f1 | xargs)
# SSH 状态
sshd_status=$(pgrep sshd > /dev/null && echo "active" || echo "inactive")

# JSON 输出
cat <<JSON
{
  "disk_usage": "$disk_usage",
  "load_avg": $load_avg,
  "sshd_status": "$sshd_status"
}
JSON
EOF