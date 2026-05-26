from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from .serializers import RegisterSerializer, LoginSerializer, AuthResponseSerializer, UserProfileSerializer

@api_view(["POST"])
@permission_classes([AllowAny])
def register(request):
    s = RegisterSerializer(data=request.data)
    if s.is_valid():
        return Response(AuthResponseSerializer.for_user(s.save()), status=201)
    return Response({"message": list(s.errors.values())[0][0]}, status=400)

@api_view(["POST"])
@permission_classes([AllowAny])
def login(request):
    s = LoginSerializer(data=request.data)
    if s.is_valid():
        return Response(AuthResponseSerializer.for_user(s.validated_data["user"]))
    return Response({"message": list(s.errors.values())[0][0]}, status=401)

@api_view(["GET", "PATCH"])
@permission_classes([IsAuthenticated])
def profile(request):
    if request.method == "GET":
        return Response(UserProfileSerializer(request.user).data)
    s = UserProfileSerializer(request.user, data=request.data, partial=True)
    if s.is_valid():
        s.save()
        return Response(s.data)
    return Response(s.errors, status=400)


@api_view(["PATCH"])
@permission_classes([IsAuthenticated])
def profile_update(request):
    user = request.user
    if "full_name" in request.data:
        user.full_name = request.data["full_name"]
    if "phone" in request.data:
        user.phone = request.data["phone"]
    if "iin" in request.data:
        user.iin = request.data["iin"]
    user.save()
    from .serializers import UserSerializer
    return Response(UserSerializer(user).data)
