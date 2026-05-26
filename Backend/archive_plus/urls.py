from django.contrib import admin
from django.urls import path, include
from rest_framework_simplejwt.views import TokenRefreshView

urlpatterns = [
    path("admin/",               admin.site.urls),
    path("api/v1/auth/",         include("archive_plus.apps.users.urls")),
    path("api/v1/bookings/",     include("archive_plus.apps.bookings.urls")),
    path("api/v1/auth/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
]
