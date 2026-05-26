#!/bin/bash
set -e
echo "Waiting for PostgreSQL..."
while ! python -c "import psycopg2; psycopg2.connect(dbname='$DB_NAME',user='$DB_USER',password='$DB_PASSWORD',host='$DB_HOST',port='$DB_PORT')" 2>/dev/null; do sleep 1; done
echo "PostgreSQL ready"
python manage.py migrate --noinput
python manage.py collectstatic --noinput
python manage.py shell -c "
from archive_plus.apps.users.models import User
if not User.objects.filter(email='admin@archive.kz').exists():
    User.objects.create_superuser(email='admin@archive.kz', password='admin123', full_name='Архивист')
    print('Admin created')
"
python scripts/seed_holidays.py
exec gunicorn archive_plus.wsgi:application --bind 0.0.0.0:8000 --workers 2 --timeout 60 --access-logfile -
