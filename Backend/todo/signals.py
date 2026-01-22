# todo/signals.py
import requests

from django.conf import settings
from django.contrib.auth import get_user_model
from django.db.models.signals import post_save
from django.dispatch import receiver

from .models import Task, AIActionRequest, AuditLog, Profile

User = get_user_model()


def _task_to_state(task: Task) -> dict:
    return {
        "id": task.id,
        "title": task.title,
        "description": task.description,
        "status": task.status,
        "priority": task.priority,
        "created_by_id": task.created_by_id,
        "created_at": task.created_at.isoformat() if task.created_at else None,
    }


# ✅ 1) Create/Update Profile automatically for each User
@receiver(post_save, sender=User)
def create_or_update_profile(sender, instance, created, **kwargs):
    """
    Ensures each user has a Profile row (with specialite field).
    """
    if created:
        Profile.objects.create(user=instance)
    else:
        Profile.objects.get_or_create(user=instance)


# ✅ 2) When a Task is created, suggest priority (n8n if available, otherwise local heuristic)
@receiver(post_save, sender=Task)
def handle_task_created(sender, instance: Task, created: bool, **kwargs):
    if not created:
        return

    webhook_url = getattr(settings, "N8N_WEBHOOK_URL", None)

    # --------- Fallback: no n8n configured ----------
    if not webhook_url:
        before = _task_to_state(instance)
        after = dict(before)

        text = f"{instance.title or ''} {instance.description or ''}".lower()

        # heuristic (tune as you like)
        urgent_keywords = ["urgent", "production", "down", "sos", "p0", "incident", "outage"]
        if any(k in text for k in urgent_keywords):
            suggested = "high"
            explanation = "Keywords indicate urgent/production impact → high priority."
        else:
            suggested = instance.priority  # keep user's chosen priority
            explanation = "No strong urgency signals found → keep current priority."

        after["priority"] = suggested

        req_obj = AIActionRequest.objects.create(
            action_type="update_task_priority",
            object_type="task",
            object_id=instance.id,
            payload={"source": "local_heuristic"},
            before_state=before,
            after_state=after,
            explanation=explanation,
            requested_by=instance.created_by,
            status="pending",
        )

        AuditLog.objects.create(
            actor="ai",
            object_type="Task",
            object_id=instance.id,
            action="priority_suggested_pending",
            details={
                "ai_action_request_id": req_obj.id,
                "suggested_priority": suggested,
                "source": "local_heuristic",
            },
        )
        return

    # --------- n8n path ----------
    try:
        res = requests.post(
            webhook_url,
            json={
                "event": "task.created",
                "task": {
                    "id": instance.id,
                    "title": instance.title,
                    "description": instance.description,
                    "status": instance.status,
                    "priority": instance.priority,
                    "created_by_id": instance.created_by_id,
                },
            },
            timeout=10,
        )
        res.raise_for_status()

        data = res.json() if res.content else {}
        suggested = data.get("suggested") or {}
        priority = suggested.get("priority")
        explanation = (suggested.get("explanation") or "").strip()

        if priority not in ["low", "med", "high"]:
            priority = "low"
            if not explanation:
                explanation = "AI returned invalid priority → fallback to low."

        before = _task_to_state(instance)
        after = dict(before)
        after["priority"] = priority

        req_obj = AIActionRequest.objects.create(
            action_type="update_task_priority",
            object_type="task",
            object_id=instance.id,
            payload=data,
            before_state=before,
            after_state=after,
            explanation=explanation,
            requested_by=instance.created_by,
            status="pending",
        )

        AuditLog.objects.create(
            actor="ai",
            object_type="Task",
            object_id=instance.id,
            action="priority_suggested_pending",
            details={
                "ai_action_request_id": req_obj.id,
                "suggested_priority": priority,
                "source": "n8n",
            },
        )

    except Exception as e:
        AuditLog.objects.create(
            actor="ai",
            object_type="Task",
            object_id=instance.id,
            action="priority_suggest_failed",
            details={"error": str(e), "source": "n8n"},
        )
