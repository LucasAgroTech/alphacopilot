from fastapi import Header, HTTPException, Depends
from sqlalchemy.orm import Session
from .security import parse_token
from .db import get_db
from .models import User

def get_current_user(authorization: str = Header(...), db: Session = Depends(get_db)) -> User:
    if not authorization.lower().startswith("bearer "):
        raise HTTPException(401, "Invalid auth header")
    token = authorization.split(" ",1)[1]
    uid = parse_token(token)
    if not uid:
        raise HTTPException(401, "Invalid token")
    user = db.get(User, uid)
    if not user:
        raise HTTPException(401, "User not found")
    return user
