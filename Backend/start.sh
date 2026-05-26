#!/bin/bash
echo "Запуск Архив+ бэкенда..."

if [ ! -d "venv" ]; then
    echo "Создаём виртуальное окружение..."
    python3 -m venv venv
fi

source venv/bin/activate
echo "Устанавливаем зависимости..."
pip install -r requirements.txt -q

echo "Настраиваем базу данных..."
python3 manage.py makemigrations users bookings --noinput 2>/dev/null || true
python3 manage.py migrate --noinput

python3 manage.py shell -c "
from archive_plus.apps.users.models import User
if not User.objects.filter(email='admin@archive.kz').exists():
    User.objects.create_superuser(email='admin@archive.kz', password='admin123', full_name='Архивист')
    print('Создан архивист: admin@archive.kz / admin123')

from datetime import date, timedelta
from archive_plus.apps.bookings.models import AvailableSlot
today = date.today()
created = 0
for i in range(60):
    d = today + timedelta(days=i+1)
    if d.weekday() < 5:
        for hall in ['Читальный зал 1', 'Читальный зал 2']:
            for slot in ['09:00','10:00','11:00','13:00','14:00','15:00']:
                _, c = AvailableSlot.objects.get_or_create(date=d, time_slot=slot, hall=hall)
                if c: created += 1
if created: print(f'Создано {created} слотов')
"

python3 scripts/seed_holidays.py

echo ""
echo "Сервер запущен на http://localhost:8000"
echo "Архивист: admin@archive.kz / admin123"
echo "Для остановки нажмите Ctrl+C"
echo ""

python3 manage.py runserver
