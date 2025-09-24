from binance.client import Client

def get_spot_positions(api_key: str, api_secret: str):
    c = Client(api_key, api_secret)
    account = c.get_account()
    balances = [b for b in account["balances"] if float(b["free"]) + float(b["locked"]) > 0]
    prices = {p["symbol"]: float(p["price"]) for p in c.get_all_tickers()}
    # Normaliza para USDT quando fizer sentido
    out = []
    for b in balances:
        asset = b["asset"]
        qty = float(b["free"]) + float(b["locked"])
        symbol = f"{asset}USDT"
        price = prices.get(symbol, 0.0)
        out.append({"asset": asset, "qty": qty, "symbol": symbol, "price": price, "value_usdt": qty*price if price else 0})
    return out, prices
