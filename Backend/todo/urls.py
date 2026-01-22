from django.urls import path
from . import views

urlpatterns = [
    # ---------- AUTH ----------
    path("auth/register/", views.RegisterView.as_view(), name="register"),
    path("auth/login/", views.LoginView.as_view(), name="login"),
    path("auth/logout/", views.LogoutView.as_view(), name="logout"),

    # ---------- TASKS ----------
    path("tasks/", views.TaskListCreateView.as_view(), name="tasks"),
    path("tasks/<int:pk>/", views.TaskDetailView.as_view(), name="task-detail"),

    # ---------- WEBHOOK ----------
    path("webhooks/task-event/", views.WebhookTaskEventView.as_view(), name="webhook-task-event"),

    # ---------- AI ACTIONS ----------
    path("ai-actions/", views.AIActionRequestListView.as_view(), name="ai-actions-list"),

    # approve
    path("ai-actions/<int:pk>/approve/", views.AIActionApproveView.as_view(), name="ai-action-approve"),
    path("ai-actions/<int:pk>/approve",  views.AIActionApproveView.as_view()),

    # reject
    path("ai-actions/<int:pk>/reject/", views.AIActionRejectView.as_view(), name="ai-action-reject"),
    path("ai-actions/<int:pk>/reject",  views.AIActionRejectView.as_view()),

    # execute
    path("ai-actions/<int:pk>/execute/", views.AIActionExecuteView.as_view(), name="ai-action-execute"),
    path("ai-actions/<int:pk>/execute",  views.AIActionExecuteView.as_view()),

    # rollback
    path("ai-actions/<int:pk>/rollback/", views.AIActionRollbackView.as_view(), name="ai-action-rollback"),
    path("ai-actions/<int:pk>/rollback",  views.AIActionRollbackView.as_view()),
    
]
