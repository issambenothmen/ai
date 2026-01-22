# todo/ai_client.py
import os
import requests


AI_SERVICE_URL = os.getenv("AI_SERVICE_URL", "http://127.0.0.1:8001")
SUGGEST_PRIORITY_ENDPOINT = os.getenv("AI_SUGGEST_PRIORITY_ENDPOINT", "/suggest/priority")


def suggest_priority(task):
    """
    Calls FastAPI AI service and returns (priority, explanation).
    priority expected: low | med | high
    """
    url = f"{AI_SERVICE_URL.rstrip('/')}{SUGGEST_PRIORITY_ENDPOINT}"

    payload = {
        "task": {
            "id": task.id,
            "title": task.title,
            "description": task.description or "",
            "status": task.status,
            "priority": task.priority,
        },
        "context": "",
    }

    resp = requests.post(url, json=payload, timeout=10)
    resp.raise_for_status()
    data = resp.json()

    priority = (data.get("priority") or "").strip().lower()
    explanation = (data.get("explanation") or "").strip()

    # normalize
    if priority in ("medium", "mid"):
        priority = "med"
    if priority not in ("low", "med", "high"):
        priority = "med"

    return priority, explanation
