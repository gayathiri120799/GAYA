from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_root_endpoint():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["service"] == "Bank Bridge India API"


def test_health_endpoint():
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"
    assert response.json()["database"] == "connected"


def test_metadata_contains_safety_notices():
    response = client.get("/api/v1/meta")
    assert response.status_code == 200
    data = response.json()
    assert data["currency"] == "INR"
    assert "Aadhaar" in data["sensitive_data_notice"]
    assert "approval" in data["application_notice"]


def test_openapi_documents_core_read_endpoints():
    response = client.get("/openapi.json")
    assert response.status_code == 200
    paths = response.json()["paths"]
    assert "/api/v1/banks" in paths
    assert "/api/v1/loan-products" in paths
    assert "/api/v1/rates" in paths
