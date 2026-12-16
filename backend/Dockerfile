FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    MPLBACKEND=Agg

WORKDIR /app

COPY backend/requirements.txt /app/backend/requirements.txt
RUN pip install --no-cache-dir -r /app/backend/requirements.txt

COPY backend /app/backend
COPY ml/src/01_preprocessing.py /app/ml/src/01_preprocessing.py
COPY ml/models /app/ml/models

RUN mkdir -p /app/backend/uploads /app/ml/models/runs

WORKDIR /app/backend

EXPOSE 5000

CMD ["gunicorn", "-w", "2", "-b", "0.0.0.0:5000", "--timeout", "180", "app:app"]
