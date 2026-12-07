from fastapi.testclient import TestClient

from src.main import app

client = TestClient(app)


def test_root():
    response = client.get("/")
    assert response.status_code == 200
    assert "message" in response.json()


def test_liveness():
    response = client.get("/health/live")
    assert response.status_code == 200
    assert response.json() == {"status": "alive"}


def test_readiness():
    response = client.get("/health/ready")
    assert response.status_code == 200
    assert response.json() == {"status": "ready"}


def test_application_info():
    response = client.get("/api/v1/info")
    assert response.status_code == 200

    data = response.json()
    assert "name" in data
    assert "version" in data
    assert "environment" in data


def test_metrics():
    client.get("/")

    response = client.get("/metrics")

    assert response.status_code == 200
    assert "http_requests_total" in response.text
    assert "http_request_duration_seconds" in response.text
    assert "app_info" in response.text


def test_unknown_endpoint():
    response = client.get("/invalid")
    assert response.status_code == 404
