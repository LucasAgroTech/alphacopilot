# 🚀 Deploy para Produção - AlphaCopilot

## Checklist Completo de Produção

### 📋 Pré-Deploy (Obrigatório)

#### 1. Configurar AWS
- [ ] **Conta AWS configurada** com billing alerts
- [ ] **Route 53** - Domínio configurado e validado
- [ ] **ACM Certificate** - SSL wildcard válido
- [ ] **IAM Roles** - Políticas de segurança configuradas

#### 2. Configurar GitHub
- [ ] **Repository secrets** configurados
- [ ] **Environments** criados (dev/staging/prod)
- [ ] **Branch protection** ativado para main
- [ ] **Required reviews** configurado

#### 3. Configurar Infraestrutura
```bash
# Via Terraform (Recomendado)
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Editar terraform.tfvars com suas configurações
terraform init
terraform plan
terraform apply

# Via Scripts (Alternativo)
cd infra/scripts
./01-create-eks-cluster.sh
./02-install-alb-controller.sh
./03-create-rds.sh
./04-create-elasticache.sh
./05-configure-ses.sh
./06-setup-secrets.sh
./08-setup-ecr.sh
./09-setup-github-actions.sh
```

### 🔧 Configurações AWS Obrigatórias

#### 1. Route 53 - DNS
```bash
# Criar hosted zone
aws route53 create-hosted-zone \
  --name seudominio.com \
  --caller-reference $(date +%s)

# Configurar nameservers no registrar do domínio
```

#### 2. ACM - Certificado SSL
```bash
# Solicitar certificado wildcard
aws acm request-certificate \
  --domain-name "*.seudominio.com" \
  --domain-name "seudominio.com" \
  --validation-method DNS \
  --region sa-east-1
```

#### 3. SES - Email
```bash
# Verificar domínio
aws ses verify-domain-identity --domain seudominio.com

# Solicitar saída do sandbox
# Via console: https://console.aws.amazon.com/ses/
```

#### 4. Secrets Manager
```json
{
  "DATABASE_URL": "postgresql://user:pass@host:5432/db",
  "REDIS_URL": "redis://host:6379",
  "OPENAI_API_KEY": "sk-...",
  "BINANCE_API_KEY": "...",
  "BINANCE_SECRET_KEY": "...",
  "JWT_SECRET": "...",
  "SES_SENDER_EMAIL": "no-reply@seudominio.com"
}
```

### 🔐 GitHub Secrets Obrigatórios

Configure no GitHub: `Settings > Secrets and variables > Actions`

```
AWS_ACCOUNT_ID=123456789012
AWS_ROLE_ARN=arn:aws:iam::123456789012:role/AlphaCopilotGitHubActionsRole
AWS_REGION=sa-east-1
SLACK_WEBHOOK=https://hooks.slack.com/services/... (opcional)
```

### 🌍 Ambientes de Deploy

#### Development (`develop` branch)
- **URL**: dev.seudominio.com
- **Recursos**: Mínimos (t3.micro, 1 replica)
- **Deploy**: Automático em push

#### Staging (`staging` branch)
- **URL**: staging.seudominio.com  
- **Recursos**: Médios (t3.small, 2 replicas)
- **Deploy**: Automático + testes integração

#### Production (`main` branch)
- **URL**: app.seudominio.com
- **Recursos**: Otimizados (t3.large+, 3+ replicas)
- **Deploy**: Automático + aprovação manual

### 🔄 Processo de Deploy

#### 1. Feature Development
```bash
git checkout -b feature/nova-funcionalidade
# Desenvolver feature
git push origin feature/nova-funcionalidade
# Criar Pull Request para develop
```

#### 2. Deploy Development
```bash
git checkout develop
git merge feature/nova-funcionalidade
git push origin develop
# CI/CD deploya automaticamente em dev
```

#### 3. Promote to Staging
```bash
git checkout staging
git merge develop
git push origin staging
# CI/CD deploya automaticamente em staging
```

#### 4. Deploy Production
```bash
git checkout main
git merge staging
git push origin main
# CI/CD deploya com aprovação manual
```

### 🚀 Deploy Manual (Emergência)

#### Via GitHub Actions
1. Acesse: `Actions > Manual Deploy`
2. Selecione ambiente
3. Especifique tag da imagem (opcional)
4. Execute

#### Via Kubectl
```bash
# Configurar kubectl
aws eks update-kubeconfig --name alphacopilot-eks --region sa-east-1

# Deploy específico
kubectl set image deployment/api-deployment \
  api=123456789012.dkr.ecr.sa-east-1.amazonaws.com/alphacopilot/api:latest \
  -n alphacopilot

# Verificar status
kubectl rollout status deployment/api-deployment -n alphacopilot
```

### 📊 Monitoramento Pós-Deploy

#### 1. Health Checks
```bash
# API Health
curl https://app.seudominio.com/api/health

# Web Health  
curl https://app.seudominio.com/

# Metrics
curl https://app.seudominio.com/api/metrics
```

#### 2. Logs em Tempo Real
```bash
# API Logs
kubectl logs -f deployment/api-deployment -n alphacopilot

# Web Logs
kubectl logs -f deployment/web-deployment -n alphacopilot

# Ingress Logs (CloudWatch)
# Console AWS > CloudWatch > Log Groups > /aws/applicationloadbalancer
```

#### 3. Dashboards
- **CloudWatch**: Métricas de infraestrutura
- **Container Insights**: Métricas de containers
- **Application Logs**: Logs centralizados

### 🆘 Rollback de Emergência

#### Via GitHub Actions
```bash
# Manual Deploy com rollback=true
```

#### Via Kubectl
```bash
# Rollback deployment
kubectl rollout undo deployment/api-deployment -n alphacopilot
kubectl rollout undo deployment/web-deployment -n alphacopilot

# Verificar status
kubectl rollout status deployment/api-deployment -n alphacopilot
```

#### Via ECR
```bash
# Deploy versão anterior
kubectl set image deployment/api-deployment \
  api=123456789012.dkr.ecr.sa-east-1.amazonaws.com/alphacopilot/api:v1.0.0 \
  -n alphacopilot
```

### 🔧 Troubleshooting Produção

#### Pods não iniciam
```bash
kubectl describe pod <pod-name> -n alphacopilot
kubectl logs <pod-name> -n alphacopilot
```

#### ALB 502/503 errors
```bash
kubectl get pods -n alphacopilot
kubectl describe ingress alphacopilot-ingress -n alphacopilot
```

#### Banco de dados inacessível
```bash
# Testar conectividade
kubectl run debug --image=postgres:16 --rm -it -- \
  psql postgresql://user:pass@host:5432/db
```

#### Redis inacessível
```bash
# Testar conectividade
kubectl run debug --image=redis:7-alpine --rm -it -- \
  redis-cli -h host -p 6379 ping
```

### 🎯 Otimização Pós-Deploy

#### 1. Performance
- Configurar HPA (Horizontal Pod Autoscaler)
- Ajustar resource requests/limits
- Implementar caching strategies

#### 2. Custos
- Revisar instance types
- Configurar Spot instances para dev/staging
- Implementar scheduled scaling

#### 3. Segurança
- Configurar WAF
- Implementar security scanning
- Revisar IAM permissions

### 📈 Métricas de Sucesso

- ✅ **Uptime > 99.9%**
- ✅ **Response time < 200ms**
- ✅ **Zero failed deployments**
- ✅ **Logs centralizados funcionando**
- ✅ **Alertas configurados**
- ✅ **Backup automático ativo**

### 🎉 Go-Live Checklist

- [ ] Todos os health checks passando
- [ ] SSL funcionando corretamente
- [ ] DNS resolvendo para produção
- [ ] Monitoring ativo
- [ ] Alertas configurados
- [ ] Backup verificado
- [ ] Equipe notificada
- [ ] Documentação atualizada
