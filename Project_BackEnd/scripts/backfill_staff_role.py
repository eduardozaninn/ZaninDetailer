import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.infra.supabase_client import get_supabase_admin


def main() -> None:
    admin = get_supabase_admin()
    users = admin.auth.admin.list_users()

    updated = 0
    skipped = 0

    for u in users:
        current_role = (u.app_metadata or {}).get("role")
        if current_role == "staff":
            skipped += 1
            print(f"ja marcado: {u.email} ({u.id})")
            continue

        admin.auth.admin.update_user_by_id(u.id, {"app_metadata": {"role": "staff"}})
        updated += 1
        print(f"atualizado: {u.email} ({u.id})")

    print(f"\nTotal: {updated} atualizado(s), {skipped} ja estavam marcado(s).")


if __name__ == "__main__":
    main()
