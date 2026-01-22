from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from django.contrib.auth.models import User
from django.db.models import Q
from django.utils import timezone

from .models import (
    Task,
    AIActionRequest,
    AuditLog,
    Profile,
    Specialite,
)

# =========================================================
# ✅ Specialite
# =========================================================
@admin.register(Specialite)
class SpecialiteAdmin(admin.ModelAdmin):
    list_display = ("id", "name")
    search_fields = ("name",)


# =========================================================
# ✅ Profile
# =========================================================
@admin.register(Profile)
class ProfileAdmin(admin.ModelAdmin):
    list_display = ("id", "user", "specialite")
    search_fields = ("user__username", "user__email", "specialite__name")
    list_filter = ("specialite",)


# =========================================================
# ✅ User + Profile inline
# =========================================================
class ProfileInline(admin.StackedInline):
    model = Profile
    can_delete = False
    extra = 0
    max_num = 1
    fk_name = "user"


class CustomUserAdmin(UserAdmin):
    inlines = (ProfileInline,)
    list_display = (*UserAdmin.list_display, "get_specialite")

    fieldsets = (
        (None, {"fields": ("username",)}),
        ("Personal info", {"fields": ("first_name", "last_name", "email")}),
        ("Permissions", {
            "fields": (
                "is_active",
                "is_staff",
                "is_superuser",
                "groups",
                "user_permissions",
            )
        }),
        ("Important dates", {"fields": ("last_login", "date_joined")}),
    )

    def get_specialite(self, obj):
        profile = getattr(obj, "profile", None)
        return getattr(profile, "specialite", None) or "-"
    get_specialite.short_description = "Spécialité"


admin.site.unregister(User)
admin.site.register(User, CustomUserAdmin)


# =========================================================
# ✅ Task admin
# =========================================================
@admin.register(Task)
class TaskAdmin(admin.ModelAdmin):
    exclude = ("created_by",)
    list_display = (
        "id",
        "title",
        "status",
        "priority",
        "is_overridden",
        "overridden_by",
        "overridden_at",
        "created_by",
        "created_at",
        "date_debut",
        "date_fin",
        "remaining_hours",
    )

    list_filter = ("status", "priority", "is_overridden")
    search_fields = ("title", "description")
    filter_horizontal = ("shared_with",)

    actions = (
        "override_priority_high",
        "override_priority_medium",
        "override_priority_low",
        "reset_override_selected",
    )

    # 🔒 User visibility
    def get_queryset(self, request):
        qs = super().get_queryset(request)
        if request.user.is_superuser:
            return qs
        return qs.filter(
            Q(created_by=request.user) | Q(shared_with=request.user)
        ).distinct()

    # ✍️ Auto set created_by
    def save_model(self, request, obj, form, change):
        if not change or not obj.created_by_id:
            obj.created_by = request.user
        super().save_model(request, obj, form, change)

    # ⏳ Remaining hours column
    def remaining_hours(self, obj):
        if not obj.date_fin:
            return "-"

        now = timezone.now()
        if obj.date_fin <= now:
            return "0 h"

        delta = obj.date_fin - now
        hours = round(delta.total_seconds() / 3600, 1)
        return f"{hours} h"

    remaining_hours.short_description = "Remaining (hours)"

    # ==========================
    # 🔥 Override actions
    # ==========================
    def _override_priority(self, request, queryset, priority_value: str):
        task_ids = list(queryset.values_list("id", flat=True))

        updated = Task.objects.filter(id__in=task_ids).update(
            priority=priority_value,
            is_overridden=True,
            overridden_by=request.user,
            overridden_at=timezone.now(),
        )

        AuditLog.objects.bulk_create([
            AuditLog(
                actor=request.user.username,
                object_type="Task",
                object_id=tid,
                action=f"override_priority:{priority_value}",
                details={"source": "admin_action"},
            )
            for tid in task_ids
        ])

        self.message_user(
            request,
            f"{updated} task(s) overridden → {priority_value}"
        )

    def override_priority_high(self, request, queryset):
        self._override_priority(request, queryset, "high")
    override_priority_high.short_description = "Override priority → High"

    def override_priority_medium(self, request, queryset):
        self._override_priority(request, queryset, "med")
    override_priority_medium.short_description = "Override priority → Medium"

    def override_priority_low(self, request, queryset):
        self._override_priority(request, queryset, "low")
    override_priority_low.short_description = "Override priority → Low"

    def reset_override_selected(self, request, queryset):
        task_ids = list(queryset.values_list("id", flat=True))

        updated = Task.objects.filter(id__in=task_ids).update(
            is_overridden=False,
            override_reason=None,
            overridden_by=None,
            overridden_at=None,
        )

        AuditLog.objects.bulk_create([
            AuditLog(
                actor=request.user.username,
                object_type="Task",
                object_id=tid,
                action="override_reset",
                details={"source": "admin_action"},
            )
            for tid in task_ids
        ])

        self.message_user(request, f"{updated} task(s) override reset")

    reset_override_selected.short_description = "Reset override (AI can run again)"


# =========================================================
# ✅ AIActionRequest admin
# =========================================================
@admin.register(AIActionRequest)
class AIActionRequestAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "action_type",
        "object_type",
        "object_id",
        "status",
        "created_at",
    )
    list_filter = ("status", "action_type", "object_type")
    readonly_fields = ("created_at", "decided_at", "executed_at")

    actions = ("approve_selected", "reject_selected")

    def approve_selected(self, request, queryset):
        if not request.user.is_superuser:
            self.message_user(request, "Admin only.")
            return
        updated = queryset.filter(status="pending").update(
            status="approved",
            decided_at=timezone.now(),
        )
        self.message_user(request, f"Approved: {updated}")

    approve_selected.short_description = "Approve selected (pending only)"

    def reject_selected(self, request, queryset):
        if not request.user.is_superuser:
            self.message_user(request, "Admin only.")
            return
        updated = queryset.filter(status="pending").update(
            status="rejected",
            decided_at=timezone.now(),
        )
        self.message_user(request, f"Rejected: {updated}")

    reject_selected.short_description = "Reject selected (pending only)"


# =========================================================
# ✅ AuditLog admin
# =========================================================
@admin.register(AuditLog)
class AuditLogAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "actor",
        "object_type",
        "object_id",
        "action",
        "created_at",
    )
    list_filter = ("actor", "object_type", "action")
    readonly_fields = ("created_at",)
