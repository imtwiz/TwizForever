FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY bot.py docs.py ./
RUN useradd -m twizbot && mkdir -p /data && chown twizbot /data
USER twizbot
CMD ["python", "-u", "bot.py"]
