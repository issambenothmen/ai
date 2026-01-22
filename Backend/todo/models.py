from django.conf import settings
from django.db import models
from django.core.exceptions import ValidationError
from django.contrib.auth import get_user_model
from django.utils import timezone

User = get_user_model()


class Specialite(models.Model):
    """
    Table of allowed specialities (so you can add them from Admin as a menu item).
    """
    name = models.CharField(max_length=100, unique=True)

    class Meta:
        verbose_name = "Spécialité"
        verbose_name_plural = "Spécialités"
        ordering = ("name",)

    def __str__(self):
        return self.name


class Profile(models.Model):
    """
    Profile مربوط بالـ User باش نزيدو معلومات زايدة كيف 'specialite'
    """
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="profile"
    )

    # ✅ dropdown from Specialite
    specialite = models.ForeignKey(
        Specialite,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="profiles"
    )

    def __str__(self):
        return f"{self.user} - {self.specialite or ''}"


class Task(models.Model):
    STATUS = [
        ("todo", "Todo"),
        ("doing", "Doing"),
        ("done", "Done"),
    ]

    PRIORITY = [
        ("low", "Low"),
        ("medium", "Medium"),
        ("high", "High"),
    ]

    title = models.CharField(max_length=100)
    description = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS, default="todo")
    priority = models.CharField(max_length=10, choices=PRIORITY, default="medium")

    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="tasks"
    )

    specialite = models.ForeignKey(
        Specialite,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="tasks"
    )

    # ✅ Dates (datetime)
    date_debut = models.DateTimeField(null=True, blank=True)
    date_fin = models.DateTimeField(null=True, blank=True)

    # ✅ وقت التكميل الحقيقي (يتسجّل كي تولّي done)
    done_at = models.DateTimeField(null=True, blank=True)

    shared_with = models.ManyToManyField(
        settings.AUTH_USER_MODEL,
        blank=True,
        related_name="shared_tasks"
    )

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    is_overridden = models.BooleanField(default=False)
    override_reason = models.TextField(blank=True, null=True)
    overridden_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="overridden_tasks"
    )
    overridden_at = models.DateTimeField(null=True, blank=True)

    def clean(self):
        if self.date_debut and self.date_fin and self.date_fin < self.date_debut:
            raise ValidationError({"date_fin": "date_fin must be after date_debut."})

    def save(self, *args, **kwargs):
        """
        ✅ Auto manage done_at + overridden_at safely

        - status=done  => done_at يتعمر مرة أولى
        - status!=done => done_at يتنحّى

        - is_overridden=True  => overridden_at يتعمر مرة أولى
        - is_overridden=False => ما نمسّوش overridden_by/reason/at هنا
          (الـ serializer هو اللي يعمل clear override وقت تبعث is_overridden:false)
        """

        # ===== DONE LOGIC =====
        if self.status == "done":
            if self.done_at is None:
                self.done_at = timezone.now()
        else:
            self.done_at = None

        # ===== OVERRIDE LOGIC (only set overridden_at, do not wipe other fields) =====
        if self.is_overridden and self.overridden_at is None:
            self.overridden_at = timezone.now()

        super().save(*args, **kwargs)

    def __str__(self):
        return self.title


class AIActionRequest(models.Model):
    STATUS = [
        ("pending", "Pending"),
        ("approved", "Approved"),
        ("rejected", "Rejected"),
        ("executed", "Executed"),
        ("rolled_back", "Rolled Back"),
    ]

    TARGET_OBJECTS = [
        ("task", "Task"),
    ]

    action_type = models.CharField(max_length=50)
    object_type = models.CharField(max_length=30, choices=TARGET_OBJECTS, default="task")
    object_id = models.IntegerField(null=True, blank=True)

    payload = models.JSONField(default=dict, blank=True)
    before_state = models.JSONField(null=True, blank=True)
    after_state = models.JSONField(null=True, blank=True)

    explanation = models.TextField(blank=True)

    status = models.CharField(max_length=20, choices=STATUS, default="pending")

    requested_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="ai_action_requests"
    )

    created_at = models.DateTimeField(auto_now_add=True)
    decided_at = models.DateTimeField(null=True, blank=True)
    executed_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f"{self.action_type} ({self.status})"


class AuditLog(models.Model):
    actor = models.CharField(max_length=50)
    object_type = models.CharField(max_length=30)
    object_id = models.IntegerField()
    action = models.CharField(max_length=50)
    details = models.JSONField(default=dict, blank=True)

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ("-created_at",)

    def __str__(self):
        return f"{self.actor}:{self.action} {self.object_type}#{self.object_id}"
