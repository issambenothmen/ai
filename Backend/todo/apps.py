# todo/apps.py
from django.apps import AppConfig


class TodoConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "todo"

    def ready(self):
        # Register signal handlers
        # Keep import inside ready() to avoid side effects at import time
        try:
            from . import signals  # noqa: F401
        except Exception:
            # In rare cases (startup / autoreload), signals import can fail.
            # You can remove this try/except if you prefer to see the error immediately.
            pass
