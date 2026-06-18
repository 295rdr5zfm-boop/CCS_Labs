# Lab 02: 权限迷宫与系统排障
## 任务清单
### 任务A：权限迷宫

在你的家目录下创建目录 lab02_perm，完成以下设置：

1. 基本权限: 创建文件 secret.txt，要求：
你自己 (User) 可读写。
你的组 (Group) 没有任何权限。
其他人 (Other) 没有任何权限。
截图 ls -l 结果。

    ![A-1](1.png)

2. ACL 授权:
使用 setfacl 赋予用户 nobody 对 secret.txt 的只读权限。
截图 getfacl 结果。

    ![A-2](2.png)

3. 执行位陷阱:
创建脚本 hello.sh (内容 echo "Hello").
尝试直接运行 ./hello.sh，观察报错。
修正权限并成功运行。

    ![A-3](3.png)

任务A的 asciinema 录屏链接：https://asciinema.org/a/zCySIt6t1y5TZBLu

### 任务 B: 谁占用了我的端口？

1. 在后台运行一个监听 9999 端口的进程：
    > nc -l 9999 &

    ![nc&](nc&.png)

2. 尝试再次运行，观察报错：
    > nc -l 999

    ![nc](nc.png)
 
3. 排障:

* 使用 ss 或 lsof 找出占用 9999 端口的PID。

    ![ss](ss.png)

* 使用 ps 查看该进程的详细信息。

* 使用 kill 终止该进程。

    ![kill](kill.png)

* 再次尝试运行，确认成功。

    ![last](last-nc.png)

* 记录上述所有命令和输出。

任务B的 asciinema 录屏链接：https://asciinema.org/a/12hGcwjisFg1aDo5

### 任务 C: 模拟故障排查

假设系统服务 cron 似乎没有正常工作（仅模拟查询，无需真实故障）：

1. 使用 systemctl status cron 查看当前状态。

    ![c-1](c-1.png)

2. 使用 journalctl -u cron -n 20 查看最近 20 行日志。

    ![c-2](c-2.png)

3. 在日志中找到一次成功的任务执行记录 (CRON[xxx]: (root) CMD...)。

    ![cmd](cmd.png)
    
任务C的 asciinema 录屏链接：https://asciinema.org/a/ePYEVWnrRy9hvzVn

## 问题解决

1. 在执行完 nc -l 9999 后没有反应
![question](question.png)

* 失败原因： 从截图看，你执行 nc -l 9999 后没看到报错，反而能按 ^Z 挂起，这说明系统允许你同时开启多个监听同一个端口的进程（这在某些 WSL 配置下确实会发生）。但这会导致你无法展示“故障报错

* 解决方法 ：

![2](-3.png)
![2](-4.png)
![2](-5.png)

