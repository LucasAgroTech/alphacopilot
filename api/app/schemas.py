from pydantic import BaseModel, EmailStr
from typing import Optional, Dict, Any, List

class Signup(BaseModel):
    email: EmailStr
    password: str

class Login(BaseModel):
    email: EmailStr
    password: str

class ConnectBinance(BaseModel):
    api_key: str
    api_secret: str

class SimReq(BaseModel):
    strategy: str
    params: Optional[Dict[str, Any]] = None

class ExplainReq(BaseModel):
    profile: Dict[str, Any]
    kpis: Dict[str, Any]
    current_allocation: Dict[str, float]
    target_allocation: Dict[str, float]
    strategy: str
    suggested_orders: List[Dict[str, Any]]
    notes: Optional[str] = None
