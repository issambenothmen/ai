from django.contrib import admin
from django.urls import path, include

urlpatterns = [
    path('admin/', admin.site.urls),

    # ✅ API كلّها تحت /api
    path('api/', include('todo.urls')),
]
