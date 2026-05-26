from datetime import date, timedelta
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated, BasePermission
from rest_framework.response import Response
from archive_plus.apps.users.models import User
from .models import Booking, AvailableSlot
from .serializers import BookingSerializer, BookingStatusUpdateSerializer, AvailableSlotSerializer

class IsAdmin(BasePermission):
    def has_permission(self, request, view):
        return request.user.is_authenticated and request.user.role == User.ADMIN

@api_view(["GET","POST"])
@permission_classes([IsAuthenticated])
def booking_list_create(request):
    if request.method == "GET":
        return Response(BookingSerializer(Booking.objects.filter(user=request.user), many=True).data)
    s = BookingSerializer(data=request.data, context={"request": request})
    if s.is_valid():
        s.save()
        return Response(s.data, status=201)
    return Response(s.errors, status=400)

@api_view(["GET","DELETE"])
@permission_classes([IsAuthenticated])
def booking_detail(request, pk):
    try:
        booking = Booking.objects.get(pk=pk)
    except Booking.DoesNotExist:
        return Response({"message": "Заявка не найдена"}, status=404)
    if booking.user != request.user and request.user.role != User.ADMIN:
        return Response({"message": "Нет доступа"}, status=403)
    if request.method == "GET":
        return Response(BookingSerializer(booking).data)
    if booking.status not in [Booking.PENDING, Booking.CONFIRMED]:
        return Response({"message": "Нельзя отменить"}, status=400)
    booking.status = Booking.CANCELLED
    booking.save()
    return Response({"message": "Заявка отменена"})

@api_view(["GET"])
@permission_classes([IsAuthenticated])
def available_slots(request):
    date_str = request.query_params.get("date")
    if date_str:
        slots = AvailableSlot.objects.filter(date=date_str, is_blocked=False)
    else:
        today = date.today()
        slots = AvailableSlot.objects.filter(
            date__gte=today, date__lte=today+timedelta(days=14), is_blocked=False)
    return Response(AvailableSlotSerializer(slots, many=True).data)

@api_view(["GET"])
@permission_classes([IsAdmin])
def admin_booking_list(request):
    qs = Booking.objects.select_related("user").all()
    if s := request.query_params.get("status"): qs = qs.filter(status=s)
    if d := request.query_params.get("date"):   qs = qs.filter(visit_date=d)
    return Response(BookingSerializer(qs, many=True).data)

@api_view(["PATCH"])
@permission_classes([IsAdmin])
def admin_booking_update(request, pk):
    try:
        booking = Booking.objects.get(pk=pk)
    except Booking.DoesNotExist:
        return Response({"message": "Заявка не найдена"}, status=404)
    s = BookingStatusUpdateSerializer(booking, data=request.data, partial=True)
    if s.is_valid():
        s.save()
        return Response(BookingSerializer(booking).data)
    return Response(s.errors, status=400)

@api_view(["GET","POST"])
@permission_classes([IsAdmin])
def admin_slots(request):
    if request.method == "GET":
        return Response(AvailableSlotSerializer(AvailableSlot.objects.all(), many=True).data)
    s = AvailableSlotSerializer(data=request.data)
    if s.is_valid():
        s.save()
        return Response(s.data, status=201)
    return Response(s.errors, status=400)


@api_view(["PATCH"])
@permission_classes([IsAuthenticated])
def booking_update(request, pk):
    try:
        booking = Booking.objects.get(pk=pk)
    except Booking.DoesNotExist:
        return Response({"message": "Заявка не найдена"}, status=404)
    if booking.user != request.user:
        return Response({"message": "Нет доступа"}, status=403)
    if booking.status not in [Booking.PENDING, Booking.CONFIRMED]:
        return Response({"message": "Нельзя редактировать эту заявку"}, status=400)
    s = BookingSerializer(booking, data=request.data, partial=True,
                          context={"request": request, "exclude_id": pk})
    if s.is_valid():
        s.save()
        booking.refresh_from_db()
        return Response(BookingSerializer(booking).data)
    # Возвращаем понятную ошибку
    first_error = ""
    for field, errors in s.errors.items():
        if isinstance(errors, list):
            first_error = errors[0]
        elif isinstance(errors, str):
            first_error = errors
        break
    return Response({"message": str(first_error) or "Ошибка при обновлении заявки"}, status=400)
