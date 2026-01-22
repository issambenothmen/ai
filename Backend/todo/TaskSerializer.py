from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework import serializers
from .models import Task, Specialite

User = get_user_model()


class TaskSerializer(serializers.ModelSerializer):
    created_by = serializers.ReadOnlyField(source="created_by.username")

    shared_with = serializers.PrimaryKeyRelatedField(
        many=True,
        queryset=User.objects.all(),
        required=False
    )

    shared_with_usernames = serializers.SerializerMethodField(read_only=True)
    overridden_by_username = serializers.SerializerMethodField(read_only=True)

    specialite = serializers.PrimaryKeyRelatedField(
        queryset=Specialite.objects.all(),
        required=False,
        allow_null=True,
    )

    class Meta:
        model = Task
        fields = [
            "id",
            "title",
            "description",
            "status",
            "priority",

            "specialite",
            "date_debut",
            "date_fin",
            "created_at",
            "updated_at",

            "created_by",
            "shared_with",
            "shared_with_usernames",

            "is_overridden",
            "override_reason",
            "overridden_by",
            "overridden_by_username",
            "overridden_at",
        ]
        read_only_fields = [
            "created_at",
            "updated_at",
            "created_by",
            "overridden_by",
            "overridden_at",
        ]

    def get_shared_with_usernames(self, obj):
        return [u.username for u in obj.shared_with.all()]

    def get_overridden_by_username(self, obj):
        return obj.overridden_by.username if obj.overridden_by else None

    def create(self, validated_data):
        request = self.context.get("request")
        user = getattr(request, "user", None)

        shared_with = validated_data.pop("shared_with", [])
        specialite = validated_data.get("specialite", None)

        if user and user.is_authenticated:
            validated_data["created_by"] = user

            if specialite is None:
                prof = getattr(user, "profile", None)
                if prof and getattr(prof, "specialite_id", None):
                    validated_data["specialite"] = prof.specialite

        task = Task.objects.create(**validated_data)
        if shared_with:
            task.shared_with.set(shared_with)
        return task

    def update(self, instance, validated_data):
        request = self.context.get("request")
        user = getattr(request, "user", None)

        validated_data.pop("created_by", None)
        shared_with = validated_data.pop("shared_with", None)

        # ✅ OVERRIDE: server sets overridden_by + overridden_at
        if validated_data.get("is_overridden") is True:
            if user and user.is_authenticated:
                instance.overridden_by = user
            if instance.overridden_at is None:
                instance.overridden_at = timezone.now()

        elif validated_data.get("is_overridden") is False:
            instance.overridden_by = None
            instance.overridden_at = None
            instance.override_reason = None

        for attr, value in validated_data.items():
            setattr(instance, attr, value)

        instance.save()

        if shared_with is not None:
            instance.shared_with.set(shared_with)

        return instance
