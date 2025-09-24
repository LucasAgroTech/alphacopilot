from typing import Dict, List

def current_allocation(positions: List[dict]) -> Dict[str, float]:
    total = sum(p["value_usdt"] for p in positions)
    if total <= 0: return {p["asset"]: 0 for p in positions}
    return {p["asset"]: p["value_usdt"]/total for p in positions}

def rebalance_bands(curr: Dict[str,float], target: Dict[str,float], prices: Dict[str,float], total_value: float, band_pp: float = 5.0):
    orders = []
    for asset, tgt in target.items():
        cur = curr.get(asset, 0.0)
        diff_pp = (cur - tgt) * 100
        if abs(diff_pp) >= band_pp and total_value > 0:
            delta_val = (tgt - cur) * total_value
            price = prices.get(f"{asset}USDT", 0.0) or 0.0
            if price > 0:
                qty = abs(delta_val) / price
                side = "BUY" if delta_val > 0 else "SELL"
                orders.append({"symbol": f"{asset}USDT", "side": side, "qty": round(qty, 6)})
    return orders

def ema(series, n):
    k = 2/(n+1)
    ema_val = None
    out = []
    for x in series:
        ema_val = x if ema_val is None else (x - ema_val)*k + ema_val
        out.append(ema_val)
    return out

def momentum_signal(prices_series: Dict[str, list], fast=10, slow=30):
    sig = {}
    for asset, xs in prices_series.items():
        if len(xs) < slow: 
            sig[asset] = "neutral"
            continue
        efast = ema(xs, fast)[-1]
        eslow = ema(xs, slow)[-1]
        sig[asset] = "positive" if efast > eslow else "neutral"
    return sig
