from django.contrib import admin
from .models import Booking, AvailableSlot
@admin.register(Booking)
class BookingAdmin(admin.ModelAdmin):
    list_display  = ["full_name","visit_date","time_slot","hall","purpose","status","created_at"]
    list_filter   = ["status","purpose","hall"]
    search_fields = ["full_name","fund"]
    ordering      = ["-created_at"]
    list_editable = ["status"]
@admin.register(AvailableSlot)
class SlotAdmin(admin.ModelAdmin):
    list_display = ["date","time_slot","hall","max_people","is_blocked"]
    list_filter  = ["hall","is_blocked"]
    list_editable = ["is_blocked","max_people"]
