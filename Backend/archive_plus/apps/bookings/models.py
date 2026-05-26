from django.db import models
from archive_plus.apps.users.models import User

class Booking(models.Model):
    PENDING   = "PENDING"
    CONFIRMED = "CONFIRMED"
    REJECTED  = "REJECTED"
    CANCELLED = "CANCELLED"
    STATUS_CHOICES = [
        (PENDING,   "На рассмотрении"),
        (CONFIRMED, "Подтверждено"),
        (REJECTED,  "Отказано"),
        (CANCELLED, "Отменено"),
    ]
    PURPOSE_CHOICES = [
        ("RESEARCH",  "Исследование"),
        ("REFERENCE", "Справка"),
        ("OTHER",     "Иное"),
    ]
    user             = models.ForeignKey(User, on_delete=models.CASCADE, related_name="bookings")
    full_name        = models.CharField(max_length=255)
    purpose          = models.CharField(max_length=20, choices=PURPOSE_CHOICES)
    fund             = models.CharField(max_length=255, blank=True)
    visit_date       = models.DateField()
    time_slot        = models.CharField(max_length=10)
    hall             = models.CharField(max_length=100, default="Читальный зал 1")
    comment          = models.TextField(blank=True)
    status           = models.CharField(max_length=20, choices=STATUS_CHOICES, default=PENDING)
    rejection_reason = models.TextField(blank=True)
    created_at       = models.DateTimeField(auto_now_add=True)
    updated_at       = models.DateTimeField(auto_now=True)
    class Meta:
        verbose_name = "Заявка"
        verbose_name_plural = "Заявки"
        ordering = ["-created_at"]
    def __str__(self):
        return f"{self.full_name} - {self.visit_date} {self.time_slot} ({self.status})"

class AvailableSlot(models.Model):
    date       = models.DateField()
    time_slot  = models.CharField(max_length=10)
    hall       = models.CharField(max_length=100, default="Читальный зал 1")
    max_people = models.PositiveIntegerField(default=5)
    is_blocked = models.BooleanField(default=False)
    class Meta:
        unique_together = ["date", "time_slot", "hall"]
        verbose_name = "Слот"
        verbose_name_plural = "Слоты"
    def __str__(self):
        return f"{self.date} {self.time_slot} - {self.hall}"
    @property
    def available_count(self):
        booked = Booking.objects.filter(
            visit_date=self.date, time_slot=self.time_slot, hall=self.hall,
            status__in=[Booking.PENDING, Booking.CONFIRMED]).count()
        return max(0, self.max_people - booked)
