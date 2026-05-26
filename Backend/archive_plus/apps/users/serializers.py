from rest_framework import serializers
from rest_framework_simplejwt.tokens import RefreshToken
from .models import User

class UserProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model  = User
        fields = ["id", "email", "full_name", "iin", "phone", "organization", "role"]
        read_only_fields = ["id", "role"]

class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)
    class Meta:
        model  = User
        fields = ["email", "password", "full_name", "iin", "phone", "organization"]
    def validate_email(self, value):
        if User.objects.filter(email=value).exists():
            raise serializers.ValidationError("Этот email уже зарегистрирован")
        return value
    def create(self, validated_data):
        password = validated_data.pop("password")
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user

class LoginSerializer(serializers.Serializer):
    email    = serializers.EmailField()
    password = serializers.CharField(write_only=True)
    def validate(self, data):
        from django.contrib.auth import authenticate
        user = authenticate(email=data["email"], password=data["password"])
        if not user:
            raise serializers.ValidationError("Неверный email или пароль")
        if not user.is_active:
            raise serializers.ValidationError("Аккаунт заблокирован")
        data["user"] = user
        return data

class AuthResponseSerializer(serializers.Serializer):
    access_token  = serializers.CharField()
    refresh_token = serializers.CharField()
    user          = UserProfileSerializer()
    @staticmethod
    def for_user(user):
        refresh = RefreshToken.for_user(user)
        return {
            "access_token":  str(refresh.access_token),
            "refresh_token": str(refresh),
            "user":          UserProfileSerializer(user).data,
        }
