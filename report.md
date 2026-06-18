# Lab05 Linux哲学践行实验报告

---

# 一、实验目的

本实验通过访问 Linux 系统中的 `/proc` 与 `/sys` 文件系统、使用 `sysctl` 管理内核参数以及构造多级管道命令，深入理解 Unix/Linux 的三大哲学思想：

- 一切皆文件（Everything is a File）
- 做好一件事（Do One Thing Well）
- 文本流（Text Stream）

通过在 WSL、VirtualBox Ubuntu 和共享服务器三个不同环境中的实践操作，体验同一设计理念在不同系统环境中的表现形式及差异。

---

# 二、实验环境

| 环境 | 系统版本 |
|--------|--------|
| WSL2 | Ubuntu 22.04 |
| VirtualBox | Ubuntu 24.04 |
| 共享服务器 | Linux Server |

---

# 三、任务A：一切皆文件——系统信息寻宝

---

# A1 CPU核心数

## 使用命令

```bash
grep -c "^processor" /proc/cpuinfo
```

## WSL环境

### 输出结果
![](./images/a1.png)

---

## VirtualBox环境

### 输出结果

```text
（填写输出）
```

### 截图

> 插入截图

---

## 共享服务器环境

### 输出结果

![](./images/s1.png)

---

### 哲学原则说明

Linux 将 CPU 信息以文本形式存储于 `/proc/cpuinfo` 中。用户无需依赖专用工具，仅通过读取文件即可获得系统硬件信息，体现了“一切皆文件”的设计思想。

### 环境差异分析

WSL2 显示的是宿主 Windows 的 CPU 信息；VirtualBox 显示的是虚拟机分配的 vCPU 数量；共享服务器显示服务器实际分配资源，因此三个环境结果可能不同。

---

# A2 PID1进程信息

## 使用命令

```bash
grep -E "Name|State" /proc/1/status
```

## WSL环境

### 输出结果

![](./images/a2.png)

---

## VirtualBox环境

### 输出结果



---

## 共享服务器环境

### 输出结果

![](./images/s2.png)

---

### 哲学原则说明

Linux 将进程信息映射到 `/proc` 文件系统中，通过读取文件即可获得系统运行状态。

### 环境差异分析

WSL2 的 PID1 通常为 init；Ubuntu 虚拟机通常为 systemd；共享服务器可能受到权限限制。

---

# A3 可用内存

## 使用命令

查看原始值：

```bash
grep MemAvailable /proc/meminfo
```

换算为MB：

```bash
awk '/MemAvailable/ {printf "%.2f MB\n",$2/1024}' /proc/meminfo
```

## WSL环境

![](./images/a3.png)

![](./images/a4.png)

## VirtualBox环境

```text
（填写输出）
```

> 插入截图

---

## 共享服务器环境

![](./images/s3.png)
![](./images/s4.png)
---

### 哲学原则说明

系统内存信息保存在 `/proc/meminfo` 文件中，通过读取文本即可获得实时资源使用情况。

### 环境差异分析

三个环境的可用内存大小受资源分配策略影响，因此结果不同。

---

# A4 文件描述符上限

## 使用命令

```bash
cat /proc/sys/fs/file-max
```

## WSL环境

![](./images/a5.png)

---

## VirtualBox环境

```text
（填写输出）
```

> 插入截图

---

## 共享服务器环境

![](./images/s5.png)

---

### 哲学原则说明

Linux 将内核参数映射为文件，因此系统配置能够像普通文件一样读取。

### 环境差异分析

不同环境由于用途和配置不同，其 file-max 值可能存在较大差异。

---

# A5 网络接口统计

## 使用命令

查看接口：

```bash
ls /sys/class/net/
```

查看接收包数：

```bash
cat /sys/class/net/eth0/statistics/rx_packets
```

查看发送包数：

```bash
cat /sys/class/net/eth0/statistics/tx_packets
```

若接口名不是 eth0，则替换为实际接口名称。

---

## WSL环境

### 输出结果

![](./images/a6.png)
![](./images/a7.png)
![](./images/a8.png)

---

## VirtualBox环境

### 输出结果

```text
（填写输出）
```

### 截图

> 插入截图

---

## 共享服务器环境

### 输出结果

![](./images/s6.png)

---

### 哲学原则说明

Linux 将设备状态映射到 `/sys` 文件系统中，实现设备即文件的设计理念。

### 环境差异分析

WSL常见接口名为 eth0；VirtualBox 常见为 ens33 或 enp0s3；服务器可能为 ens160、eno1 等。

---

# A6 内核参数调优

## WSL环境

### 查看参数

```bash
sysctl net.ipv4.ip_forward
```

### 输出

![](./images/a9.png)

### 临时开启

```bash
sudo sysctl -w net.ipv4.ip_forward=1
```

### 输出

![](./images/a10.png)

---

### 永久配置

```bash
echo "net.ipv4.ip_forward=1" | sudo tee /etc/sysctl.d/99-lab05.conf
sudo sysctl --system
```

### 输出

![](./images/a12.png)
![](./images/a13.png)

---

### 验证

```bash
sysctl net.ipv4.ip_forward
```

### 输出

![](./images/a11.png)
---

## VirtualBox环境

（与WSL相同流程）

> 插入截图

---

## 共享服务器环境

### 查看参数

```bash
sysctl -a | grep net.ipv4.ip_forward
```

### 输出

![](./images/s7.png)

---

### 尝试修改

```bash
sysctl -w net.ipv4.ip_forward=1
```

### 输出

![](./images/s8.png)

---

### 查看权限

```bash
ls -l /proc/sys/net/ipv4/ip_forward
```

### 输出

![](./images/s9.png)

---

### 哲学原则说明

Linux 将内核参数抽象为文件，因此管理员可以通过读写文件或 sysctl 接口修改系统行为。

### 文件权限与系统安全分析

虽然 Linux 提倡“一切皆文件”，但并不意味着所有文件都允许任意修改。内核参数属于关键系统配置，仅 root 用户拥有写权限，从而保证系统稳定性和安全性。

### 三环境差异分析

WSL 和 VirtualBox 拥有 sudo/root 权限，因此能够修改参数；共享服务器属于多用户环境，普通用户仅拥有读取权限，因此修改失败。

---

# 四、任务B：文本流的威力——管道挑战赛

---

# B1 ERROR日志筛选

## 管道命令

```bash
grep "ERROR" system-snapshot.txt | \
awk '{
    printf "%s ",$1;
    for(i=6;i<=NF;i++)
        printf "%s ",$i;
    printf "\n"
}'
```

## 输出结果

![](./images/b1.png)

### 工具职责分析

| 工具 | 职责 |
|--------|--------|
| grep | 筛选ERROR日志 |
| awk | 提取时间和错误信息 |

---

# B2 每服务ERROR计数

## 管道命令

```bash
grep "ERROR" system-snapshot.txt | \
awk '{print $3}' | \
cut -d'[' -f1 | \
sort | uniq -c | sort -rn
```

## 输出结果

![](./images/b2.png)

### 工具职责分析

| 工具 | 职责 |
|--------|--------|
| grep | 筛选ERROR |
| awk | 提取服务字段 |
| cut | 去除PID |
| sort | 排序 |
| uniq -c | 统计次数 |
| sort -rn | 降序排列 |

---

# B3 磁盘使用率Top3

## 管道命令

```bash
grep "^/" system-snapshot.txt | \
awk '{print $5,$6}' | \
sort -rn | head -3
```

## 输出结果

![](./images/b3.png)

### 工具职责分析

| 工具 | 职责 |
|--------|--------|
| grep | 筛选磁盘记录 |
| awk | 提取使用率与挂载点 |
| sort -rn | 按使用率降序排序 |
| head | 取前三条 |

---

# B4 内存占用Top3进程

## 管道命令

```bash
awk '
$1!="USER" && $2~/^[0-9]+$/ {
    printf "%s%% ",$4;
    for(i=11;i<=NF;i++)
        printf "%s ",$i;
    printf "\n"
}' system-snapshot.txt | \
sort -rn | head -3
```

## 输出结果

![](./images/b4.png)

### 工具职责分析

| 工具 | 职责 |
|--------|--------|
| awk | 提取MEM和命令名 |
| sort -rn | 按内存占用排序 |
| head | 取前三名 |

---

# B5 综合统计

## 管道命令

```bash
grep "ERROR" system-snapshot.txt | \
awk '{print $3}' | \
cut -d'[' -f1 | \
sort | uniq -c | sort -rn | \
head -1 | \
awk '{print $2,$1}'
```

## 输出结果

![](./images/b5.png)

### 工具职责分析

| 工具 | 职责 |
|--------|--------|
| grep | 筛选ERROR |
| awk | 提取服务名 |
| cut | 去除PID |
| sort | 排序 |
| uniq -c | 统计次数 |
| sort -rn | 按次数排序 |
| head | 取第一名 |
| awk | 调整输出格式 |

---

# 五、任务C：Unix哲学在我身边

在前几次实验中，我对 Linux 的设计思想有了更加深刻的理解。

首先，在 SSH 登录实验中，我通过配置 `~/.ssh/config` 文件实现快速连接服务器。SSH 的配置完全由文本文件驱动，体现了“一切皆文件”的设计思想。用户无需依赖图形界面，仅通过编辑配置文件即可完成复杂配置。

其次，在权限管理实验中，我使用了 `chmod` 和 `setfacl` 命令管理文件权限。权限本质上也是文件属性的一部分，通过查看文件元数据即可了解访问控制策略。这体现了 Linux 统一的文件抽象模型。

最后，在日志分析和系统管理过程中，我频繁使用 `grep | sort | uniq -c | sort -rn` 等管道命令。每个工具仅负责单一功能：grep 负责过滤、sort 负责排序、uniq 负责统计。多个简单工具通过文本流连接后即可完成复杂任务，充分体现了 Unix “做好一件事”和“文本流”的设计理念。

通过本次实验，我认识到 Linux 的强大并非来源于单个工具功能丰富，而是来源于大量简单工具之间的自由组合能力。

---

# 六、录屏文件

| 文件名 | 内容 |
|----------|----------|
| A-WSL.cast | WSL环境任务A |
| A-VBox.cast | VirtualBox环境任务A |
| A-Server.cast | 共享服务器任务A |
| B.cast | 任务B管道实验 |

---

# 七、录屏链接

WSL录屏：

 https://asciinema.org/a/4l0FY0IPUV4A7ETV

VirtualBox录屏：

```text
（填写链接）
```

共享服务器录屏：

 https://asciinema.org/a/WRXCCB7qv6koO5YH

任务B录屏：

https://asciinema.org/a/NHqGI17kWPkn96um

---

# 八、问题复盘

## 问题描述

共享服务器执行：

```bash
sysctl -w net.ipv4.ip_forward=1
```

提示权限不足。

### 原因分析

普通用户无权修改内核参数。

### 解决方法

使用 root 权限执行修改操作；若处于共享服务器环境，仅进行只读分析并记录报错信息。

---

# 九、实验总结

本实验通过访问 `/proc`、`/sys` 文件系统以及使用 Unix 管道工具，深入理解了 Linux 的设计哲学。通过在不同环境中进行对比实验，进一步认识到 Linux 将硬件、进程、网络和内核参数统一抽象为文件的思想。同时，通过多级管道分析系统数据，体验了“做好一件事”和“文本流”的强大威力。实验不仅提升了 Linux 操作能力，也帮助我建立了从使用工具到理解系统设计思想的认知框架。