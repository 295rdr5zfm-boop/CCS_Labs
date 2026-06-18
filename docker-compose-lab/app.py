from flask import Flask
import redis
import os

app = Flask(__name__)
# 注意：这里 host 指向 docker-compose.yml 里的 redis 服务名
redis_client = redis.Redis(host='redis', port=6379)

@app.route('/')
def hello():
    count = redis_client.incr('visits')
    return f"Visit #{count} from container {os.environ.get('HOSTNAME', 'unknown')}"

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
