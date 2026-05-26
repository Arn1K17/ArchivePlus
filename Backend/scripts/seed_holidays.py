#!/usr/bin/env python
"""
Запуск: python3 seed_holidays.py
Блокирует праздничные и санитарные дни РК на текущий и следующий год.
"""
import os, sys, django
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "archive_plus.settings.base")
django.setup()

from datetime import date
from archive_plus.apps.bookings.models import AvailableSlot

def block_day(d, reason=""):
    updated = AvailableSlot.objects.filter(date=d).update(is_blocked=True)
    created_count = 0
    if updated == 0:
        for hall in ["Читальный зал 1", "Читальный зал 2"]:
            for slot in ["09:00","10:00","11:00","13:00","14:00","15:00"]:
                obj, created = AvailableSlot.objects.get_or_create(date=d, time_slot=slot, hall=hall)
                obj.is_blocked = True
                obj.save()
                if created: created_count += 1
    print(f"  Blocked {d} — {reason}")

def seed_year(year):
    print(f"\n=== Праздничные дни РК {year} ===")
    holidays = [
        (date(year,  1,  1), "Новый год"),
        (date(year,  1,  2), "Новый год (продолжение)"),
        (date(year,  3,  8), "Международный женский день"),
        (date(year,  3, 21), "Наурыз мейрамы"),
        (date(year,  3, 22), "Наурыз мейрамы"),
        (date(year,  3, 23), "Наурыз мейрамы"),
        (date(year,  5,  1), "Праздник единства народа Казахстана"),
        (date(year,  5,  7), "День защитника Отечества"),
        (year and date(year,  5,  9), "День Победы"),
        (date(year,  7,  6), "День столицы"),
        (date(year,  8, 30), "День Конституции РК"),
        (date(year, 10, 25), "День Республики"),
        (date(year, 12, 16), "День Независимости"),
        (date(year, 12, 17), "День Независимости (продолжение)"),
    ]
    for d, name in holidays:
        if d: block_day(d, name)

    # Санитарные дни — последняя пятница каждого месяца
    print(f"\n=== Санитарные дни {year} ===")
    import calendar
    for month in range(1, 13):
        # Последняя пятница месяца
        last_day = calendar.monthrange(year, month)[1]
        d = date(year, month, last_day)
        while d.weekday() != 4:  # 4 = пятница
            d = date(year, month, d.day - 1)
        block_day(d, f"Санитарный день (последняя пятница {month:02d}.{year})")

today = date.today()
seed_year(today.year)
if today.month >= 10:
    seed_year(today.year + 1)

print("\n✅ Готово!")
