#!/bin/bash

# Script para deploy da aplicação AlphaCopilot no EKS
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
CLUSTER_NAME="alphacopilot-eks"
REGION="sa-east-1"
NAMESPACE="alphacopilot"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "🚀 Deploy da aplicação AlphaCopilot"
echo "📍 Região: ${REGION}"
echo "🎯 Cluster: ${CLUSTER_NAME}"
echo "📦 Namespace: ${NAMESPACE}"
echo ""

# Verificar se kubectl está configurado
if ! kubectl get nodes &> /dev/null; then
    echo "❌ kubectl não configurado ou cluster inacessível."
    echo "   Execute: aws eks update-kubeconfig --region ${REGION} --name ${CLUSTER_NAME}"
    exit 1
fi

# Verificar se namespace existe
if ! kubectl get namespace ${NAMESPACE} &> /dev/null; then
    echo "❌ Namespace ${NAMESPACE} não existe."
    echo "   Execute: ./06-setup-secrets.sh primeiro"
    exit 1
fi

echo "✅ Pré-requisitos verificados."
echo ""

# 1. Aplicar namespace
echo "📦 Aplicando namespace..."
kubectl apply -f ../k8s/namespace.yaml

# 2. Aplicar secrets example (para desenvolvimento)
echo "🔐 Aplicando secrets para desenvolvimento..."
if [ -f "../k8s/secrets.yaml.example" ]; then
    # Criar uma versão real do secrets.yaml baseada no example
    cp ../k8s/secrets.yaml.example ../k8s/secrets.yaml
    
    # Se existem arquivos de info, usar esses valores
    if [ -f "rds-info.txt" ] && [ -f "redis-info.txt" ]; then
        echo "📖 Usando informações dos recursos AWS criados..."
        
        # Ler informações
        eval $(cat rds-info.txt)
        eval $(cat redis-info.txt)
        eval $(cat ses-info.txt 2>/dev/null || echo "")
        
        # Solicitar OPENAI_API_KEY se não definida
        if [ -z "${OPENAI_API_KEY}" ]; then
            read -s -p "Digite sua OpenAI API Key: " OPENAI_API_KEY
            echo ""
        fi
        
        # Atualizar secrets.yaml com valores reais (base64 encoded)
        DB_URL_B64=$(echo -n "${DB_CONNECTION_STRING}" | base64)
        REDIS_URL_B64=$(echo -n "${REDIS_URL}" | base64)
        OPENAI_KEY_B64=$(echo -n "${OPENAI_API_KEY}" | base64)
        SES_EMAIL_B64=$(echo -n "${SES_SENDER_EMAIL:-no-reply@exemplo.com}" | base64)
        
        # Substituir no arquivo secrets.yaml
        sed -i.bak "s/DATABASE_URL:.*/DATABASE_URL: ${DB_URL_B64}/" ../k8s/secrets.yaml
        sed -i.bak "s/REDIS_URL:.*/REDIS_URL: ${REDIS_URL_B64}/" ../k8s/secrets.yaml
        sed -i.bak "s/OPENAI_API_KEY:.*/OPENAI_API_KEY: ${OPENAI_KEY_B64}/" ../k8s/secrets.yaml
        sed -i.bak "s/SES_SENDER_EMAIL:.*/SES_SENDER_EMAIL: ${SES_EMAIL_B64}/" ../k8s/secrets.yaml
        
        rm ../k8s/secrets.yaml.bak
    fi
    
    kubectl apply -f ../k8s/secrets.yaml
    echo "✅ Secrets aplicados!"
else
    echo "⚠️  Arquivo secrets.yaml.example não encontrado"
fi

echo ""

# 3. Aplicar deployments
echo "🚀 Aplicando deployments..."
kubectl apply -f ../k8s/api-deployment.yaml
kubectl apply -f ../k8s/web-deployment.yaml
echo "✅ Deployments aplicados!"
echo ""

# 4. Aplicar services
echo "🔗 Aplicando services..."
kubectl apply -f ../k8s/api-service.yaml
kubectl apply -f ../k8s/web-service.yaml
echo "✅ Services aplicados!"
echo ""

# 5. Aplicar ingress
echo "🌐 Aplicando ingress..."

# Verificar se ACM certificate ARN está definido
if [ -z "${ACM_CERTIFICATE_ARN}" ]; then
    echo "⚠️  ACM_CERTIFICATE_ARN não definido."
    echo "   Para HTTPS, crie um certificado no ACM e defina:"
    echo "   export ACM_CERTIFICATE_ARN=arn:aws:acm:${REGION}:${ACCOUNT_ID}:certificate/your-cert-id"
    echo ""
    echo "   Aplicando ingress sem HTTPS por enquanto..."
else
    # Atualizar ingress.yaml com o ARN do certificado
    sed -i.bak "s|alb.ingress.kubernetes.io/certificate-arn:.*|alb.ingress.kubernetes.io/certificate-arn: ${ACM_CERTIFICATE_ARN}|" ../k8s/ingress.yaml
    rm ../k8s/ingress.yaml.bak
fi

kubectl apply -f ../k8s/ingress.yaml
echo "✅ Ingress aplicado!"
echo ""

# 6. Aguardar deployments ficarem prontos
echo "⏳ Aguardando deployments ficarem prontos..."
kubectl wait --for=condition=available --timeout=300s deployment/api-deployment -n ${NAMESPACE}
kubectl wait --for=condition=available --timeout=300s deployment/web-deployment -n ${NAMESPACE}
echo "✅ Deployments estão prontos!"
echo ""

# 7. Verificar status
echo "🔍 Verificando status da aplicação..."
echo ""
echo "📊 Pods:"
kubectl get pods -n ${NAMESPACE}
echo ""
echo "🔗 Services:"
kubectl get services -n ${NAMESPACE}
echo ""
echo "🌐 Ingress:"
kubectl get ingress -n ${NAMESPACE}

# Obter URL do ALB
ALB_URL=$(kubectl get ingress alphacopilot-ingress -n ${NAMESPACE} -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Aguardando...")

echo ""
echo "✅ Deploy concluído com sucesso!"
echo ""
echo "📋 Informações importantes:"
echo "🌐 URL do Load Balancer: ${ALB_URL}"
echo "📦 Namespace: ${NAMESPACE}"
echo ""
echo "🔍 Comandos úteis:"
echo "   kubectl get pods -n ${NAMESPACE}"
echo "   kubectl logs -f deployment/api-deployment -n ${NAMESPACE}"
echo "   kubectl logs -f deployment/web-deployment -n ${NAMESPACE}"
echo ""

if [ "${ALB_URL}" != "Aguardando..." ]; then
    echo "🎉 Aplicação disponível em: http://${ALB_URL}"
    if [ ! -z "${ACM_CERTIFICATE_ARN}" ]; then
        echo "🔒 HTTPS: https://${ALB_URL}"
    fi
else
    echo "⏳ ALB ainda sendo provisionado. Execute novamente em alguns minutos:"
    echo "   kubectl get ingress -n ${NAMESPACE}"
fi

echo ""
echo "📋 Para acessar logs em tempo real:"
echo "   kubectl logs -f deployment/api-deployment -n ${NAMESPACE}"
echo "   kubectl logs -f deployment/web-deployment -n ${NAMESPACE}"
