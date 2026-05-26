# Архив+ — полный проект

## Структура
```
ArchivePlusFull/
├── iOS/                  ← Xcode проект (Swift)
│   ├── ArchivePlus.xcodeproj
│   └── ArchivePlus/
└── Backend/              ← Django REST API
    ├── docker-compose.yml
    ├── Dockerfile
    └── ...
```

## Запуск бэкенда (2 команды)

```bash
cd Backend
cp .env.example .env
docker-compose up --build
```

Сервер запустится на http://localhost:8000

Автоматически создаётся:
- Аккаунт архивиста: admin@archive.kz / admin123
- Слоты на 14 дней вперёд
- Django Admin: http://localhost:8000/admin/

## Запуск iOS

1. Откройте `iOS/ArchivePlus.xcodeproj` в Xcode
2. В файле `Services/APIClient.swift` убедитесь что:
   - Симулятор: baseURL = "http://localhost:8000/api/v1"
   - Реальное устройство: baseURL = "http://ВАШ_IP:8000/api/v1"
3. Нажмите Cmd+R

## Аккаунты для теста

| Роль        | Email               | Пароль   |
|-------------|---------------------|----------|
| Архивист    | admin@archive.kz    | admin123 |
| Пользователь| любой@email.com     | 8+ символов |

## API endpoints

| Метод  | URL                            | Описание              |
|--------|--------------------------------|-----------------------|
| POST   | /api/v1/auth/register/         | Регистрация           |
| POST   | /api/v1/auth/login/            | Вход                  |
| POST   | /api/v1/auth/refresh/          | Обновить токен        |
| GET    | /api/v1/auth/profile/          | Профиль               |
| GET    | /api/v1/bookings/              | Мои заявки            |
| POST   | /api/v1/bookings/              | Создать заявку        |
| DELETE | /api/v1/bookings/{id}/         | Отменить заявку       |
| GET    | /api/v1/bookings/slots/        | Доступные слоты       |
| GET    | /api/v1/bookings/admin/        | Все заявки (админ)    |
| PATCH  | /api/v1/bookings/admin/{id}/   | Подтвердить/отказать  |
