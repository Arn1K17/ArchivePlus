from django.contrib.auth.models import AbstractBaseUser, BaseUserManager, PermissionsMixin
from django.db import models

class UserManager(BaseUserManager):
    def create_user(self, email, password=None, **extra):
        email = self.normalize_email(email)
        user  = self.model(email=email, **extra)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_superuser(self, email, password=None, **extra):
        extra.setdefault("is_staff", True)
        extra.setdefault("is_superuser", True)
        extra.setdefault("role", "ADMIN")
        return self.create_user(email, password, **extra)

class User(AbstractBaseUser, PermissionsMixin):
    USER  = "USER"
    ADMIN = "ADMIN"
    ROLE_CHOICES = [(USER, "Пользователь"), (ADMIN, "Архивист")]
    email        = models.EmailField(unique=True)
    full_name    = models.CharField(max_length=255)
    iin          = models.CharField(max_length=12, blank=True, null=True)
    phone        = models.CharField(max_length=20,  blank=True, null=True)
    organization = models.CharField(max_length=255, blank=True, null=True)
    role         = models.CharField(max_length=10, choices=ROLE_CHOICES, default=USER)
    is_active    = models.BooleanField(default=True)
    is_staff     = models.BooleanField(default=False)
    created_at   = models.DateTimeField(auto_now_add=True)
    USERNAME_FIELD  = "email"
    REQUIRED_FIELDS = ["full_name"]
    objects = UserManager()
    class Meta:
        verbose_name = "Пользователь"
        verbose_name_plural = "Пользователи"
    def __str__(self):
        return f"{self.full_name} ({self.email})"
