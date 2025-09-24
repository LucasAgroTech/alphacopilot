from sqlalchemy import Column, Integer, String, DateTime, JSON, ForeignKey
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship
from .db import Base

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True)
    email = Column(String, unique=True, index=True, nullable=False)
    pw_hash = Column(String, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

class ApiCredential(Base):
    __tablename__ = "api_credentials"
    user_id = Column(Integer, ForeignKey("users.id"), primary_key=True)
    exchange = Column(String, primary_key=True)  # "binance"
    api_key_enc = Column(String, nullable=False)
    api_secret_enc = Column(String, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

class Snapshot(Base):
    __tablename__ = "snapshots"
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    ts = Column(DateTime(timezone=True), server_default=func.now())
    positions_json = Column(JSON)
    prices_json = Column(JSON)

class Simulation(Base):
    __tablename__ = "simulations"
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    ts = Column(DateTime(timezone=True), server_default=func.now())
    strategy = Column(String)
    params_json = Column(JSON)
    result_json = Column(JSON)
    kpis_json = Column(JSON)

class Plan(Base):
    __tablename__ = "plans"
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    ts = Column(DateTime(timezone=True), server_default=func.now())
    strategy = Column(String)
    plan_json = Column(JSON)
    explanation_md = Column(String)
    paper_orders_json = Column(JSON)
