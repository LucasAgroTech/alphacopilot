# Guia de Configuração da Infraestrutura AWS - AlphaCopilot

Este guia fornece instruções passo a passo para configurar a infraestrutura AWS necessária para o projeto AlphaCopilot.

## Pré-requisitos

- AWS CLI configurado com credenciais apropriadas
- kubectl instalado
- eksctl instalado  
- helm instalado
- Domínio registrado (opcional, mas recomendado para produção)

## 1. Cluster EKS

### 1.1 Criar o Cluster
```bash
./scripts/01-create-eks-cluster.sh
```

### 1.2 Configurar kubectl
```bash
aws eks update-kubeconfig --region sa-east-1 --name alphacopilot-eks
```

## 2. Ingress Controller (ALB)

### 2.1 Instalar AWS Load Balancer Controller
```bash
./scripts/02-install-alb-controller.sh
```

### 2.2 Configurar Certificate Manager (ACM)
- Acesse o console AWS ACM
- Solicite um certificado SSL para seu domínio (ex: app.seudominio.com)
- Valide via DNS (Route 53 facilita)
- Anote o ARN do certificado

## 3. Banco de Dados (RDS) e Cache (ElastiCache)

### 3.1 RDS Postgres
```bash
./scripts/03-create-rds.sh
```

### 3.2 ElastiCache Redis
```bash
./scripts/04-create-elasticache.sh
```

## 4. SES (Simple Email Service)

### 4.1 Verificar Domínio
```bash
./scripts/05-configure-ses.sh
```

## 5. Secrets Manager com IRSA

### 5.1 Configurar IRSA e Secrets
```bash
./scripts/06-setup-secrets.sh
```

## 6. Deploy da Aplicação

### 6.1 Deploy no Kubernetes
```bash
./scripts/07-deploy-app.sh
```

## Variáveis de Ambiente Necessárias

Copie `.env.example` para `.env` e preencha as variáveis:

- `AWS_REGION`: sa-east-1
- `CLUSTER_NAME`: alphacopilot-eks
- `DOMAIN_NAME`: seu-dominio.com
- `ACM_CERTIFICATE_ARN`: arn do certificado SSL
- `RDS_ENDPOINT`: endpoint do RDS
- `REDIS_HOST`: endpoint do ElastiCache
- `SES_SENDER_EMAIL`: email verificado no SES

## Comandos Úteis

### Verificar status do cluster
```bash
kubectl get nodes
kubectl get pods -A
```

### Ver logs da aplicação
```bash
kubectl logs -f deployment/api-deployment -n alphacopilot
kubectl logs -f deployment/web-deployment -n alphacopilot
```

### Acessar aplicação
```bash
kubectl get ingress -n alphacopilot
```
