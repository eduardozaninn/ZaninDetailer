from datetime import date, datetime

from sqlalchemy import CheckConstraint, Date, DateTime, SmallInteger, func
from sqlalchemy.orm import Mapped, mapped_column

from app.infra.database import Base


class OpenDate(Base):
    """Data liberada pelo admin para agendamento, além dos sábados."""

    __tablename__ = "open_dates"
    __table_args__ = (
        CheckConstraint(
            "start_hour >= 0 AND start_hour < end_hour AND end_hour <= 23",
            name="ck_open_dates_hours_valid",
        ),
    )

    date: Mapped[date] = mapped_column(Date, primary_key=True)
    start_hour: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    end_hour: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    def __repr__(self) -> str:
        return f"<OpenDate {self.date} {self.start_hour}h-{self.end_hour}h>"
