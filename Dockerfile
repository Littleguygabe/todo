FROM python:3.13-slim
WORKDIR /app
COPY server.py index.html ./
COPY vendor ./vendor
ENV DATA_FILE=/data/board.json PYTHONUNBUFFERED=1
EXPOSE 8000
CMD ["python", "server.py"]
