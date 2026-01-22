from django.contrib.auth import authenticate
from django.db.models import Q
from django.utils import timezone

from rest_framework import generics, permissions, status
from rest_framework.authtoken.models import Token
from rest_framework.response import Response
from rest_framework.views import APIView


from .models import Task
from .serializers import TaskSerializer
from .permissions import IsOwnerOrReadOnlyIfShared

from .models import Task, AIActionRequest, AuditLog
from .serializers import (
    TaskSerializer,
    RegisterSerializer,
    LoginSerializer,
    AIActionRequestSerializer,
)


# ---------- Helpers ----------
def _task_to_state(task: Task) -> dict:
    return {
        "id": task.id,
        "title": task.title,
        "description": task.description,
        "priority": task.priority,
        "status": task.status,
        "ai_override": bool(getattr(task, "ai_override", False)),
    }


def _log(actor: str, object_type: str, object_id: int, action: str, details: dict | None = None):
    AuditLog.objects.create(
        actor=actor,
        object_type=object_type,
        object_id=object_id,
        action=action,
        details=details or {},
    )


# ===================== AUTH =====================
class RegisterView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        token, _ = Token.objects.get_or_create(user=user)
        _log(actor=user.username, object_type="User", object_id=user.id, action="register", details={})

        return Response({"token": token.key, "username": user.username}, status=status.HTTP_201_CREATED)


class LoginView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        username = serializer.validated_data["username"]
        password = serializer.validated_data["password"]

        user = authenticate(username=username, password=password)
        if not user:
            return Response({"detail": "Invalid credentials"}, status=status.HTTP_400_BAD_REQUEST)

        token, _ = Token.objects.get_or_create(user=user)
        _log(actor=user.username, object_type="User", object_id=user.id, action="login", details={})

        return Response({"token": token.key, "username": user.username}, status=status.HTTP_200_OK)


class LogoutView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        Token.objects.filter(user=request.user).delete()
        _log(actor=request.user.username, object_type="User", object_id=request.user.id, action="logout", details={})
        return Response({"detail": "Logged out"}, status=status.HTTP_200_OK)


# ===================== TASKS =====================
class TaskListCreateView(generics.ListCreateAPIView):
    serializer_class = TaskSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user

        if user.is_superuser:
            return Task.objects.all().order_by("-created_at")

        return (
            Task.objects.filter(Q(created_by=user) | Q(shared_with=user))
            .distinct()
            .order_by("-created_at")
        )

    def perform_create(self, serializer):
        task = serializer.save(created_by=self.request.user)
        # _log(...)  (خليه كيف ما تحب)


class TaskDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = TaskSerializer
    permission_classes = [permissions.IsAuthenticated, IsOwnerOrReadOnlyIfShared]

    def get_queryset(self):
        user = self.request.user

        if user.is_superuser:
            return Task.objects.all()

        # مهمّة: باش user ما ينجمش حتى يلقى task مش متاعو
        return Task.objects.filter(Q(created_by=user) | Q(shared_with=user)).distinct()

    def perform_update(self, serializer):
        before = _task_to_state(self.get_object())
        task = serializer.save()
        after = _task_to_state(task)

        _log(
            actor=self.request.user.username,
            object_type="Task",
            object_id=task.id,
            action="updated",
            details={"before": before, "after": after},
        )

    def perform_destroy(self, instance):
        _log(
            actor=self.request.user.username,
            object_type="Task",
            object_id=instance.id,
            action="deleted",
            details={"snapshot": _task_to_state(instance)},
        )
        instance.delete()
# ===================== AI ACTION REQUESTS =====================
class AIActionRequestListView(generics.ListAPIView):
    serializer_class = AIActionRequestSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.is_superuser:
            return AIActionRequest.objects.all().order_by("-created_at")
        return AIActionRequest.objects.filter(requested_by=user).order_by("-created_at")


class WebhookTaskEventView(APIView):
    """
    Endpoint باش n8n (ولا أي خدمة) تبعث اقتراح AI.
    مثال body:
    {
      "event": "task.created",
      "task_id": 12,
      "suggested": {"priority": "high", "explanation": "..." }
    }
    """
    permission_classes = [permissions.IsAuthenticated]  # تنجم تبدلها لاحقاً لsecret header

    def post(self, request):
        data = request.data or {}
        task_id = data.get("task_id")
        suggested = data.get("suggested") or {}
        event = data.get("event") or "task.event"

        if not task_id:
            return Response({"detail": "task_id is required"}, status=400)

        try:
            task = Task.objects.get(id=task_id)
        except Task.DoesNotExist:
            return Response({"detail": "Task not found"}, status=404)

        new_priority = suggested.get("priority")
        explanation = suggested.get("explanation", "")

        if new_priority not in dict(Task.PRIORITY).keys():
            return Response({"detail": "Invalid suggested priority"}, status=400)

        # إذا الإنسان عمل override، نرفض إنشاء طلب AI جديد (باش ما يغلبوش)
        if getattr(task, "ai_override", False):
            _log(actor=request.user.username, object_type="Task", object_id=task.id, action="ai_ignored_due_to_override",
                 details={"event": event, "suggested": suggested})
            return Response({"detail": "AI override enabled, suggestion ignored"}, status=200)

        before = _task_to_state(task)
        after = dict(before)
        after["priority"] = new_priority

        req_obj = AIActionRequest.objects.create(
            object_type="task",
            object_id=task.id,
            action_type="update_task_priority",
            status="pending",
            requested_by=request.user,
            reason=explanation,
            before_state=before,
            after_state=after,
        )

        _log(actor=request.user.username, object_type="AIActionRequest", object_id=req_obj.id, action="created",
             details={"event": event, "task_id": task.id, "suggested_priority": new_priority})

        return Response(AIActionRequestSerializer(req_obj).data, status=201)


class AIActionApproveView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk: int):
        if not request.user.is_superuser:
            return Response({"detail": "Admin only"}, status=403)

        try:
            req_obj = AIActionRequest.objects.get(id=pk)
        except AIActionRequest.DoesNotExist:
            return Response({"detail": "Not found"}, status=404)

        if req_obj.status != "pending":
            return Response({"detail": "Only pending can be approved"}, status=400)

        req_obj.status = "approved"
        req_obj.decided_at = timezone.now()
        req_obj.decided_by = request.user
        req_obj.save()

        _log(actor=request.user.username, object_type="AIActionRequest", object_id=req_obj.id, action="approved", details={})
        return Response(AIActionRequestSerializer(req_obj).data, status=200)


class AIActionRejectView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk: int):
        if not request.user.is_superuser:
            return Response({"detail": "Admin only"}, status=403)

        try:
            req_obj = AIActionRequest.objects.get(id=pk)
        except AIActionRequest.DoesNotExist:
            return Response({"detail": "Not found"}, status=404)

        if req_obj.status != "pending":
            return Response({"detail": "Only pending can be rejected"}, status=400)

        req_obj.status = "rejected"
        req_obj.decided_at = timezone.now()
        req_obj.decided_by = request.user
        req_obj.save()

        _log(actor=request.user.username, object_type="AIActionRequest", object_id=req_obj.id, action="rejected", details={})
        return Response(AIActionRequestSerializer(req_obj).data, status=200)


class AIActionExecuteView(APIView):
    """
    Executes an approved action.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk: int):
        if not request.user.is_superuser:
            return Response({"detail": "Admin only"}, status=403)

        try:
            req_obj = AIActionRequest.objects.get(id=pk)
        except AIActionRequest.DoesNotExist:
            return Response({"detail": "Not found"}, status=404)

        if req_obj.status != "approved":
            return Response({"detail": "Only approved can be executed"}, status=400)

        if req_obj.action_type == "update_task_priority" and req_obj.object_type == "task":
            try:
                task = Task.objects.get(id=req_obj.object_id)
            except Task.DoesNotExist:
                return Response({"detail": "Target Task not found"}, status=404)

            # إذا ثمّة override، ما ننفّذوش
            if getattr(task, "ai_override", False):
                return Response({"detail": "AI override enabled, cannot execute"}, status=400)

            new_priority = (req_obj.after_state or {}).get("priority")
            if new_priority not in dict(Task.PRIORITY).keys():
                return Response({"detail": "Invalid after_state priority"}, status=400)

            before = _task_to_state(task)
            task.priority = new_priority
            task.save()
            after = _task_to_state(task)

            req_obj.status = "executed"
            req_obj.executed_at = timezone.now()
            req_obj.executed_by = request.user
            req_obj.save()

            _log(actor=request.user.username, object_type="AIActionRequest", object_id=req_obj.id, action="executed", details={})
            _log(actor=request.user.username, object_type="Task", object_id=task.id, action="ai_update_priority",
                 details={"ai_action_request_id": req_obj.id, "before": before, "after": after})

            return Response(
                {"detail": "Executed", "task": TaskSerializer(task).data, "ai_action": AIActionRequestSerializer(req_obj).data},
                status=200
            )

        return Response({"detail": "Unknown action_type"}, status=400)


class AIActionRollbackView(APIView):
    """
    Rollback only if executed.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk: int):
        if not request.user.is_superuser:
            return Response({"detail": "Admin only"}, status=403)

        try:
            req_obj = AIActionRequest.objects.get(id=pk)
        except AIActionRequest.DoesNotExist:
            return Response({"detail": "Not found"}, status=404)

        if req_obj.status != "executed":
            return Response({"detail": "Only executed can be rolled back"}, status=400)

        if req_obj.action_type == "update_task_priority" and req_obj.object_type == "task":
            try:
                task = Task.objects.get(id=req_obj.object_id)
            except Task.DoesNotExist:
                return Response({"detail": "Target Task not found"}, status=404)

            old_priority = (req_obj.before_state or {}).get("priority")
            if old_priority not in dict(Task.PRIORITY).keys():
                return Response({"detail": "Invalid before_state priority"}, status=400)

            before = _task_to_state(task)
            task.priority = old_priority
            task.save()
            after = _task_to_state(task)

            req_obj.status = "rolled_back"
            req_obj.rolled_back_at = timezone.now()
            req_obj.rolled_back_by = request.user
            req_obj.save()

            _log(actor=request.user.username, object_type="AIActionRequest", object_id=req_obj.id, action="rolled_back", details={})
            _log(actor=request.user.username, object_type="Task", object_id=task.id, action="ai_rollback_priority",
                 details={"ai_action_request_id": req_obj.id, "before": before, "after": after})

            return Response(
                {"detail": "Rolled back", "task": TaskSerializer(task).data, "ai_action": AIActionRequestSerializer(req_obj).data},
                status=200
            )

        return Response({"detail": "Unknown action_type"}, status=400)
