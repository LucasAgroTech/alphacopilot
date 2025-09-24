# AlphaCopilot - Guia Rápido de Configuração AWS

## 🚀 Setup Completo em 7 Passos

Execute os scripts na ordem para configurar toda a infraestrutura AWS:

### 1. Criar cluster EKS
```bash
cd infra/scripts
./01-create-eks-cluster.sh
```

### 2. Instalar ALB Controller
```bash
./02-install-alb-controller.sh
```

### 3. Criar RDS Postgres
```bash
./03-create-rds.sh
```

### 4. Criar ElastiCache Redis
```bash
./04-create-elasticache.sh
```

### 5. Configurar SES
```bash
export DOMAIN_NAME=seu-dominio.com
./05-configure-ses.sh
```

### 6. Configurar Secrets Manager
```bash
export OPENAI_API_KEY=sk-your-key-here
./06-setup-secrets.sh
```

### 7. Deploy da Aplicação
```bash
export ACM_CERTIFICATE_ARN=arn:aws:acm:sa-east-1:account:certificate/cert-id
./07-deploy-app.sh
```

## 📋 Pré-requisitos

- AWS CLI configurado
- eksctl instalado
- kubectl instalado
- helm instalado
- Domínio registrado (opcional)

## 🔧 Configurações Importantes

### Certificado SSL (ACM)
1. Acesse AWS ACM Console
2. Solicite certificado para seu domínio
3. Valide via DNS
4. Use o ARN no script de deploy

### Verificação SES
- Adicione registros DNS TXT para verificação
- Solicite saída do sandbox se necessário

### Variáveis de Ambiente
Copie `.env.example` para `.env` e configure:
- `DOMAIN_NAME`: seu domínio
- `OPENAI_API_KEY`: chave da OpenAI
- `ACM_CERTIFICATE_ARN`: ARN do certificado SSL

## 🎯 Resultado Final

Após executar todos os scripts:
- ✅ Cluster EKS funcionando
- ✅ ALB com SSL configurado  
- ✅ RDS Postgres privado
- ✅ ElastiCache Redis
- ✅ SES configurado
- ✅ Secrets Manager com IRSA
- ✅ Aplicação deployada

## 🔍 Comandos Úteis

```bash
# Verificar pods
kubectl get pods -n alphacopilot

# Ver logs
kubectl logs -f deployment/api-deployment -n alphacopilot

# Obter URL da aplicação
kubectl get ingress -n alphacopilot
```

## 🆘 Solução de Problemas

### ALB não provisiona
- Verificar security groups
- Verificar subnets públicas
- Verificar tags nas subnets

### Pods não iniciam
- Verificar secrets
- Verificar recursos (CPU/Memory)
- Verificar logs: `kubectl describe pod <pod-name>`

### Banco não conecta
- Verificar security groups
- Verificar subnets privadas
- Testar conectividade do pod
