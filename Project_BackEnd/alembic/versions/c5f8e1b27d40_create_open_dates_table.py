from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = 'c5f8e1b27d40'
down_revision: Union[str, Sequence[str], None] = 'b7e4d2a91c3f'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'open_dates',
        sa.Column('date', sa.Date(), nullable=False),
        sa.Column('start_hour', sa.SmallInteger(), nullable=False),
        sa.Column('end_hour', sa.SmallInteger(), nullable=False),
        sa.Column(
            'created_at',
            sa.DateTime(timezone=True),
            server_default=sa.text('now()'),
            nullable=False,
        ),
        sa.CheckConstraint(
            'start_hour >= 0 AND start_hour < end_hour AND end_hour <= 23',
            name='ck_open_dates_hours_valid',
        ),
        sa.PrimaryKeyConstraint('date'),
    )


def downgrade() -> None:
    op.drop_table('open_dates')
