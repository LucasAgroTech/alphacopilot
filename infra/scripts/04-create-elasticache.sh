#!/bin/bash

# Script para criar ElastiCache Redis para o AlphaCopilot
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
CLUSTER_NAME="alphacopilot-eks"
REGION="sa-east-1"
CACHE_CLUSTER_ID="alphacopilot-redis"
NODE_TYPE="cache.t4g.micro"
NUM_CACHE_NODES=1

echo "🚀 Criando ElastiCache Redis para AlphaCopilot"
echo "📍 Região: ${REGION}"
echo "🏷️  Cluster ID: ${CACHE_CLUSTER_ID}"
echo "📊 Tipo de nó: ${NODE_TYPE}"
echo "🔢 Número de nós: ${NUM_CACHE_NODES}"
echo ""

# Verificar se AWS CLI está configurado
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI não configurado. Execute 'aws configure' primeiro."
    exit 1
fi

# Obter VPC ID e subnets do cluster EKS
echo "🔍 Obtendo informações do cluster EKS..."
VPC_ID=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query "cluster.resourcesVpcConfig.vpcId" --output text)
SUBNET_IDS=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query "cluster.resourcesVpcConfig.subnetIds" --output text)

echo "🌐 VPC ID: ${VPC_ID}"
echo "🔗 Subnets: ${SUBNET_IDS}"
echo ""

# Criar Cache Subnet Group
echo "📋 Criando Cache Subnet Group..."
aws elasticache create-cache-subnet-group \
    --cache-subnet-group-name alphacopilot-cache-subnet-group \
    --cache-subnet-group-description "Subnet group for AlphaCopilot ElastiCache" \
    --subnet-ids ${SUBNET_IDS} \
    --region ${REGION} || echo "Cache subnet group já existe, continuando..."

echo "✅ Cache Subnet Group criado!"
echo ""

# Criar Security Group para ElastiCache
echo "🔒 Criando Security Group para ElastiCache..."
CACHE_SG_ID=$(aws ec2 create-security-group \
    --group-name alphacopilot-cache-sg \
    --description "Security group for AlphaCopilot ElastiCache" \
    --vpc-id ${VPC_ID} \
    --region ${REGION} \
    --query 'GroupId' \
    --output text 2>/dev/null || \
    aws ec2 describe-security-groups \
        --filters "Name=group-name,Values=alphacopilot-cache-sg" "Name=vpc-id,Values=${VPC_ID}" \
        --region ${REGION} \
        --query 'SecurityGroups[0].GroupId' \
        --output text)

echo "🛡️  Security Group ID: ${CACHE_SG_ID}"

# Permitir acesso do EKS ao Redis (porta 6379)
EKS_SG_ID=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query "cluster.resourcesVpcConfig.clusterSecurityGroupId" --output text)
aws ec2 authorize-security-group-ingress \
    --group-id ${CACHE_SG_ID} \
    --protocol tcp \
    --port 6379 \
    --source-group ${EKS_SG_ID} \
    --region ${REGION} 2>/dev/null || echo "Regra já existe, continuando..."

echo "✅ Security Group configurado!"
echo ""

# Criar ElastiCache cluster
echo "🚀 Criando cluster ElastiCache Redis..."
aws elasticache create-cache-cluster \
    --cache-cluster-id ${CACHE_CLUSTER_ID} \
    --cache-node-type ${NODE_TYPE} \
    --engine redis \
    --engine-version 7.0 \
    --num-cache-nodes ${NUM_CACHE_NODES} \
    --cache-parameter-group-name default.redis7 \
    --cache-subnet-group-name alphacopilot-cache-subnet-group \
    --security-group-ids ${CACHE_SG_ID} \
    --region ${REGION}

echo ""
echo "⏳ Aguardando ElastiCache ficar disponível (isso pode levar alguns minutos)..."
aws elasticache wait cache-cluster-available --cache-cluster-id ${CACHE_CLUSTER_ID} --region ${REGION}

# Obter endpoint do Redis
REDIS_ENDPOINT=$(aws elasticache describe-cache-clusters \
    --cache-cluster-id ${CACHE_CLUSTER_ID} \
    --show-cache-node-info \
    --region ${REGION} \
    --query 'CacheClusters[0].CacheNodes[0].Endpoint.Address' \
    --output text)

REDIS_PORT=$(aws elasticache describe-cache-clusters \
    --cache-cluster-id ${CACHE_CLUSTER_ID} \
    --show-cache-node-info \
    --region ${REGION} \
    --query 'CacheClusters[0].CacheNodes[0].Endpoint.Port' \
    --output text)

echo ""
echo "✅ ElastiCache Redis criado com sucesso!"
echo ""
echo "📋 Informações do Redis:"
echo "🌐 Endpoint: ${REDIS_ENDPOINT}"
echo "🔌 Porta: ${REDIS_PORT}"
echo ""
echo "🔗 Redis URL:"
echo "redis://${REDIS_ENDPOINT}:${REDIS_PORT}"
echo ""
echo "📋 Próximos passos:"
echo "1. Execute: ./05-configure-ses.sh"
echo "2. Adicione as credenciais no Secrets Manager"
echo ""

# Salvar informações em arquivo
cat > redis-info.txt << EOF
REDIS_HOST=${REDIS_ENDPOINT}
REDIS_PORT=${REDIS_PORT}
REDIS_URL=redis://${REDIS_ENDPOINT}:${REDIS_PORT}
EOF

echo "💾 Informações salvas em: redis-info.txt"
