"""Datas liberadas pelo admin.

Usa o banco configurado no ambiente dentro de uma transação que é sempre
desfeita no fim. O Google Calendar é substituído: nenhum evento é criado.
"""
import datetime as dt

import httpx
import pytest
from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.pool import NullPool

import app.services.appointment_service as appointment_module
from app.core.cache import slots_cache
from app.core.config import settings
from app.dependencies.auth import get_current_user
from app.infra.database import get_db
from app.main import app
from app.models.service import Service

API = "/api/v1"


def next_weekday(weekday: int, weeks_ahead: int = 8) -> dt.date:
    base = dt.date.today() + dt.timedelta(weeks=weeks_ahead)
    return base + dt.timedelta(days=(weekday - base.weekday()) % 7)


TUESDAY = next_weekday(1)
WEDNESDAY = next_weekday(2)
SATURDAY = next_weekday(5)


@pytest.fixture
async def session(monkeypatch):
    async def fake_create(**_):
        return "evento-falso"

    async def fake_update(*_, **__):
        return None

    async def fake_busy(*_):
        return []

    monkeypatch.setattr(appointment_module, "create_calendar_event", fake_create)
    monkeypatch.setattr(appointment_module, "update_calendar_event", fake_update)
    monkeypatch.setattr(appointment_module, "get_busy_slots", fake_busy)
    await slots_cache.invalidate("")

    engine = create_async_engine(settings.database_url, poolclass=NullPool)
    async with engine.connect() as conn:
        transaction = await conn.begin()
        async with AsyncSession(
            conn,
            expire_on_commit=False,
            autoflush=False,
            join_transaction_mode="create_savepoint",
        ) as s:
            yield s
        await transaction.rollback()
    await engine.dispose()
    await slots_cache.invalidate("")


@pytest.fixture
async def client(session):
    async def override_db():
        yield session
        await session.commit()

    app.dependency_overrides[get_db] = override_db
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as c:
        yield c
    app.dependency_overrides.clear()


@pytest.fixture
def admin(client):
    app.dependency_overrides[get_current_user] = lambda: None
    return client


@pytest.fixture
async def service_id(session) -> int:
    service = Service(name="Servico pytest datas", price=100, duration_minutes=60)
    session.add(service)
    await session.commit()
    return service.id


async def get_slots(client, service_id, day):
    return await client.get(
        f"{API}/appointments/available-slots",
        params={"service_id": service_id, "date": day.isoformat()},
    )


def booking(service_id, day, hour):
    return {
        "service_id": service_id,
        "scheduled_start": f"{day.isoformat()}T{hour:02d}:00:00-03:00",
        "client": {
            "full_name": "Cliente Pytest",
            "phone": "44999999999",
            "license_plate": "PYT9T99",
        },
    }


async def open_days(client, days, start=8, end=18):
    return await client.post(
        f"{API}/open-dates/",
        json={"dates": [d.isoformat() for d in days], "start_hour": start, "end_hour": end},
    )


async def test_saturday_stays_open_and_weekday_closed_by_default(client, service_id):
    assert (await get_slots(client, service_id, SATURDAY)).json()["slots"]
    assert (await get_slots(client, service_id, TUESDAY)).status_code == 422
    response = await client.post(f"{API}/appointments/", json=booking(service_id, TUESDAY, 9))
    assert response.status_code == 422


async def test_opened_weekday_uses_its_own_hours(admin, service_id):
    assert (await open_days(admin, [TUESDAY], 13, 17)).status_code == 200

    slots = (await get_slots(admin, service_id, TUESDAY)).json()["slots"]
    assert slots[0]["start"][11:16] == "13:00"
    assert slots[-1]["start"][11:16] == "16:30"

    for hour, expected in ((9, 422), (17, 422), (14, 201)):
        response = await admin.post(
            f"{API}/appointments/", json=booking(service_id, TUESDAY, hour)
        )
        assert response.status_code == expected, response.text


async def test_changing_hours_and_closing_refresh_the_slots(admin, service_id):
    await open_days(admin, [TUESDAY, WEDNESDAY])
    assert (await get_slots(admin, service_id, TUESDAY)).json()["slots"][0]["start"][11:16] == "08:00"

    listed = (await open_days(admin, [TUESDAY], 10, 12)).json()["items"]
    hours = {i["date"]: (i["start_hour"], i["end_hour"]) for i in listed}
    assert hours[TUESDAY.isoformat()] == (10, 12)
    assert hours[WEDNESDAY.isoformat()] == (8, 18)
    assert (await get_slots(admin, service_id, TUESDAY)).json()["slots"][0]["start"][11:16] == "10:00"

    assert (await admin.delete(f"{API}/open-dates/{TUESDAY}")).status_code == 204
    assert (await get_slots(admin, service_id, TUESDAY)).status_code == 422
    assert (await admin.delete(f"{API}/open-dates/{TUESDAY}")).status_code == 404


async def test_reschedule_follows_the_same_rule(admin, service_id):
    created = await admin.post(f"{API}/appointments/", json=booking(service_id, SATURDAY, 9))
    url = f"{API}/appointments/{created.json()['id']}/reschedule"
    new_start = {"scheduled_start": f"{TUESDAY}T09:00:00-03:00"}

    assert (await admin.patch(url, json=new_start)).status_code == 422
    await open_days(admin, [TUESDAY])
    assert (await admin.patch(url, json=new_start)).status_code == 200


async def test_rejects_invalid_requests(admin):
    yesterday = dt.date.today() - dt.timedelta(days=2)
    assert (await open_days(admin, [yesterday])).status_code == 422
    assert (await open_days(admin, [TUESDAY], 18, 8)).status_code == 422
    assert (await open_days(admin, [])).status_code == 422


async def test_only_admin_can_change_dates(client):
    assert (await open_days(client, [TUESDAY])).status_code in (401, 403)
    assert (await client.delete(f"{API}/open-dates/{TUESDAY}")).status_code in (401, 403)
    assert (await client.get(f"{API}/open-dates/")).status_code == 200
