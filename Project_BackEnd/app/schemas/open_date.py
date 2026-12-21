import datetime as dt

from pydantic import BaseModel, ConfigDict, Field


class OpenDatesCreate(BaseModel):
    dates: list[dt.date] = Field(min_length=1, max_length=60, examples=[["2026-12-28", "2026-12-29"]])
    start_hour: int = Field(ge=0, le=22, examples=[8])
    end_hour: int = Field(ge=1, le=23, examples=[18])


class OpenDateResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    date: dt.date
    start_hour: int
    end_hour: int


class OpenDateListResponse(BaseModel):
    total: int
    items: list[OpenDateResponse]
