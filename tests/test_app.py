"""Unit tests for the Hello World API."""
import pytest
from app.main import app as flask_app


@pytest.fixture
def client():
    """Provide a Flask test client."""
    flask_app.config["TESTING"] = True
    with flask_app.test_client() as client:
        yield client


def test_health_endpoint(client):
    """GET /health should return 200 and status ok."""
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_root_endpoint(client):
    """GET / should return 200 and a greeting message."""
    response = client.get("/")
    assert response.status_code == 200
    assert response.get_json() == {"message": "Hello, CI/CD!"}


def test_unknown_endpoint_returns_404(client):
    """Unknown routes should return 404."""
    response = client.get("/does-not-exist")
    assert response.status_code == 404
