import os
from cryptography.fernet import Fernet
from passlib.hash import bcrypt
import jwt
from datetime import datetime, timedelta

FERNET = Fernet(os.environ["FERNET_KEY"].encode())
JWT_SECRET = os.environ.get("JWT_SECRET", "change-me")
JWT_ALG = "HS256"

def hash_pw(pw: str) -> str:
    return bcrypt.hash(pw)

def verify_pw(pw: str, pw_hash: str) -> bool:
    return bcrypt.verify(pw, pw_hash)

def enc(s: str) -> str:
    return FERNET.encrypt(s.encode()).decode()

def dec(s: str) -> str:
    return FERNET.decrypt(s.encode()).decode()

def make_token(user_id: int, hours: int = 12) -> str:
    payload = {"sub": user_id, "exp": datetime.utcnow() + timedelta(hours=hours)}
    return jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALG)

def parse_token(token: str) -> int | None:
    try:
        p = jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALG])
        return int(p["sub"])
    except Exception:
        return None
