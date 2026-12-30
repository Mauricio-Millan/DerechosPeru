"""Alta de usuario en el primer acceso (BD fuera de Supabase).

Ejecutar:  python -m tests.test_alta_usuario
"""
import asyncio
import uuid

from app.core import auth


class _Db:
    def __init__(self, role):
        self.role, self.sql, self.commits = role, [], 0

    async def scalar(self, _query):
        return self.role

    async def execute(self, query, params):
        self.sql.append((str(query), params))

    async def commit(self):
        self.commits += 1


def _load(db, payload):
    original = auth._decode
    auth._decode = lambda _token: payload
    try:
        return asyncio.run(auth._load_user("token", db))
    finally:
        auth._decode = original


def test_usuario_nuevo_se_registra():
    db = _Db(role=None)
    uid = uuid.uuid4()
    user = _load(db, {"sub": str(uid), "email": "a@b.pe", "user_metadata": {"display_name": "Ana"}})
    assert user.role == "ciudadano" and db.commits == 1
    assert "auth.users" in db.sql[0][0] and db.sql[0][1] == {"id": uid, "email": "a@b.pe"}
    assert "profile" in db.sql[1][0] and db.sql[1][1] == {"id": uid, "name": "Ana"}


def test_usuario_existente_no_escribe():
    db = _Db(role="admin")
    user = _load(db, {"sub": str(uuid.uuid4())})
    assert user.role == "admin" and db.sql == [] and db.commits == 0


if __name__ == "__main__":
    test_usuario_nuevo_se_registra()
    test_usuario_existente_no_escribe()
    print("OK: alta de usuario")
