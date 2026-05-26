from django.contrib import admin
from django.contrib.auth.admin import UserAdmin as Base
from .models import User
@admin.register(User)
class UserAdmin(Base):
    list_display  = ["email", "full_name", "role", "is_active", "created_at"]
    list_filter   = ["role", "is_active"]
    search_fields = ["email", "full_name", "iin"]
    ordering      = ["-created_at"]
    fieldsets = (
        (None, {"fields": ("email", "password")}),
        ("Данные", {"fields": ("full_name", "iin", "phone", "organization")}),
        ("Права",  {"fields": ("role", "is_active", "is_staff", "is_superuser")}),
    )
    add_fieldsets = ((None, {"classes": ("wide",),
        "fields": ("email", "full_name", "password1", "password2", "role")}),)
