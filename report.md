## Lab03:自动化运维实战

### 任务A：服务器体检脚本

#### WSL：

1. 连接Win/WSL（本地为MacOS，连接Windows/WSL）
> ssh win-home

2. 编写脚本
```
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
```
![脚本编写](./jpg/a-1.png)

3. 赋予权限并执行验证
> chmod +x health_check.sh
> ./health_check.sh

![脚本执行](./jpg/a-2.png)

![验证](./jpg/a-3.png)

4.退出回到Mac
> exit

* asciinema录屏链接lab03_A.cast：https://asciinema.org/a/iPgkb1oA9YhoRCah

#### 共享服务器：

按照在WSL上的相同步骤，将脚本复制到共享服务器上，然后执行验证。

![退出](./jpg/a-4.png)

* asciinema录屏链接lab03_A2.cast：https://asciinema.org/a/ZXWQLUcpLrK13ZIy

### 任务B：个人环境自动化 (Ansible)
使用 Ansible 管理你在共享服务器上的个人配置 (Dotfiles)。

1. 创建配置文件夹
> mkdir -p my_config

2. 创建 .bash_aliases
> echo "alias ll='ls -al'" > my_config/.bash_aliases

![](./jpg/b-1.png)

3. 创建 hosts.ini 
```
cat <<EOF > hosts.ini
[servers]
my_remote ansible_host=远程服务器IP ansible_user=用户名
EOF
```
![](./jpg/b-2.png)

4. 创建 deploy.yml
```
cat <<EOF > deploy.yml
- hosts: servers
  tasks:
    - name: Ensure .config exists
      file: path=~/.config state=directory
    - name: Copy aliases
      copy: src=my_config/.bash_aliases dest=~/.bash_aliases
    - name: Source in .bashrc
      lineinfile:
        path: ~/.bashrc
        line: "source ~/.bash_aliases"
        create: yes
EOF
```
![](./jpg/b-3.png)

执行并演示幂等性：

第一次（会显示 changed）：
> ansible-playbook -i hosts.ini deploy.yml

![first](./jpg/b-4.png)

第二次（验证 changed=0）：
> ansible-playbook -i hosts.ini deploy.yml

![second](./jpg/b-5.png)

* asciinema录屏链接lab03_A2.cast：https://asciinema.org/a/oeNxI3v0kw81g1ak

### 问题与解决

1. Ansible 在运行 deploy.yml 时，找不到名为 servers 的主机组。
原因：刚才通过 cat <<EOF > hosts.ini 写入文件时，内容没有正确保存，或者文件名/路径不对。

![problem](./jpg/q-1.png)

* 解决方法：检查 hosts.ini 文件内容是否正确
    ```
    cat <<EOF > hosts.ini
    [servers]
    linux4ai ansible_host=172.18.114.137 ansible_user=a202412063064 ansible_port=22

    [servers:vars]
    ansible_ssh_common_args='-o StrictHostKeyChecking=no'
    EOF
    ```
![](./jpg/r-1.png)

2. Mac 上 Python 环境常见的 SSL 证书校验失败问题。简单来说，就是 asciinema（它是用 Python 写的）在尝试上传文件到官网时，找不到用来验证安全连接（HTTPS）的证书。

![problem](./jpg/q-2.png)

* 解决方法：临时或永久性地手动指定环境变量
    在 Conda 环境中，证书通常存放在特定的路径下。
    因此，可以尝试在终端中运行下面这一整行命令：

    ```
    SSL_CERT_FILE=$(python -c "import os; print(os.path.join(os.environ['CONDA_PREFIX'], 'ssl/cert.pem'))")
    ```
![](./jpg/r-2.png)