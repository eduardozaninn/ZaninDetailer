from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = 'b7e4d2a91c3f'
down_revision: Union[str, Sequence[str], None] = '9a1f2c3d4e5b'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        'services',
        sa.Column('vehicle_type', sa.String(length=20), nullable=False, server_default='car'),
    )
    op.create_index('ix_services_vehicle_type', 'services', ['vehicle_type'])
    op.create_check_constraint(
        'ck_services_vehicle_type_valid',
        'services',
        "vehicle_type IN ('car', 'motorcycle')",
    )


def downgrade() -> None:
    op.drop_constraint('ck_services_vehicle_type_valid', 'services', type_='check')
    op.drop_index('ix_services_vehicle_type', table_name='services')
    op.drop_column('services', 'vehicle_type')
