FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
COPY deployment_bundle/requirements_api.txt /app/requirements_api.txt
RUN pip install --upgrade pip && pip install -r /app/requirements_api.txt && pip install slowapi==0.1.9 redis==5.2.1
COPY deployment_bundle/api/ /app/api/
COPY deployment_bundle/models/ /app/models/
COPY deployment_bundle/reports/ /app/reports/
COPY api/ai_assistant.py api/ai_scope.py api/network_context.py api/firebase_auth.py /app/api/
COPY api/ai_policy.py api/assistant_rate_limit.py api/trusted_gateway_health.py /app/api/
COPY api/notifications.py /app/api/
COPY deglitch_cloud_deployment_fixed/api/translation_proxy.py /app/api/
COPY deglitch_cloud_deployment_fixed/cloud_entry.py /app/cloud_entry.py
EXPOSE 8000
CMD ["uvicorn", "cloud_entry:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "1"]
