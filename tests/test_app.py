import importlib.util
from pathlib import Path

MODULE_PATH = Path(__file__).parents[1] / "app" / "app.py"
spec = importlib.util.spec_from_file_location("flask_app", MODULE_PATH)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
client = module.app.test_client()

def test_home_returns_service_information():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json["service"] == "flask-api"

def test_health_endpoint():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json == {"status": "healthy"}

def test_create_user_validates_required_fields():
    response = client.post("/users", json={"name": "Test"})
    assert response.status_code == 400
