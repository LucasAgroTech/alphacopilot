#!/bin/bash

# Script para configurar IRSA e Secrets Manager para o AlphaCopilot
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
CLUSTER_NAME="alphacopilot-eks"
REGION="sa-east-1"
NAMESPACE="alphacopilot"
SERVICE_ACCOUNT="alphacopilot-api-sa"
SECRET_NAME="alphacopilot/app/secrets"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "🔐 Configurando IRSA e Secrets Manager"
echo "📍 Região: ${REGION}"
echo "🏢 Account ID: ${ACCOUNT_ID}"
echo "🎯 Cluster: ${CLUSTER_NAME}"
echo "📦 Namespace: ${NAMESPACE}"
echo "👤 Service Account: ${SERVICE_ACCOUNT}"
echo ""

# Verificar se AWS CLI está configurado
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI não configurado. Execute 'aws configure' primeiro."
    exit 1
fi

# Verificar se kubectl está configurado
if ! kubectl get nodes &> /dev/null; then
    echo "❌ kubectl não configurado ou cluster inacessível."
    echo "   Execute: aws eks update-kubeconfig --region ${REGION} --name ${CLUSTER_NAME}"
    exit 1
fi

echo "✅ Pré-requisitos verificados."
echo ""

# 1. Criar namespace se não existir
echo "📦 Criando namespace ${NAMESPACE}..."
kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
echo "✅ Namespace criado/verificado!"
echo ""

# 2. Criar IAM policy para Secrets Manager
echo "📋 Criando IAM policy para Secrets Manager..."

POLICY_JSON='{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "secretsmanager:GetSecretValue",
                "secretsmanager:DescribeSecret"
            ],
            "Resource": "arn:aws:secretsmanager:'${REGION}':'${ACCOUNT_ID}':secret:alphacopilot/*"
        }
    ]
}'

echo "${POLICY_JSON}" > secrets-policy.json

aws iam create-policy \
    --policy-name AlphaCopilotSecretsPolicy \
    --policy-document file://secrets-policy.json \
    --region ${REGION} || echo "Política já existe, continuando..."

echo "✅ IAM policy criado!"
echo ""

# 3. Criar service account com IRSA
echo "👤 Criando service account com IRSA..."
eksctl create iamserviceaccount \
    --cluster=${CLUSTER_NAME} \
    --namespace=${NAMESPACE} \
    --name=${SERVICE_ACCOUNT} \
    --role-name AlphaCopilotSecretsRole \
    --attach-policy-arn=arn:aws:iam::${ACCOUNT_ID}:policy/AlphaCopilotSecretsPolicy \
    --approve \
    --region=${REGION} || echo "Service account já existe, continuando..."

echo "✅ Service account com IRSA criado!"
echo ""

# 4. Ler informações salvas pelos scripts anteriores
echo "📖 Lendo informações dos recursos criados..."

RDS_INFO=""
REDIS_INFO=""

if [ -f "rds-info.txt" ]; then
    RDS_INFO=$(cat rds-info.txt)
    echo "✅ Informações RDS encontradas"
else
    echo "⚠️  Arquivo rds-info.txt não encontrado. Execute ./03-create-rds.sh primeiro"
fi

if [ -f "redis-info.txt" ]; then
    REDIS_INFO=$(cat redis-info.txt)
    echo "✅ Informações Redis encontradas"
else
    echo "⚠️  Arquivo redis-info.txt não encontrado. Execute ./04-create-elasticache.sh primeiro"
fi

if [ -f "ses-info.txt" ]; then
    SES_INFO=$(cat ses-info.txt)
    echo "✅ Informações SES encontradas"
else
    echo "⚠️  Arquivo ses-info.txt não encontrado. Execute ./05-configure-ses.sh primeiro"
fi

echo ""

# 5. Criar secret no Secrets Manager
echo "🔐 Criando secret no Secrets Manager..."

# Solicitar OPENAI_API_KEY se não fornecida
if [ -z "${OPENAI_API_KEY}" ]; then
    echo "⚠️  OPENAI_API_KEY não encontrada."
    read -s -p "Digite sua OpenAI API Key: " OPENAI_API_KEY
    echo ""
fi

# Construir JSON do secret
SECRET_JSON='{
  "OPENAI_API_KEY": "'${OPENAI_API_KEY}'"'

# Adicionar informações do RDS se disponíveis
if [ ! -z "${RDS_INFO}" ]; then
    eval ${RDS_INFO}
    SECRET_JSON="${SECRET_JSON},
  \"DATABASE_URL\": \"${DB_CONNECTION_STRING}\",
  \"DB_HOST\": \"${RDS_ENDPOINT}\",
  \"DB_NAME\": \"${DB_NAME}\",
  \"DB_USER\": \"${DB_USERNAME}\",
  \"DB_PASSWORD\": \"${DB_PASSWORD}\""
fi

# Adicionar informações do Redis se disponíveis
if [ ! -z "${REDIS_INFO}" ]; then
    eval ${REDIS_INFO}
    SECRET_JSON="${SECRET_JSON},
  \"REDIS_URL\": \"${REDIS_URL}\",
  \"REDIS_HOST\": \"${REDIS_HOST}\",
  \"REDIS_PORT\": \"${REDIS_PORT}\""
fi

# Adicionar informações do SES se disponíveis
if [ ! -z "${SES_INFO}" ]; then
    eval ${SES_INFO}
    SECRET_JSON="${SECRET_JSON},
  \"AWS_REGION\": \"${AWS_REGION}\",
  \"SES_SENDER_EMAIL\": \"${SES_SENDER_EMAIL}\",
  \"SES_CONFIGURATION_SET\": \"${SES_CONFIGURATION_SET}\""
fi

SECRET_JSON="${SECRET_JSON}
}"

echo "${SECRET_JSON}" > secret-values.json

# Criar o secret
aws secretsmanager create-secret \
    --name ${SECRET_NAME} \
    --description "AlphaCopilot application secrets" \
    --secret-string file://secret-values.json \
    --region ${REGION} || \
aws secretsmanager update-secret \
    --secret-id ${SECRET_NAME} \
    --secret-string file://secret-values.json \
    --region ${REGION}

echo "✅ Secret criado/atualizado no Secrets Manager!"
echo ""

# 6. Criar ConfigMap com informações não sensíveis
echo "🗺️  Criando ConfigMap..."
kubectl create configmap alphacopilot-config \
    --from-literal=AWS_REGION=${REGION} \
    --from-literal=SECRET_NAME=${SECRET_NAME} \
    --namespace=${NAMESPACE} \
    --dry-run=client -o yaml | kubectl apply -f -

echo "✅ ConfigMap criado!"
echo ""

echo "✅ IRSA e Secrets Manager configurados com sucesso!"
echo ""
echo "📋 Informações importantes:"
echo "🔐 Secret ARN: arn:aws:secretsmanager:${REGION}:${ACCOUNT_ID}:secret:${SECRET_NAME}"
echo "👤 Service Account: ${SERVICE_ACCOUNT}"
echo "📦 Namespace: ${NAMESPACE}"
echo ""
echo "📋 Próximos passos:"
echo "1. Execute: ./07-deploy-app.sh"
echo "2. Verifique se os pods conseguem acessar os secrets"
echo ""

# Cleanup
rm -f secrets-policy.json secret-values.json

echo "🔍 Para testar o acesso aos secrets:"
echo "kubectl run test-pod --image=amazon/aws-cli --restart=Never -n ${NAMESPACE} --serviceaccount=${SERVICE_ACCOUNT} -- aws secretsmanager get-secret-value --secret-id ${SECRET_NAME} --region ${REGION}"
