from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework import serializers
from rest_framework.authtoken.models import Token

from .models import Task, AIActionRequest, Specialite

User = get_user_model()


class TaskSerializer(serializers.ModelSerializer):
    # ✅ output فقط: username
    created_by = serializers.ReadOnlyField(source="created_by.username")

    # ✅ input/output: ids
    shared_with = serializers.PrimaryKeyRelatedField(
        many=True,
        queryset=User.objects.all(),
        required=False
    )

    # ✅ output helper fields
    shared_with_usernames = serializers.SerializerMethodField(read_only=True)
    overridden_by_username = serializers.SerializerMethodField(read_only=True)

    # ✅ specialite FK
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

            # override fields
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

            # ✅ هاذم يتحددو من السيرفر موش من client
            "overridden_by",
            "overridden_at",
        ]

    def get_shared_with_usernames(self, obj):
        return [u.username for u in obj.shared_with.all()]

    def get_overridden_by_username(self, obj):
        return obj.overridden_by.username if obj.overridden_by else None

    def create(self, validated_data):
        """
        ✅ created_by يتحدد تلقائيا من request.user
        ✅ specialite تتحدد تلقائيا من profile إذا client ما بعثهاش
        """
        request = self.context.get("request")
        user = getattr(request, "user", None)

        shared_with = validated_data.pop("shared_with", [])
        specialite = validated_data.get("specialite", None)

        if user and user.is_authenticated:
            validated_data["created_by"] = user

            # default specialite من profile
            if specialite is None:
                prof = getattr(user, "profile", None)
                if prof and getattr(prof, "specialite_id", None):
                    validated_data["specialite"] = prof.specialite

        task = Task.objects.create(**validated_data)
        if shared_with:
            task.shared_with.set(shared_with)
        return task

    def update(self, instance, validated_data):
        """
        ✅ override logic:
        - client ينجم يبعث is_overridden + override_reason
        - السيرفر يحدد overridden_by + overridden_at
        """
        request = self.context.get("request")
        user = getattr(request, "user", None)

        # ✅ ما نخليوش client يبدّل created_by
        validated_data.pop("created_by", None)

        shared_with = validated_data.pop("shared_with", None)

        # ===== OVERRIDE HANDLING =====
        # إذا client بعث is_overridden
        if "is_overridden" in validated_data:
            new_is_overridden = validated_data.get("is_overridden")

            if new_is_overridden is True:
                # سجل من عمل override
                if user and user.is_authenticated:
                    instance.overridden_by = user

                # سجل وقت override (مرة أولى)
                if instance.overridden_at is None:
                    instance.overridden_at = timezone.now()

            elif new_is_overridden is False:
                # (اختياري) reset كي ترجع override off
                instance.overridden_by = None
                instance.overridden_at = None
                instance.override_reason = None

        # ===== NORMAL UPDATE =====
        for attr, value in validated_data.items():
            setattr(instance, attr, value)

        instance.save()

        if shared_with is not None:
            instance.shared_with.set(shared_with)

        return instance


class AIActionRequestSerializer(serializers.ModelSerializer):
    requested_by = serializers.ReadOnlyField(source="requested_by.username")

    class Meta:
        model = AIActionRequest
        fields = [
            "id",
            "action_type",
            "object_type",
            "object_id",
            "payload",
            "before_state",
            "after_state",
            "explanation",
            "status",
            "requested_by",
            "created_at",
            "decided_at",
            "executed_at",
        ]
        read_only_fields = [
            "before_state",
            "after_state",
            "status",
            "requested_by",
            "created_at",
            "decided_at",
            "executed_at",
        ]


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=4)

    class Meta:
        model = User
        fields = ["username", "password"]

    def create(self, validated_data):
        user = User.objects.create_user(
            username=validated_data["username"],
            password=validated_data["password"],
        )
        Token.objects.get_or_create(user=user)
        return user


class LoginSerializer(serializers.Serializer):
    username = serializers.CharField()
    password = serializers.CharField(write_only=True)
