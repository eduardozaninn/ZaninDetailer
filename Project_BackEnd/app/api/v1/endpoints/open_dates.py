import datetime as dt
from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.dependencies.auth import AuthenticatedUser
from app.infra.database import get_db
from app.schemas.open_date import OpenDateListResponse, OpenDatesCreate
from app.services.open_date_service import OpenDateService

router = APIRouter(prefix="/open-dates", tags=["Open dates"])

DbSession = Annotated[AsyncSession, Depends(get_db)]


def get_svc(session: DbSession) -> OpenDateService:
    return OpenDateService(session)


Svc = Annotated[OpenDateService, Depends(get_svc)]


@router.get(
    "/",
    response_model=OpenDateListResponse,
    summary="Listar datas liberadas",
    description="Datas liberadas a partir de hoje, além dos sábados, que já abrem por padrão.",
)
async def list_open_dates(svc: Svc) -> OpenDateListResponse:
    items = await svc.list_upcoming()
    return OpenDateListResponse(total=len(items), items=items)


@router.post(
    "/",
    response_model=OpenDateListResponse,
    summary="Liberar datas [admin]",
    description="Libera uma ou mais datas. Se a data já estiver liberada, atualiza o horário.",
)
async def open_dates(
    data: OpenDatesCreate, svc: Svc, _: AuthenticatedUser
) -> OpenDateListResponse:
    items = await svc.open_dates(data)
    return OpenDateListResponse(total=len(items), items=items)


@router.delete(
    "/{day}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Fechar data [admin]",
    description="Fecha a data para novos agendamentos. Os já marcados continuam valendo.",
)
async def close_date(day: dt.date, svc: Svc, _: AuthenticatedUser) -> None:
    await svc.close_date(day)
