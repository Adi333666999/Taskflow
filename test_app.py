import pytest
from unittest.mock import patch, MagicMock
from app import app


@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client


def test_healthz(client):
    res = client.get("/healthz")
    assert res.status_code == 200
    assert res.get_json() == {"status": "ok"}


@patch("app.get_db")
def test_get_tasks(mock_get_db, client):
    mock_conn = MagicMock()
    mock_cursor = MagicMock()
    mock_cursor.fetchall.return_value = [
        (1, "Linux", False),
        (2, "Docker", True),
    ]
    mock_conn.cursor.return_value = mock_cursor
    mock_get_db.return_value = mock_conn

    res = client.get("/tasks")
    assert res.status_code == 200
    data = res.get_json()
    assert len(data) == 2
    assert data[0] == {"id": 1, "title": "Linux", "done": False}


@patch("app.get_db")
def test_add_task(mock_get_db, client):
    mock_conn = MagicMock()
    mock_cursor = MagicMock()
    mock_cursor.fetchone.return_value = (3, "Terraform", False)
    mock_conn.cursor.return_value = mock_cursor
    mock_get_db.return_value = mock_conn

    res = client.post("/tasks", json={"title": "Terraform"})
    assert res.status_code == 201
    assert res.get_json() == {"id": 3, "title": "Terraform", "done": False}
    mock_conn.commit.assert_called_once()


@patch("app.get_db")
def test_update_task_not_found(mock_get_db, client):
    mock_conn = MagicMock()
    mock_cursor = MagicMock()
    mock_cursor.fetchone.return_value = None
    mock_conn.cursor.return_value = mock_cursor
    mock_get_db.return_value = mock_conn

    res = client.put("/tasks/999", json={"title": "Missing", "done": True})
    assert res.status_code == 404
    assert res.get_json() == {"error": "Task not found"}
