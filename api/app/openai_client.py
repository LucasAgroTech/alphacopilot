import os, httpx

OPENAI_API_KEY = os.environ["OPENAI_API_KEY"]
OPENAI_MODEL   = os.environ.get("OPENAI_MODEL","gpt-4o-mini")

async def llm_explain(payload: dict) -> str:
    # Exemplo com API compatível com Chat Completions
    url = "https://api.openai.com/v1/chat/completions"
    headers = {"Authorization": f"Bearer {OPENAI_API_KEY}"}
    messages = [
        {"role": "system", "content": (
            "Você é um analista quantitativo explicando recomendações de alocação cripto. "
            "NUNCA prometa retornos. Destaque riscos, volatilidade e que é uma simulação educativa. "
            "Sempre proponha passos objetivos (ordens sugeridas) e alternativas conservadoras."
        )},
        {"role":"user","content": f"{payload}"}
    ]
    async with httpx.AsyncClient(timeout=30) as client:
        r = await client.post(url, headers=headers, json={"model": OPENAI_MODEL, "messages": messages})
        r.raise_for_status()
        return r.json()["choices"][0]["message"]["content"]
