# 🚀 AlphaCopilot - Guia de Produção AWS

## Visão Geral da Arquitetura

```
GitHub → GitHub Actions → ECR → EKS → Production
   ↓
Tests → Build → Deploy → Monitor
```

## 🏗️ Infraestrutura de Produção

### 1. Configurações Obrigatórias na AWS

#### 1.1 ECR (Elastic Container Registry)
```bash
# Criar repositórios para as imagens
aws ecr create-repository --repository-name alphacopilot/api --region sa-east-1
aws ecr create-repository --repository-name alphacopilot/web --region sa-east-1
```

#### 1.2 Route 53 (DNS)
- Configurar zona hospedada para seu domínio
- Apontar nameservers do domínio para Route 53
- Criar registros A/CNAME para subdomínios

#### 1.3 ACM (Certificate Manager)
- Certificado SSL wildcard: `*.seudominio.com`
- Validação automática via Route 53

#### 1.4 IAM Roles e Políticas
- **EKS Service Role**
- **EKS Node Group Role** 
- **ALB Controller Role**
- **Secrets Manager Access Role**
- **ECR Access Role**
- **GitHub Actions Role** (OIDC)

### 2. Ambientes Separados

```
├── Development  (dev.seudominio.com)
├── Staging     (staging.seudominio.com)  
└── Production  (app.seudominio.com)
```

#### 2.1 Recursos por Ambiente
- **Dev**: db.t3.micro, cache.t4g.micro, 1 node
- **Staging**: db.t3.small, cache.t4g.small, 2 nodes  
- **Production**: db.t3.medium, cache.m6g.large, 3+ nodes

## 🔄 CI/CD Pipeline Automatizado

### Fluxo Completo:
1. **Push** para branch → Trigger CI
2. **Tests** → Linting, Unit Tests, Integration
3. **Build** → Docker images → Push ECR
4. **Deploy** → Update K8s manifests
5. **Verify** → Health checks, smoke tests
6. **Notify** → Slack/Email sobre status

### Estratégia de Branches:
- `main` → Production
- `staging` → Staging environment  
- `develop` → Development environment
- `feature/*` → Feature branches (testes apenas)

## 📊 Monitoramento e Logs

### CloudWatch Integration:
- **Container Insights** para EKS
- **Application Logs** centralizados
- **Custom Metrics** de negócio
- **Alarms** automatizados

### Ferramentas Adicionais:
- **Prometheus + Grafana** (opcional)
- **Jaeger** para tracing
- **Sentry** para error tracking

## 🔐 Segurança de Produção

### 1. Network Security:
- VPC privado com subnets isoladas
- NAT Gateway para saída de internet
- Security Groups restritivos
- WAF no ALB (opcional)

### 2. Secrets Management:
- AWS Secrets Manager para credenciais
- IRSA para acesso sem chaves
- Rotação automática de secrets
- Encryption at rest/transit

### 3. Compliance:
- Backup automático RDS
- Logs de auditoria
- Disaster recovery plan

## 🚀 Processo de Deploy

### Deploy Automatizado:
```yaml
# Exemplo de deploy seguro
1. Run tests ✅
2. Build images ✅  
3. Push to ECR ✅
4. Update manifests ✅
5. Rolling update ✅
6. Health check ✅
7. Rollback if fail ❌
```

### Deploy Manual (Emergency):
```bash
# Build e push manual
docker build -t $ECR_REPO/api:$TAG .
docker push $ECR_REPO/api:$TAG
kubectl set image deployment/api-deployment api=$ECR_REPO/api:$TAG -n alphacopilot
```

## 💰 Otimização de Custos

### 1. Auto Scaling:
- **Cluster Autoscaler** para nodes
- **HPA** para pods da aplicação
- **VPA** para otimização de recursos

### 2. Resource Management:
- **Spot Instances** para dev/staging
- **Reserved Instances** para produção
- **Scheduler** para workloads batch

### 3. Storage:
- **EBS GP3** otimizado
- **S3 Intelligent Tiering**
- **Lifecycle policies**

## 🎯 Checklist de Produção

### Antes do Go-Live:
- [ ] DNS configurado e propagado
- [ ] SSL/TLS funcionando
- [ ] Backup automatizado configurado
- [ ] Monitoramento ativo
- [ ] Alertas configurados
- [ ] Load testing realizado
- [ ] Security scan aprovado
- [ ] Disaster recovery testado

### Pós Go-Live:
- [ ] Monitoring dashboard ativo
- [ ] Alertas funcionando
- [ ] Logs sendo coletados
- [ ] Métricas de negócio ativas
- [ ] Incident response plan pronto

## 📞 Suporte e Manutenção

### Daily Operations:
- Verificar dashboards
- Revisar alertas
- Analisar logs de erro
- Monitorar custos

### Weekly Tasks:
- Security updates
- Performance review
- Capacity planning
- Backup verification

### Monthly Tasks:
- DR testing
- Security audit
- Cost optimization
- Dependencies update

## 🆘 Troubleshooting Produção

### Cenários Comuns:
1. **Pod não inicia** → Verificar secrets, resources, logs
2. **ALB 502/503** → Verificar target groups, health checks
3. **Banco lento** → Verificar connections, queries, recursos
4. **Redis issues** → Verificar memory, connections, failover

### Comandos de Debug:
```bash
# Verificar status geral
kubectl get all -n alphacopilot

# Logs detalhados
kubectl logs -f deployment/api-deployment -n alphacopilot --tail=100

# Describir problemas
kubectl describe pod <pod-name> -n alphacopilot

# Acessar container
kubectl exec -it <pod-name> -n alphacopilot -- /bin/bash
```
