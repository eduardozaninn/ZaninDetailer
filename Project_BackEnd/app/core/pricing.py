from decimal import Decimal

from app.models.service import VehicleType

VALID_VEHICLE_SIZES = ("hatch_sedan", "suv_medio", "suv_grande")

VEHICLE_SIZE_SURCHARGE: dict[str, Decimal] = {
    "hatch_sedan": Decimal("0"),
    "suv_medio": Decimal("20"),
    "suv_grande": Decimal("35"),
}


def size_surcharge(vehicle_type: str, vehicle_size: str) -> Decimal:
    """Size surcharge only applies to cars; motorcycles never pay it."""
    if vehicle_type == VehicleType.MOTORCYCLE.value:
        return Decimal("0")
    return VEHICLE_SIZE_SURCHARGE.get(vehicle_size, Decimal("0"))
