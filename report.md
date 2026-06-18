### Lab03b：Docker容器实战

#### 任务1:Hello Docker

1. 检查版本：
> docker --version
![](./jpg/1-1.png)

2. 运行Nginx：
> docker run -d -p 8080:80 --name my-web nginx:alpine
![](./jpg/1-2.png)

3. 验证
> curl http://localhost:8080

![](./jpg/1-5.jpeg)

打开浏览器访问 http://localhost:8080，看到 "Welcome to nginx!" 页面
![](./jpg/r-1.png)

4. 停止并清理:
> docker stop my-web
> docker rm my-web

![](./jpg/1-6.png)

#### 任务2: 构建Python Web应用

1. 准备代码：创建app.py:
```
from flask import Flask
import os

app = Flask(__name__)

@app.route('/')
def hello():
    return f"Hello from Container! Hostname: {os.environ.get('HOSTNAME')}"

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
```
![](./jpg/2-1.png)

创建requirements.txt:
> flask

![](./jpg/2-2.png
)
2. 创建Dockerfile:
```
FROM python:3.9-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt -i https://pypi.tuna.tsinghua.edu.cn/simple
COPY app.py .
CMD ["python", "app.py"]
```
![](./jpg/2-3.png)

3. 构建镜像

> docker build -t my-flask-app:v1 .

![](./jpg/2-4.png)

4. 运行并验证 
```
docker run -d -p 5000:5000 --name flask-app my-flask-app:v1
curl http://localhost:5000
```
![](./jpg/2-5.png)

![](./jpg/2-6.png)

打开浏览器访问 http://localhost:5001

![](./jpg/r-2.png)

#### 任务3：数据持久化

1. 创建挂载目录
```
 mkdir -p ~/html
 echo "<h1>Custom Home Page - 3064 Lab</h1>" > ~/html/index.html
```
![](./jpg/3-1.png)
![](./jpg/3-2.png)

2. 运行容器并挂载目录
> docker run -d -p 8081:80 -v ~/html:/usr/share/nginx/html nginx:alpine

![](./jpg/3-3.png)

3. 验证
> curl http://localhost:8081

![](./jpg/3-4.png)

打开浏览器访问 http://localhost:8081
![](./jpg/r-3.png)

#### 任务4:Docker Compose 多容器应用

1. 创建项目目录:
```
mkdir -p docker-compose-lab && cd docker-compose-lab
编写 app.py:
from flask import Flask
import redis
import os

app = Flask(__name__)
redis_client = redis.Redis(host='redis', port=6379)

@app.route('/')
def hello():
    count = redis_client.incr('visits')
    return f"Visit #{count} from container {os.environ.get('HOSTNAME', 'unknown')}"

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
```

![](./jpg/3-5.png)

2. 编写 Dockerfile:
```
FROM python:3.12-slim
WORKDIR /app
RUN pip install --no-cache-dir flask redis
COPY app.py .
CMD ["python", "app.py"]
```
![](./jpg/3-6.png)

3. 编写 docker-compose.yml:
```
services:
  web:
    build: .
    ports:
      - "5000:5000"
    depends_on:
      - redis

  redis:
    image: redis:7-alpine
    volumes:
      - redis-data:/data

volumes:
  redis-data:
```
![](./jpg/3-8.png)

4. 启动并验证:
(1) 启动所有服务
> docker compose up -d --build
    
![](./jpg/3-7.png)

(2) 查看服务状态
> docker compose ps

![](./jpg/3-11.png)

(3) 多次访问，观察计数器递增
curl http://localhost:5000
curl http://localhost:5000

![](./jpg/3-10.png)

* 访问http://localhost:5000网页：
![](./jpg/r-4.png)
![](./jpg/r-5.png)

(4) 查看日志
> docker compose logs web

![](./jpg/3-12.png)

(5) 清理（数据卷一并删除）
docker compose down -v


* 实验asciinema录屏链接：https://asciinema.org/a/jpQzRbSAuqbBw571

#### 问题与解决

在本次实验中，我遇到了由于环境配置以及系统端口占用导致的一系列问题，以下是具体总结：

1. 基础镜像拉取超时 
* 问题现象：执行 docker build 时，终端报错 i/o timeout，无法连接到 auth.docker.io 获取镜像令牌。

![](./jpg/q1.png)

* 原因分析：本地网络环境访问 Docker Hub 官方镜像库不稳定。

* 解决方法：在 Docker Desktop 的 Settings -> Docker Engine 中修改 JSON 配置文件，添加了国内镜像加速器地址（如 daocloud.io 等），并重启了 Docker 服务。

![](./jpg/a1.png)


2. 宿主机端口占用 
* 问题现象：运行容器时报错 bind: address already in use，提示 0.0.0.0:5000 端口已被分配。

![](./jpg/q2.png)

* 原因分析：macOS 系统默认开启了“隔空播放 (AirPlay) 接收器”，该服务强制占用了 5000 端口。

* 解决方法：在系统设置中关闭了“AirPlay 接收器”。
在 Docker 运行命令中将宿主机映射端口从 5000 修改为 5001（即 -p 5001:5000）以规避潜在冲突。

![](./jpg/a3.png)

3. 容器命名冲突 
* 问题现象：重新运行容器时报错 Conflict. The container name "/flask-app" is already in use。
![](./jpg/q3.png)
* 原因分析：之前运行失败的容器虽然没有启动成功，但其名称已被占用。

* 解决方法：使用 docker rm -f flask-app 强制删除已存在的同名容器，然后再重新创建。
 

4. Docker Compose 构建缺少文件 
* 问题现象：执行 docker compose up 时报错 failed to read dockerfile: no such file or directory。
![](./jpg/q4.png)

* 原因分析：在新的 docker-compose-lab 目录下只创建了配置文件，忘记将 app.py 和 Dockerfile 复制或创建到当前目录下。
![](./jpg/a4.png)

* 解决方法：在当前目录下重新补齐了对应的 app.py 和 Dockerfile，并确保 docker-compose.yml 中的路径定义正确。

5. Docker Compose 映射未生效
* 问题现象：启动 Compose 后，使用 curl http://localhost:5001 提示连接失败，且 docker compose ps 显示端口未正常映射。
![](./jpg/q5.png)

* 原因分析：修改 docker-compose.yml 端口配置后，直接执行 up 可能未触发配置更新，或旧容器仍占用了 5001 端口。

* 解决方法：执行 docker compose down 彻底停止服务，并删除旧的任务容器，确保配置文件中端口为 5001:5000 后，再次执行 docker compose up -d。

![](./jpg/a5.png)

