import os, math
from fastapi import FastAPI, Depends, HTTPException, Body
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from .db import Base, engine, get_db
from .models import User, ApiCredential, Snapshot, Simulation, Plan
from .schemas import Signup, Login, ConnectBinance, SimReq, ExplainReq
from .security import hash_pw, verify_pw, make_token, enc, dec
from .deps import get_current_user
from .binance_client import get_spot_positions
from .strategies import current_allocation, rebalance_bands
from .openai_client import llm_explain
from .emailer import send_email

app = FastAPI(title="AlphaCopilot API")

# Configuração CORS para permitir acesso do frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Em produção, especificar os domínios exatos
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# cria tabelas simples no boot
Base.metadata.create_all(bind=engine)

@app.get("/")
def root():
    return {"message": "AlphaCopilot API", "status": "online"}

@app.get("/health")
def health():
    return {"status": "healthy"}

@app.post("/auth/signup")
def signup(payload: Signup, db: Session = Depends(get_db)):
    if db.query(User).filter_by(email=payload.email).first():
        raise HTTPException(400, "E-mail já cadastrado")
    u = User(email=payload.email, pw_hash=hash_pw(payload.password))
    db.add(u); db.commit(); db.refresh(u)
    token = make_token(u.id)
    return {"token": token, "user_id": u.id}

@app.post("/auth/login")
def login(payload: Login, db: Session = Depends(get_db)):
    u = db.query(User).filter_by(email=payload.email).first()
    if not u or not verify_pw(payload.password, u.pw_hash):
        raise HTTPException(401, "Credenciais inválidas")
    return {"token": make_token(u.id), "user_id": u.id}

@app.post("/exchanges/binance/connect")
def connect_binance(payload: ConnectBinance, user=Depends(get_current_user), db: Session = Depends(get_db)):
    c = ApiCredential(
        user_id=user.id, exchange="binance",
        api_key_enc=enc(payload.api_key),
        api_secret_enc=enc(payload.api_secret)
    )
    db.merge(c); db.commit()
    return {"ok": True}

@app.get("/portfolio/positions")
def positions(user=Depends(get_current_user), db: Session = Depends(get_db)):
    cred = db.get(ApiCredential, (user.id, "binance"))
    if not cred:
        raise HTTPException(400, "Conecte a Binance primeiro")
    positions, prices = get_spot_positions(dec(cred.api_key_enc), dec(cred.api_secret_enc))
    snap = Snapshot(user_id=user.id, positions_json=positions, prices_json=prices)
    db.add(snap); db.commit()
    
    # Calcular valor total e formatar dados para o frontend
    total_value_usd = sum(float(pos.get("value_usdt", 0)) for pos in positions)
    formatted_positions = []
    
    for pos in positions:
        formatted_positions.append({
            "symbol": pos.get("asset", ""),
            "quantity": float(pos.get("free", 0)) + float(pos.get("locked", 0)),
            "value_usd": float(pos.get("value_usdt", 0)),
            "percentage": float(pos.get("value_usdt", 0)) / total_value_usd if total_value_usd > 0 else 0
        })
    
    return {
        "total_value_usd": total_value_usd,
        "positions": formatted_positions,
        "last_updated": snap.created_at.isoformat()
    }

@app.post("/strategy/simulate")
def simulate(req: SimReq, user=Depends(get_current_user), db: Session = Depends(get_db)):
    # usa último snapshot
    snap = db.query(Snapshot).filter_by(user_id=user.id).order_by(Snapshot.id.desc()).first()
    if not snap:
        raise HTTPException(400, "Crie um snapshot de carteira primeiro (/portfolio/positions)")
    pos = snap.positions_json or []
    prices = snap.prices_json or {}
    alloc = current_allocation(pos)
    total = sum(p["value_usdt"] for p in pos)
    target = req.params.get("target_allocation", {"BTC":0.5,"ETH":0.3,"USDT":0.2})
    band = float(req.params.get("band_pp", 5))
    if req.strategy == "rebalance_bands":
        orders = rebalance_bands(alloc, target, prices, total, band_pp=band)
    else:
        orders = []
    kpis = {"total_value_usdt": total, "alloc": alloc}
    sim = Simulation(user_id=user.id, strategy=req.strategy, params_json=req.params, result_json={"orders": orders}, kpis_json=kpis)
    db.add(sim); db.commit(); db.refresh(sim)
    return {"kpis": kpis, "suggested_orders": orders, "simulation_id": sim.id}

@app.post("/strategy/explain")
async def explain(payload: ExplainReq, user=Depends(get_current_user), db: Session = Depends(get_db)):
    md = await llm_explain(payload.model_dump())
    plan = Plan(user_id=user.id, strategy=payload.strategy, plan_json={"target": payload.target_allocation, "orders": payload.suggested_orders}, explanation_md=md)
    db.add(plan); db.commit(); db.refresh(plan)
    # e-mail opcional
    try:
        send_email(to=user.email, subject="[AlphaCopilot] Novo Plano Gerado", html=f"<pre>{md}</pre>", text=md)
    except Exception:
        pass
    return {"plan_id": plan.id, "explanation_md": md}

@app.get("/plans/latest")
def plans_latest(user=Depends(get_current_user), db: Session = Depends(get_db)):
    p = db.query(Plan).filter_by(user_id=user.id).order_by(Plan.id.desc()).first()
    if not p: raise HTTPException(404, "Sem planos")
    return {"plan": {"strategy": p.strategy, "explanation_md": p.explanation_md, "plan_json": p.plan_json}}
