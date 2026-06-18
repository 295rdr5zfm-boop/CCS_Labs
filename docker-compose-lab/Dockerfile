FROM python:3.12-slim
WORKDIR /app
RUN pip install --no-cache-dir flask redis -i https://pypi.tuna.tsinghua.edu.cn/simple
COPY app.py .
CMD ["python", "app.py"]
