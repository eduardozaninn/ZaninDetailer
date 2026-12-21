import datetime as dt

from sqlalchemy import delete, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.open_date import OpenDate


class OpenDateRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get(self, day: dt.date) -> OpenDate | None:
        result = await self._session.execute(select(OpenDate).where(OpenDate.date == day))
        return result.scalar_one_or_none()

    async def list_from(self, day: dt.date) -> list[OpenDate]:
        result = await self._session.execute(
            select(OpenDate)
            .where(OpenDate.date >= day)
            .order_by(OpenDate.date)
            .execution_options(populate_existing=True)
        )
        return list(result.scalars().all())

    async def upsert(self, days: list[dt.date], start_hour: int, end_hour: int) -> None:
        stmt = insert(OpenDate).values(
            [{"date": d, "start_hour": start_hour, "end_hour": end_hour} for d in days]
        )
        await self._session.execute(
            stmt.on_conflict_do_update(
                index_elements=[OpenDate.date],
                set_={
                    "start_hour": stmt.excluded.start_hour,
                    "end_hour": stmt.excluded.end_hour,
                },
            )
        )

    async def delete(self, day: dt.date) -> bool:
        result = await self._session.execute(delete(OpenDate).where(OpenDate.date == day))
        return result.rowcount > 0
