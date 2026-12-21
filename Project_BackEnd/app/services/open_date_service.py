import datetime as dt
from zoneinfo import ZoneInfo

from fastapi import HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.cache import slots_cache
from app.core.config import settings
from app.models.open_date import OpenDate
from app.repositories.open_date_repository import OpenDateRepository
from app.schemas.open_date import OpenDatesCreate

TZ = ZoneInfo(settings.calendar_timezone)
SATURDAY = 5


class OpenDateService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._repo = OpenDateRepository(session)

    async def get_business_hours(self, day: dt.date) -> tuple[int, int]:
        """Horário de atendimento da data. Sábado abre por padrão; os outros
        dias só abrem se o admin liberar."""
        open_date = await self._repo.get(day)
        if open_date:
            return open_date.start_hour, open_date.end_hour
        if day.weekday() == SATURDAY:
            return settings.business_hour_start, settings.business_hour_end
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Não há atendimento nesta data. Escolha outro dia.",
        )

    async def list_upcoming(self) -> list[OpenDate]:
        return await self._repo.list_from(self._today())

    async def open_dates(self, data: OpenDatesCreate) -> list[OpenDate]:
        if data.start_hour >= data.end_hour:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="O horário de início deve ser antes do horário de fim.",
            )
        days = sorted(set(data.dates))
        if days[0] < self._today():
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Não é possível liberar uma data no passado.",
            )

        await self._repo.upsert(days, data.start_hour, data.end_hour)
        await self._commit_and_invalidate(days)
        return await self.list_upcoming()

    async def close_date(self, day: dt.date) -> None:
        if not await self._repo.delete(day):
            raise HTTPException(status_code=404, detail="Esta data não está liberada.")
        await self._commit_and_invalidate([day])

    async def _commit_and_invalidate(self, days: list[dt.date]) -> None:
        # Commit antes de limpar o cache: senão uma consulta no meio do caminho
        # guardaria de novo os horários antigos.
        await self._session.commit()
        for day in days:
            await slots_cache.invalidate(day.isoformat())

    @staticmethod
    def _today() -> dt.date:
        return dt.datetime.now(tz=TZ).date()
