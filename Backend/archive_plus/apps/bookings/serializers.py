from rest_framework import serializers
from .models import Booking, AvailableSlot

class BookingSerializer(serializers.ModelSerializer):
    status_display  = serializers.CharField(source="get_status_display",  read_only=True)
    purpose_display = serializers.CharField(source="get_purpose_display", read_only=True)
    class Meta:
        model  = Booking
        fields = ["id","full_name","purpose","purpose_display","fund","visit_date",
                  "time_slot","hall","comment","status","status_display","rejection_reason","created_at"]
        read_only_fields = ["id","status","rejection_reason","created_at"]
    def validate(self, data):
        exclude_id = self.context.get("exclude_id")
        # При частичном обновлении берём значения из instance если не переданы
        instance = self.instance
        visit_date = data.get("visit_date", instance.visit_date if instance else None)
        time_slot  = data.get("time_slot",  instance.time_slot  if instance else None)
        hall       = data.get("hall",       instance.hall       if instance else "Читальный зал 1")

        if visit_date and time_slot:
            qs = Booking.objects.filter(
                visit_date=visit_date, time_slot=time_slot, hall=hall,
                status__in=[Booking.PENDING, Booking.CONFIRMED])
            if exclude_id:
                qs = qs.exclude(pk=exclude_id)
            if qs.count() >= 5:
                raise serializers.ValidationError(
                    {"time_slot": "Слот заполнен — все 5 мест заняты. Выберите другое время или дату."})
        return data
    def create(self, validated_data):
        validated_data["user"] = self.context["request"].user
        if not validated_data.get("full_name"):
            validated_data["full_name"] = self.context["request"].user.full_name
        return super().create(validated_data)

class BookingStatusUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model  = Booking
        fields = ["status","rejection_reason","hall","time_slot"]
    def validate(self, data):
        if data.get("status") == Booking.REJECTED and not data.get("rejection_reason"):
            raise serializers.ValidationError({"rejection_reason": "Укажите причину отказа"})
        return data

class AvailableSlotSerializer(serializers.ModelSerializer):
    available_count = serializers.IntegerField(read_only=True)
    class Meta:
        model  = AvailableSlot
        fields = ["id","date","time_slot","hall","max_people","is_blocked","available_count"]
