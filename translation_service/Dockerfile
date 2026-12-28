FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1 TRANSLATION_PORT=8767
WORKDIR /app
COPY translation_service/requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r /app/requirements.txt
COPY translation_service/main.py /app/main.py
EXPOSE 8767
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8767", "--workers", "1"]
