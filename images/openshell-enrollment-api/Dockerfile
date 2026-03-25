FROM python:3.12-slim

WORKDIR /app

COPY images/openshell-enrollment-api/server.py /app/server.py

ENV PYTHONUNBUFFERED=1

EXPOSE 8080

USER 65532:65532

CMD ["python3", "/app/server.py"]
