from fastapi.testclient import TestClient

from app.main import app


client = TestClient(app)


def test_aadhaar_status_is_not_configured_and_collects_no_data():
    response = client.get("/api/v1/identity/aadhaar/status")

    assert response.status_code == 200
    body = response.json()
    assert body["available"] is False
    assert body["status"] == "not_configured"
    assert body["provider"] is None
    assert "No Aadhaar number" in body["message"]


def test_aadhaar_verification_fails_closed_until_provider_is_approved():
    response = client.post("/api/v1/identity/aadhaar/verify")

    assert response.status_code == 503
    assert "not configured" in response.json()["detail"].lower()
