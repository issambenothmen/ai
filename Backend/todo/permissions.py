from rest_framework.permissions import BasePermission
from rest_framework.permissions import BasePermission, SAFE_METHODS


class IsOwnerOrReadOnlyIfShared(BasePermission):
    """
    - GET/HEAD/OPTIONS: مسموح للـ owner أو لأي user موجود في shared_with
    - PATCH/PUT/DELETE: مسموح للـ owner فقط
    - superuser: مسموح الكل
    """

    def has_object_permission(self, request, view, obj):
        user = request.user

        if not user or not user.is_authenticated:
            return False

        if user.is_superuser:
            return True

        # read allowed for owner or shared
        if request.method in SAFE_METHODS:
            return (obj.created_by_id == user.id) or obj.shared_with.filter(id=user.id).exists()

        # write only for owner
        return obj.created_by_id == user.id
