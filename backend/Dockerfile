FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# Cài deps
COPY requirements.txt /app/
RUN pip install --no-cache-dir -r /app/requirements.txt

# Copy mã nguồn và alembic
COPY app /app/app
COPY alembic.ini /app/alembic.ini
COPY alembic /app/alembic

# (tuỳ chọn) PYTHONPATH để 'app' import chắc ăn
ENV PYTHONPATH=/app

CMD ["uvicorn","app.main:app","--host","0.0.0.0","--port","8000"]
