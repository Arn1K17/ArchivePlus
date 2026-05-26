from django.urls import path
from . import views
urlpatterns = [
    path("",                  views.booking_list_create, name="booking-list-create"),
    path("<int:pk>/",         views.booking_detail,      name="booking-detail"),
    path("<int:pk>/update/",  views.booking_update,      name="booking-update"),
    path("slots/",            views.available_slots,     name="available-slots"),
    path("admin/",            views.admin_booking_list,  name="admin-list"),
    path("admin/<int:pk>/",   views.admin_booking_update,name="admin-update"),
    path("admin/slots/",      views.admin_slots,         name="admin-slots"),
]
