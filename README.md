# AlphaCopilot - Sistema de Trading Inteligente

Sistema completo de trading com IA para análise de carteira, estratégias de rebalanceamento e explicações inteligentes via OpenAI.

## 🚀 Funcionalidades

- **Autenticação segura** com JWT e criptografia Fernet
- **Integração Binance** (read-only) para análise de carteira
- **Estratégias de rebalanceamento** automatizadas
- **Análises IA** via OpenAI para explicações detalhadas
- **Notificações por email** via AWS SES
- **Interface web** em Streamlit
- **Deploy em Kubernetes** na AWS

## 📋 Pré-requisitos

### Desenvolvimento Local
- Docker e Docker Compose
- Python 3.11+
- Chave API OpenAI
- Conta Binance (com API read-only)

### Produção (AWS)
- Cluster EKS
- RDS PostgreSQL
- ElastiCache Redis
- SES configurado
- ECR para imagens Docker

## 🛠️ Configuração Rápida

### 1. Desenvolvimento Local

```bash
# 1. Clone o repositório
git clone <repo-url>
cd alphacopilot

# 2. Configure as variáveis de ambiente
cp .env.example .env
# Edite o .env com suas chaves

# 3. Gere a chave Fernet
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"

# 4. Suba os serviços
docker-compose up -d

# 5. Acesse a aplicação
# API: http://localhost:8000
# Web: http://localhost:8501
```

### 2. Deploy em Produção (AWS)

```bash
# 1. Crie o cluster EKS
eksctl create cluster \
  --name alphacopilot-eks \
  --region sa-east-1 \
  --nodes 2 --node-type t3.large

# 2. Configure o namespace
kubectl apply -f k8s/namespace.yaml

# 3. Configure os secrets (após criar no Secrets Manager)
kubectl apply -f k8s/secrets.yaml

# 4. Deploy dos serviços
kubectl apply -f k8s/api-deployment.yaml
kubectl apply -f k8s/api-service.yaml
kubectl apply -f k8s/web-deployment.yaml
kubectl apply -f k8s/web-service.yaml
kubectl apply -f k8s/ingress.yaml
```

## 📁 Estrutura do Projeto

```
alphacopilot/
├── api/                    # API FastAPI
│   ├── app/
│   │   ├── main.py        # Endpoints principais
│   │   ├── models.py      # Modelos SQLAlchemy
│   │   ├── security.py    # Autenticação e criptografia
│   │   ├── binance_client.py # Cliente Binance
│   │   ├── strategies.py  # Estratégias de trading
│   │   ├── openai_client.py # Cliente OpenAI
│   │   └── emailer.py     # Sistema de email
│   └── Dockerfile
├── web/                   # Interface Streamlit
│   ├── app.py
│   └── Dockerfile
├── k8s/                   # Manifests Kubernetes
├── infra/                 # Scripts de infraestrutura
└── docker-compose.yml    # Desenvolvimento local
```

## 🔐 Segurança

- **Credenciais criptografadas**: APIs keys armazenadas com Fernet
- **JWT tokens**: Autenticação stateless
- **Read-only Binance**: Apenas leitura de carteira
- **Secrets Manager**: Gerenciamento seguro de credenciais em produção
- **HTTPS**: TLS obrigatório em produção

## 🎯 Endpoints da API

### Autenticação
- `POST /auth/signup` - Cadastro de usuário
- `POST /auth/login` - Login

### Exchange
- `POST /exchanges/binance/connect` - Conectar conta Binance

### Portfolio
- `GET /portfolio/positions` - Obter posições da carteira

### Estratégias
- `POST /strategy/simulate` - Simular estratégia
- `POST /strategy/explain` - Gerar explicação IA
- `GET /plans/latest` - Último plano gerado

## 🧪 Exemplo de Uso

```python
import requests

# Login
r = requests.post("http://localhost:8000/auth/login", 
                 json={"email": "user@example.com", "password": "senha"})
token = r.json()["token"]
headers = {"Authorization": f"Bearer {token}"}

# Conectar Binance
requests.post("http://localhost:8000/exchanges/binance/connect",
              json={"api_key": "xxx", "api_secret": "xxx"},
              headers=headers)

# Obter posições
r = requests.get("http://localhost:8000/portfolio/positions", headers=headers)
print(r.json())

# Simular rebalanceamento
r = requests.post("http://localhost:8000/strategy/simulate",
                 json={
                     "strategy": "rebalance_bands",
                     "params": {
                         "target_allocation": {"BTC": 0.6, "ETH": 0.3, "USDT": 0.1},
                         "band_pp": 5
                     }
                 }, headers=headers)
print(r.json())
```

## 🚨 Avisos Importantes

⚠️ **Este sistema é apenas para fins educativos e de simulação**
- Não é uma recomendação de investimento
- Mercado de criptomoedas é altamente volátil
- Sempre faça sua própria pesquisa (DYOR)
- Use apenas fundos que pode perder

## 📝 Próximos Passos

1. Configure seu ambiente (local ou AWS)
2. Obtenha suas chaves de API (OpenAI, Binance)
3. Configure o SES para notificações
4. Execute o sistema e teste as funcionalidades
5. Monitore logs e métricas em produção

## 🆘 Suporte

Para dúvidas técnicas ou problemas:
1. Verifique os logs dos containers
2. Consulte a documentação das APIs integradas
3. Abra uma issue neste repositório

---

**Desenvolvido com ❤️ para a comunidade de trading algorítmico**
