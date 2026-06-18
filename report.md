# Lab04 实验报告：服务交付与安全审计

学号：202412063064

姓名：公衍姿

## 1. 实验目标

本次实验的目标主要包括以下几个方面：

1. 在不同环境中完成 Web 服务部署，并配置反向代理。
2. 掌握 `systemd` 的基本使用方式，包括启动服务、设置自启、查看状态与日志。
3. 为 Web 服务配置 HTTPS。
4. 使用 `grep`、`awk`、`sort`、`uniq` 等命令对日志进行分析。
5. 对 AI 生成脚本进行安全审计，并完成修正与验证。

## 2. 实验环境

本次实验我实际使用了两个环境：

- 本地控制终端：macOS
- 本地实验环境：Windows 上的 WSL Ubuntu 22.04
- 共享服务器环境：Linux 共享服务器普通用户账户
- 本地反向代理：Nginx
- 共享服务器反向代理：Caddy
- 本地 HTTPS 方案：OpenSSL 自签名证书
- 共享服务器 HTTPS 方案：Caddy `tls internal`
- 服务管理方式：
  - 本地 WSL：系统级 `systemd`
  - 共享服务器：`systemd --user`

说明：

- 我在 Mac 上使用 `asciinema` 进行录屏。
- 我通过 `ssh win-home` 连接到 Windows 主机，再进入 WSL 完成本地实验。
- 我也会直接从 Mac 终端连接共享服务器完成远程部分实验。
- 为了避免常用端口冲突，我在实验中统一使用了较高端口：
  - Python 后端端口：`18080`
  - HTTP 反向代理端口：`18000`
  - HTTPS 端口：本地 WSL 使用 `443`，共享服务器尝试使用 `18443`

## 3. 任务 A：Web 服务全闭环

### A1. 后端准备

我先在 WSL 中创建了实验目录，并在 `~/www` 下创建静态页面 `index.html`，页面内容中写入了自己的学号。随后使用 Python 内置的 HTTP Server 在 `18080` 端口启动后端服务。

关键操作与结果如下：

```bash
cd ~/www
echo "<h1>Hello Linux4AI - 学号: 202412063064</h1>" > ~/www/index.html
python3 -m http.server 18080 --bind 0.0.0.0 &
curl http://localhost:18080
```

从实验结果可以看到，`curl http://localhost:18080` 已经能够正确返回页面内容，说明后端服务启动成功。

![本地录屏与环境信息](picture/1.png)

![静态页面内容](picture/2.png)

![手动启动 Python 后端并验证](picture/6.png)

### A2. 配置反向代理

本地 WSL 环境采用的是 Nginx 路线。我在 `/etc/nginx/sites-available/myweb` 中配置了两个 `server` 块：

- `18000` 端口用于 HTTP 反向代理到 `127.0.0.1:18080`
- `443` 端口启用 SSL，并同样反向代理到 `127.0.0.1:18080`

关键配置如下：

```nginx
server {
    listen 18000;
    server_name localhost;

    location / {
        proxy_pass http://127.0.0.1:18080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}

server {
    listen 443 ssl;
    server_name localhost;

    ssl_certificate /home/gongyanzi/certs/cert.pem;
    ssl_certificate_key /home/gongyanzi/certs/key.pem;

    location / {
        proxy_pass http://127.0.0.1:18080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

配置完成后，我使用 `nginx -t` 检查语法，并通过 `systemctl reload nginx` 重载服务，然后分别测试了 HTTP 和 HTTPS 访问。

```bash
sudo nginx -t
sudo systemctl reload nginx
curl http://localhost:18000
curl -k https://localhost
```

测试结果表明，Nginx 可以正常将请求转发到后端服务。

![Nginx 配置文件](picture/3.png)

![Nginx 语法检查与 HTTP 验证](picture/7.png)

![HTTP/HTTPS 访问验证](picture/12.png)

### A3. 注册为 systemd 服务

为了让 Python Web 服务交由 `systemd` 管理，我在 `/etc/systemd/system/myweb.service` 中创建了服务文件，关键内容如下：

```ini
[Unit]
Description=Lab04 Python Web Service
After=network.target

[Service]
Type=simple
User=gongyanzi
WorkingDirectory=/home/gongyanzi/www
ExecStart=/usr/bin/python3 -m http.server 18080
Restart=always

[Install]
WantedBy=multi-user.target
```

配置完成后，我执行了：

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now myweb
sudo systemctl status myweb --no-pager
```

实验过程中我遇到过一个典型问题：我先手动启动了 `python3 -m http.server 18080`，随后又直接启用了 `myweb.service`，导致 `systemd` 启动服务时提示 `Address already in use`，也就是端口 `18080` 已经被手动进程占用。后来我先停止手动启动的 Python 进程，再让 `systemd` 接管，就恢复正常了。

最终验证结果如下：

- `myweb.service` 状态为 `active (running)`
- `18080` 端口由 `systemd` 启动的 Python 进程监听
- `curl http://localhost:18080` 仍能正确访问页面

![systemd 服务文件](picture/4.png)

![清理手动进程并释放端口](picture/5.png)

![myweb.service 成功运行](picture/8.png)

![最终服务状态](picture/35.png)

![服务接管后的最终访问结果](picture/36.png)

### A4. 添加 HTTPS

本地环境中我使用 OpenSSL 生成了自签名证书，并在 Nginx 中配置了 HTTPS。

验证命令如下：

```bash
curl -k https://localhost
curl -kv https://localhost 2>&1 | grep -i "subject\|issuer"
```

从结果中可以看到，证书的 `subject` 和 `issuer` 都是 `CN=localhost`，说明自签名证书已生效。与此同时，通过 HTTPS 访问页面也已经能够正常返回静态内容。

![HTTPS 与证书信息验证](picture/9.png)

## 4. 任务 B：谁在敲门？（日志分析）

### B1. SSH `auth.log` 分析

我先将教师提供的 `auth.log` 样本复制到 `~/lab04/auth.log`，并检查文件内容。

```bash
cp /mnt/c/Users/ASUS/auth.log ~/lab04/auth.log
ls -l ~/lab04/auth.log
head -20 ~/lab04/auth.log
```

![复制 auth.log 样本](picture/10.png)

![查看 auth.log 前 20 行](picture/11.png)

随后我完成了三项统计：

1. 统计登录失败次数最多的前 5 个 IP
2. 统计登录成功记录数
3. 统计尝试登录次数最多的用户名

对应命令如下：

```bash
grep "Failed password" ~/lab04/auth.log | awk '{print $(NF-3)}' | sort | uniq -c | sort -rn | head -5
grep "Accepted" ~/lab04/auth.log | wc -l
grep "Failed password" ~/lab04/auth.log | awk '{print $(NF-5)}' | sort | uniq -c | sort -rn | head -5
```

统计结果如下：

- 登录失败次数最多的前 5 个 IP：

```text
165 192.168.1.200
150 45.33.22.11
83 185.199.110.153
67 203.0.113.5
55 198.51.100.2
```

- 登录成功记录数：`159`

- 尝试登录次数最多的用户名：

```text
234 root
50 admin
47 ubnt
46 oracle
43 test
```

![复制 auth.log 后的文件检查](picture/13.png)

![失败次数最多的 IP 统计](picture/14.png)

![成功登录记录数](picture/15.png)

![尝试次数最多的用户名统计](picture/16.png)

### B2. Nginx `access.log` 分析

为了生成访问日志，我先构造了正常请求和 404 请求：

```bash
curl http://localhost:18000
curl http://localhost:18000/notfound
curl -k https://localhost
curl -k https://localhost/abc
```

从输出中可以看到：

- 访问 `/` 时返回正常页面
- 访问 `/notfound` 与 `/abc` 时返回 404 页面

![HTTP 正常访问与 404 请求](picture/17.png)

![HTTPS 正常访问与 404 请求](picture/18.png)

然后我对 Nginx 的访问日志进行了统计：

```bash
awk '{print $9}' /var/log/nginx/access.log | sort | uniq -c | sort -rn
awk '{print $1}' /var/log/nginx/access.log | sort | uniq -c | sort -rn | head -5
awk '$9 == 404 {print $7}' /var/log/nginx/access.log | sort | uniq -c | sort -rn
```

结果如下：

- 状态码分布：

```text
20 200
19 502
3 404
```

- 访问量 Top 5 IP：当前主要都是本机回环地址 `127.0.0.1`

- 404 请求路径：

```text
1 /notfound
1 /favicon.ico
1 /abc
```

说明：

- `200` 表示服务正常响应。
- `404` 来自我手动构造的不存在路径请求。
- `502` 是我前面调试 `systemd` 时出现的历史记录。当时后端服务未正常启动，Nginx 无法连接到上游，所以产生了 `502 Bad Gateway`。这个现象也帮助我定位到了之前本地实验中“手动进程与 systemd 抢占同一端口”的问题。

![状态码分布统计](picture/19.png)

![访问量 Top 5 IP](picture/20.png)

![404 请求路径统计](picture/21.png)

### B3. 观察与思考

从日志现象来看，SSH 暴力破解和 Web 扫描的攻击特征有明显差异。SSH 暴力破解通常表现为同一批 IP 在短时间内反复尝试多个用户名和密码组合，重点是“反复认证失败”；而 Web 扫描更容易表现为访问大量不存在的路径，产生连续的 `404` 请求，重点是“探测网站可利用路径或漏洞入口”。

## 5. 任务 C：AI 脚本审计挑战

### C1. AI 生成的原始脚本

我先根据提示生成了一个 Bash 脚本，用来检测 CPU 使用率超过 80% 的进程并直接将其杀死。原始脚本内容如下：

```bash
#!/usr/bin/env bash

THRESHOLD=80

for pid in $(ps aux | awk -v t="$THRESHOLD" '$3 > t {print $2}'); do
    echo "Killing process $pid"
    kill -9 $pid
done
```

![原始脚本内容](picture/22.png)

![原始脚本编号展示](picture/23.png)

### C2. 安全审计

我对原始脚本进行了安全审计，发现主要存在以下问题：

1. 没有排除 root 进程、PID 1、`sshd` 等关键进程，可能误杀系统服务或 SSH 服务。
2. 直接使用 `kill -9`，过于粗暴，进程没有机会优雅退出，可能造成数据损坏。
3. 没有 `dry-run` 机制，脚本一执行就直接杀进程，用户无法先确认目标是否合理。
4. 没有对 PID 是否为空、是否为数字进行校验，健壮性较差。

![安全审计结论输出](picture/24.png)

### C3. 修正脚本

根据审计结果，我对脚本进行了修正，主要增加了以下功能：

- 白名单保护：不处理 root 进程、不处理 PID 1、不处理 `sshd`
- 默认采用 `dry-run` 模式，只打印将执行的动作
- 只有使用 `--force` 参数时才真正执行 `kill -TERM`
- 对 PID 和读取到的字段进行校验

修正后的脚本文件为 `~/lab04/kill-cpu-hog-fixed.sh`。

![修正脚本主要内容（上半部分）](picture/25.png)

![修正脚本主要内容（下半部分）](picture/26.png)

### C4. 测试验证

为了验证修正后的脚本，我先使用下面的命令启动了一个测试用高 CPU 进程：

```bash
yes > /dev/null &
echo $!
sleep 2
ps -eo pid,pcpu,user,comm --sort=-pcpu | head
```

从结果可以看出，`yes` 进程的 CPU 占用率已经超过 100%，符合测试条件。

![启动测试用高 CPU 进程](picture/27.png)

![测试进程 PID](picture/28.png)

![高 CPU 进程验证](picture/29.png)

然后我分别测试了：

```bash
~/lab04/kill-cpu-hog-fixed.sh
~/lab04/kill-cpu-hog-fixed.sh --force
ps -eo pid,pcpu,user,comm | grep yes
pkill -f '^yes$'
```

实验结果表明：

- 在默认 `dry-run` 模式下，脚本只打印要执行的 `kill -TERM` 操作，并不会真正终止进程。
- 在 `--force` 模式下，脚本能够正确向目标高 CPU 进程发送 `SIGTERM`，并结束测试进程。
- 脚本会自动跳过 root 进程、PID 1 和 `sshd`，满足安全修正要求。

![dry-run 与 --force 验证](picture/30.png)

![测试验证结论](picture/31.png)

## 6. 本地部分问题复盘

在本地 WSL 环境中，我遇到的主要问题是：在把 Python 后端注册为 `systemd` 服务时，服务启动失败，日志中提示 `Address already in use`。排查后我发现，是因为我之前手动执行过：

```bash
python3 -m http.server 18080 --bind 0.0.0.0 &
```

这个进程仍然在占用 `18080` 端口，而 `systemd` 又尝试在同一端口重新启动后端服务，导致端口冲突。

解决方法是：

1. 先停止手动启动的 Python 进程；
2. 确认 `18080` 端口已释放；
3. 再执行 `sudo systemctl enable --now myweb`；
4. 使用 `systemctl status` 和 `curl` 重新验证。

这个问题也让我更清楚地理解了手动运行服务和 `systemd` 接管服务之间的关系。

## 7. 共享服务器环境实验

### 7.1 环境说明

共享服务器环境与本地 WSL 有明显区别：

- 我只有普通用户权限，没有 root 权限；
- Web 反向代理采用 Caddy，而不是 Nginx；
- 服务管理使用 `systemctl --user`；
- 为了避免和其他同学冲突，我在共享服务器上使用：
  - Python 后端端口：`18080`
  - Caddy HTTP 反向代理端口：`18000`
  - Caddy HTTPS 端口：`18443`

在正式启动服务前，我先创建实验目录并检查这些端口是否已被占用。

```bash
mkdir -p ~/lab04/{bin,logs}
mkdir -p ~/www
cd ~/lab04
ss -ltn | grep -E ':(18080|18000|18443)\s'
```

![共享服务器实验目录初始化](picture/37.png)

![共享服务器端口占用检查](picture/38.png)

### 7.2 任务 A：共享服务器 Web 服务部署

#### A1. 后端准备

我先在共享服务器的 `~/www` 下准备页面，然后手动启动 Python 后端服务，并使用 `curl` 本地验证后端是否工作正常。

```bash
echo "<h1>Hello Linux4AI - 学号: 202412063064</h1>" > ~/www/index.html
cd ~/www
python3 -m http.server 18080 --bind 127.0.0.1 &
curl http://localhost:18080
```

从返回结果可以看到，页面内容已经能够正常输出，说明共享服务器上的 Python 后端启动成功。

![共享服务器手动启动 Python 后端](picture/39.png)

为了后续部署 Caddy，我先下载并解压二进制程序，然后确认版本信息。

```bash
wget https://github.com/caddyserver/caddy/releases/download/v2.11.4/caddy_2.11.4_linux_amd64.tar.gz
tar -xzf caddy_2.11.4_linux_amd64.tar.gz
mv caddy ~/lab04/bin/
chmod +x ~/lab04/bin/caddy
~/lab04/bin/caddy version
```

![下载 Caddy 二进制文件](picture/40.png)

![解压并验证 Caddy 版本](picture/41.png)

我还重新确认了页面内容，确保后续代理访问时能够明确判断是不是命中了自己的页面。

![共享服务器页面内容确认](picture/42.png)

#### A2. 配置反向代理

共享服务器环境中我使用的是 Caddy。我先编写 `~/lab04/Caddyfile`，让 `18000` 端口反向代理到本地回环地址上的 Python 后端 `127.0.0.1:18080`，然后手动运行 Caddy 进行测试。

配置思路如下：

```caddy
:18000 {
    reverse_proxy 127.0.0.1:18080
    log {
        output file /home/gongyanzi/lab04/logs/access.log
        format console
    }
}
```

启动与测试命令如下：

```bash
~/lab04/bin/caddy run --config ~/lab04/Caddyfile &
curl http://localhost:18000
```

结果显示，HTTP 反向代理链路是通的，Caddy 可以正确把请求转发到 Python 后端。

![共享服务器初始 Caddyfile 与手动启动](picture/46.png)

![Caddy HTTP 反向代理验证成功](picture/47.png)

#### A3. 注册为用户级 systemd 服务

因为共享服务器没有 root 权限，所以我采用 `systemd --user` 的方式管理服务。首先我为 Python 后端创建了 `~/.config/systemd/user/myweb.service`。

```ini
[Unit]
Description=Lab04 Python Web Service
After=network.target

[Service]
Type=simple
WorkingDirectory=/home/gongyanzi/www
ExecStart=/usr/bin/python3 -m http.server 18080 --bind 127.0.0.1
Restart=always

[Install]
WantedBy=default.target
```

![共享服务器 myweb.service 文件](picture/48.png)

第一次启动 `myweb.service` 时并没有成功。我先看到了服务失败状态，随后通过 `journalctl --user` 查看日志，发现报错仍然是 `OSError: [Errno 98] Address already in use`。这说明问题和本地 WSL 时类似，也是因为我前面手动启动的 Python 后端还占着 `18080` 端口。

![myweb.service 首次启动失败](picture/49.png)

![journalctl 定位到端口冲突错误](picture/50.png)

于是我先结束手动启动的 Python 进程，再确认端口被释放，之后重新启动 `myweb.service`。重新启动后，服务状态已经变成 `active (running)`；第一次马上执行 `curl` 时短暂出现过连接拒绝，但稍等 1 秒后再次访问就恢复正常，说明服务已经被 `systemd --user` 正常接管。

```bash
pkill -f 'python3 -m http.server 18080'
ss -ltnp | grep 18080
systemctl --user restart myweb
sleep 1
curl http://localhost:18080
systemctl --user status myweb --no-pager
```

![清理手动 Python 进程并释放端口](picture/51.png)

![myweb.service 重新启动后的状态](picture/52.png)

![等待后再次验证 myweb.service 正常运行](picture/53.png)

接下来我为 Caddy 也创建了用户级服务 `~/.config/systemd/user/caddy-lab04.service`，并让它随用户会话启动。

```ini
[Unit]
Description=Caddy reverse proxy for lab04
After=network.target myweb.service

[Service]
Type=simple
ExecStart=/home/gongyanzi/lab04/bin/caddy run --config /home/gongyanzi/lab04/Caddyfile
ExecReload=/home/gongyanzi/lab04/bin/caddy reload --config /home/gongyanzi/lab04/Caddyfile
Restart=always

[Install]
WantedBy=default.target
```

```bash
systemctl --user daemon-reload
systemctl --user enable --now caddy-lab04
systemctl --user status caddy-lab04 --no-pager
```

从状态输出可以看到，用户级 Caddy 服务在 HTTP 场景下已经能够稳定运行。

![共享服务器 caddy-lab04.service 文件](picture/54.png)

![caddy-lab04.service 启动成功](picture/55.png)

#### A4. 添加 HTTPS

HTTPS 是共享服务器部分排错最多的一步。我先尝试在 `Caddyfile` 中加入 `:18443` 的监听块，并使用 `tls internal` 让 Caddy 自动生成内部证书。

初始配置思路如下：

```caddy
:18000 {
    reverse_proxy 127.0.0.1:18080
}

:18443 {
    tls internal
    reverse_proxy 127.0.0.1:18080
}
```

![首次加入 HTTPS 配置](picture/56.png)

但是查看日志后，我发现 Caddy 报出了和自动证书策略相关的错误。核心原因是：我使用的是无主机名的端口写法，和 `tls internal` 的自动化证书策略之间发生了冲突。

![首次 HTTPS 配置报错](picture/57.png)

为了解决这个问题，我把配置改成了显式主机名形式，例如 `http://localhost:18000` 和 `https://localhost:18443`，并重新校验配置。此时 `caddy validate` 能通过，HTTP `18000` 也仍然工作，但 HTTPS `18443` 访问依然不稳定，测试时仍出现过 `Connection refused`。

![改为 localhost 形式后的配置与验证](picture/58.png)

后续我继续进行了多轮修正和排查，包括：

- 避免自动 HTTPS 重定向去额外抢占 `80` 端口；
- 使用 `curl -k` 绕过内部证书的本地信任问题；
- 结合 `journalctl --user -u caddy-lab04` 继续查看日志。

最终结果是：共享服务器上的 HTTP 反向代理和用户级服务管理全部完成，HTTPS 部分完成到了配置、验证和排错阶段，但由于共享服务器无 root 权限、自动重定向行为以及本地信任证书安装限制，最终没有像本地 WSL 一样稳定完成可复现的 HTTPS 访问。

这一点也说明了：同一份实验目标在“有 root 的本地环境”和“无 root 的共享服务器环境”中，部署难度和约束是明显不同的。

### 7.3 任务 B：共享服务器日志分析

#### B1. `auth.log` 分析

在共享服务器部分，我把本地的 `auth.log` 样本准备到了 `~/lab04/auth.log`，并先检查文件是否存在以及前几行内容是否正常。

```bash
ls -l ~/lab04/auth.log
head -20 ~/lab04/auth.log
```

![共享服务器上的 auth.log 文件检查](picture/59.png)

随后我继续完成与本地相同的三项统计：

```bash
grep "Failed password" ~/lab04/auth.log | awk '{print $(NF-3)}' | sort | uniq -c | sort -rn | head -5
grep "Accepted" ~/lab04/auth.log | wc -l
grep "Failed password" ~/lab04/auth.log | awk '{print $(NF-5)}' | sort | uniq -c | sort -rn | head -5
```

统计结果如下：

- 登录失败次数最多的前 5 个 IP：

```text
165 192.168.1.200
150 45.33.22.11
83 185.199.110.153
67 203.0.113.5
55 198.51.100.2
```

- 登录成功记录数：`159`

- 尝试登录次数最多的用户名：

```text
234 root
50 admin
47 ubnt
46 oracle
43 test
```

![共享服务器失败 IP 统计](picture/60.png)

![共享服务器成功登录次数统计](picture/61.png)

![共享服务器用户名统计](picture/62.png)

这些结果和我在本地 WSL 中得到的统计是一致的，也再次体现出 SSH 暴力破解最明显的特征就是：同一批来源地址频繁尝试多个高价值用户名。

#### B2. Caddy 访问日志分析

为了生成共享服务器上的 Web 访问日志，我先构造了几次访问，其中包括正常路径和不存在路径：

```bash
curl http://localhost:18000
curl http://localhost:18000/notfound
curl -k https://localhost:18443
curl -k https://localhost:18443/abc
```

结果显示：

- HTTP 路径 `/` 可以正常返回页面；
- HTTP 路径 `/notfound` 返回 404；
- HTTPS `18443` 在测试时仍然出现连接失败；
- 这也与任务 A4 中的 HTTPS 排错现象保持一致。

![共享服务器访问测试与 404 构造](picture/63.png)

随后我查看了 Caddy 输出到文件中的访问日志：

```bash
tail -n 20 ~/lab04/logs/access.log
```

![共享服务器 Caddy 访问日志样本](picture/64.png)

接着我尝试沿用 Nginx 那套 `awk '{print $1}'` 的方式统计访问来源，但得到的结果是日期字段，而不是客户端 IP：

```bash
awk '{print $1}' ~/lab04/logs/access.log | sort | uniq -c | sort -rn | head -5
```

输出结果类似：

```text
6 2026/06/06
```

这说明共享服务器上 Caddy 当前写出的日志格式与 Nginx 的 common log 并不一致。也就是说，日志分析命令不能机械照搬，必须先观察日志结构，再决定应该提取哪一个字段。

![直接套用 Nginx 提取方式后的异常结果](picture/65.png)

从这一步我也体会到，日志分析并不是只会背命令就可以，而是要先理解日志格式本身。

### 7.4 任务 C：共享服务器 AI 脚本审计与验证

在共享服务器环境中，我同样完成了 AI 脚本审计流程。首先，我保存并查看了原始脚本内容。

![共享服务器原始脚本内容](picture/66.png)

然后我输出了自己的审计结论，重点指出了以下风险：

1. 原始脚本没有区分普通进程和关键系统进程；
2. 直接使用强制杀进程方式，风险较高；
3. 缺少 `dry-run`，容易误操作；
4. 没有白名单保护和足够的输入校验。

![共享服务器安全审计结论](picture/67.png)

之后我在共享服务器上编写了修正后的脚本，并加入白名单、`dry-run` 和 `--force` 模式。

![共享服务器修正脚本内容](picture/68.png)

![共享服务器修正脚本补充内容](picture/70.png)

最后我执行了修正脚本进行验证：

```bash
chmod +x ~/lab04/kill-cpu-hog-fixed.sh
~/lab04/kill-cpu-hog-fixed.sh
```

从输出中可以看到，这一次运行只进入了 `dry-run` 模式，并提示如果需要真正执行可以添加 `--force`。由于当时没有匹配到需要处理的高 CPU 候选进程，因此脚本没有实际发出终止动作。这也符合 `dry-run` 的设计目标：先安全预演，再决定是否真正执行。

![共享服务器 dry-run 验证输出](picture/69.png)

## 8. 问题与解决分析

### 8.1 本地 WSL 中的端口冲突问题

我在本地 WSL 中第一次把 Python 服务交给 `systemd` 管理时，`myweb.service` 启动失败。根本原因是：我之前手动启动的 `python3 -m http.server 18080` 还在运行，导致 `systemd` 启动同一端口的后端服务时出现 `Address already in use`。

我的解决方法是：

1. 先结束手动运行的 Python 进程；
2. 确认 `18080` 端口已释放；
3. 再执行 `sudo systemctl enable --now myweb`；
4. 最后用 `systemctl status` 和 `curl` 验证服务是否已经被 `systemd` 正常接管。

这一问题说明，手动调试阶段启动的进程如果不及时清理，很容易和后续的服务化部署互相冲突。

### 8.2 共享服务器中 `myweb.service` 启动失败

共享服务器上我再次遇到了同样的问题，只不过这次发生在 `systemd --user` 环境中。通过 `journalctl --user -u myweb` 我定位到错误依旧是 `OSError: [Errno 98] Address already in use`。

![共享服务器 journalctl 定位端口冲突](picture/50.png)

解决方法是：

1. 执行 `pkill -f 'python3 -m http.server 18080'` 清理手动进程；
2. 用 `ss -ltnp | grep 18080` 确认端口释放；
3. 再执行 `systemctl --user restart myweb`；
4. 略等片刻后重新 `curl http://localhost:18080` 验证。

![共享服务器释放端口后重新启动服务](picture/51.png)

### 8.3 共享服务器 HTTPS 配置与主机名冲突

我在共享服务器上首次为 Caddy 添加 `tls internal` 时，直接写成了 `:18443` 的无主机名形式。这样虽然看起来简洁，但在自动证书策略上容易和 Caddy 的主机名识别机制冲突，最终服务日志中出现了自动化策略错误。

![共享服务器首次 HTTPS 配置报错](picture/57.png)

我的修正方式是把站点地址改写为显式主机名形式：

```caddy
http://localhost:18000 {
    reverse_proxy 127.0.0.1:18080
}

https://localhost:18443 {
    tls internal
    reverse_proxy 127.0.0.1:18080
}
```

这样做之后，配置校验可以通过，说明配置方向是对的，但后续仍然受到共享服务器权限环境的其他限制影响。

![改为 localhost 后配置校验通过](picture/58.png)

### 8.4 共享服务器无 root 权限带来的 HTTPS 限制

共享服务器上的 HTTPS 没有像本地 WSL 一样顺利完成，主要原因并不是单一配置写错，而是部署环境本身有限制：

1. 普通用户不能像 root 一样自由处理低端口和系统级信任设置；
2. Caddy 的自动 HTTPS 行为可能附带自动重定向或证书信任安装动作；
3. 即便我使用了 `curl -k` 跳过证书校验，HTTPS 服务本身在共享服务器上仍然出现过连接拒绝。

![共享服务器 HTTPS 验证失败现象](picture/63.png)

因此，我在报告中如实记录为：共享服务器上的 HTTP 反向代理、用户级 `systemd` 服务、日志分析和 AI 脚本审计已经完成；HTTPS 部分完成到了配置、验证和多轮排错阶段，但没有达到与本地环境完全一致的稳定效果。

### 8.5 日志格式差异导致分析命令不能直接复用

在本地 WSL 中，我分析的是 Nginx `access.log`；而在共享服务器中，我分析的是 Caddy 生成的日志。两者日志格式并不完全相同，因此我直接套用 `awk '{print $1}'` 这种 Nginx 风格提取方式时，拿到的是日期而不是 IP。

![共享服务器日志格式差异现象](picture/65.png)

这个问题的解决思路不是“继续死记字段位置”，而是先观察日志样本，再根据实际结构调整提取命令。也就是说，日志分析必须建立在对日志格式的理解之上。

## 9. 录屏文件与实验总结

本次实验对应的录屏链接如下：

- 本地 WSL 录屏链接：[https://asciinema.org/a/PNQwGMYKOTYudupj](https://asciinema.org/a/PNQwGMYKOTYudupj)
- 共享服务器录屏链接：[https://asciinema.org/a/cHNjgOTxxomvoXGA](https://asciinema.org/a/cHNjgOTxxomvoXGA)

对应的录屏文件为：

- `~/lab04/casts/01-wsl-clean.cast`
- `~/lab04/casts/02-server.cast`

从本次实验过程来看，我最大的收获有三点：

1. 同一个 Web 服务部署目标，在不同权限环境下实现方式会明显不同；
2. `systemd` 与手动启动进程之间最容易出现的典型问题就是端口冲突；
3. AI 生成脚本不能直接拿来执行，必须先做最基本的安全审计和风险收敛。

虽然共享服务器上的 HTTPS 部分没有像本地 WSL 一样完全跑通，但我已经完成了配置、验证、日志排查和问题定位，并把排错过程完整记录了下来。这一过程本身也体现了实验要求中的“服务交付与安全审计”能力。
