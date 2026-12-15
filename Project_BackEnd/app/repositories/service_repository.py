from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.service import Service, VehicleType
from app.schemas.service import ServiceCreate, ServiceUpdate


class ServiceRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_by_id(self, service_id: int) -> Service | None:
        result = await self._session.execute(
            select(Service).where(Service.id == service_id)
        )
        return result.scalar_one_or_none()

    async def get_by_name(self, name: str) -> Service | None:
        result = await self._session.execute(
            select(Service).where(Service.name == name)
        )
        return result.scalar_one_or_none()

    async def list_all(
        self,
        offset: int = 0,
        limit: int = 20,
        vehicle_type: VehicleType | None = None,
    ) -> tuple[list[Service], int]:
        count_query = select(func.count()).select_from(Service)
        list_query = select(Service).order_by(Service.name).offset(offset).limit(limit)

        if vehicle_type is not None:
            count_query = count_query.where(Service.vehicle_type == vehicle_type.value)
            list_query = list_query.where(Service.vehicle_type == vehicle_type.value)

        total_result = await self._session.execute(count_query)
        total = total_result.scalar_one()

        result = await self._session.execute(list_query)
        items = list(result.scalars().all())
        return items, total

    async def create(self, data: ServiceCreate, image_url: str | None = None) -> Service:
        service = Service(
            name=data.name,
            description=data.description,
            price=data.price,
            duration_minutes=data.duration_minutes,
            image_url=image_url,
            vehicle_type=data.vehicle_type.value,
        )

        self._session.add(service)
        await self._session.flush()
        await self._session.refresh(service)
        return service

    async def update(self, service: Service, data: ServiceUpdate, image_url: str | None = None) -> Service:
        update_data = data.model_dump(exclude_unset=True)
        if "vehicle_type" in update_data:
            update_data["vehicle_type"] = update_data["vehicle_type"].value
        for field, value in update_data.items():
            setattr(service, field, value)

        if image_url is not None:
            service.image_url = image_url
            
        await self._session.flush()
        await self._session.refresh(service)
        return service

    async def delete(self, service: Service) -> None:
        await self._session.delete(service)
        await self._session.flush()