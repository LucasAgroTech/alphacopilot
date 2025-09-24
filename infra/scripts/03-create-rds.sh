#!/bin/bash

# Script para criar RDS Postgres para o AlphaCopilot
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
CLUSTER_NAME="alphacopilot-eks"
REGION="sa-east-1"
DB_INSTANCE_IDENTIFIER="alphacopilot-postgres"
DB_NAME="alphacopilot"
DB_USERNAME="postgres"
DB_PASSWORD="${DB_PASSWORD:-$(openssl rand -base64 32)}"
DB_INSTANCE_CLASS="db.t3.micro"
ALLOCATED_STORAGE=20

echo "🗄️  Criando RDS Postgres para AlphaCopilot"
echo "📍 Região: ${REGION}"
echo "🏷️  Identificador: ${DB_INSTANCE_IDENTIFIER}"
echo "📊 Classe: ${DB_INSTANCE_CLASS}"
echo "💾 Storage: ${ALLOCATED_STORAGE}GB"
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

# Criar DB Subnet Group
echo "📋 Criando DB Subnet Group..."
aws rds create-db-subnet-group \
    --db-subnet-group-name alphacopilot-db-subnet-group \
    --db-subnet-group-description "Subnet group for AlphaCopilot RDS" \
    --subnet-ids ${SUBNET_IDS} \
    --region ${REGION} || echo "Subnet group já existe, continuando..."

echo "✅ DB Subnet Group criado!"
echo ""

# Criar Security Group para RDS
echo "🔒 Criando Security Group para RDS..."
SG_ID=$(aws ec2 create-security-group \
    --group-name alphacopilot-rds-sg \
    --description "Security group for AlphaCopilot RDS" \
    --vpc-id ${VPC_ID} \
    --region ${REGION} \
    --query 'GroupId' \
    --output text 2>/dev/null || \
    aws ec2 describe-security-groups \
        --filters "Name=group-name,Values=alphacopilot-rds-sg" "Name=vpc-id,Values=${VPC_ID}" \
        --region ${REGION} \
        --query 'SecurityGroups[0].GroupId' \
        --output text)

echo "🛡️  Security Group ID: ${SG_ID}"

# Permitir acesso do EKS ao RDS (porta 5432)
EKS_SG_ID=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query "cluster.resourcesVpcConfig.clusterSecurityGroupId" --output text)
aws ec2 authorize-security-group-ingress \
    --group-id ${SG_ID} \
    --protocol tcp \
    --port 5432 \
    --source-group ${EKS_SG_ID} \
    --region ${REGION} 2>/dev/null || echo "Regra já existe, continuando..."

echo "✅ Security Group configurado!"
echo ""

# Criar RDS instance
echo "🚀 Criando instância RDS Postgres..."
aws rds create-db-instance \
    --db-instance-identifier ${DB_INSTANCE_IDENTIFIER} \
    --db-instance-class ${DB_INSTANCE_CLASS} \
    --engine postgres \
    --engine-version 16.3 \
    --master-username ${DB_USERNAME} \
    --master-user-password ${DB_PASSWORD} \
    --allocated-storage ${ALLOCATED_STORAGE} \
    --db-name ${DB_NAME} \
    --vpc-security-group-ids ${SG_ID} \
    --db-subnet-group-name alphacopilot-db-subnet-group \
    --backup-retention-period 7 \
    --storage-encrypted \
    --no-multi-az \
    --no-publicly-accessible \
    --region ${REGION}

echo ""
echo "⏳ Aguardando RDS ficar disponível (isso pode levar alguns minutos)..."
aws rds wait db-instance-available --db-instance-identifier ${DB_INSTANCE_IDENTIFIER} --region ${REGION}

# Obter endpoint do RDS
RDS_ENDPOINT=$(aws rds describe-db-instances \
    --db-instance-identifier ${DB_INSTANCE_IDENTIFIER} \
    --region ${REGION} \
    --query 'DBInstances[0].Endpoint.Address' \
    --output text)

echo ""
echo "✅ RDS Postgres criado com sucesso!"
echo ""
echo "📋 Informações da base de dados:"
echo "🌐 Endpoint: ${RDS_ENDPOINT}"
echo "🏷️  Nome: ${DB_NAME}"
echo "👤 Usuário: ${DB_USERNAME}"
echo "🔑 Senha: ${DB_PASSWORD}"
echo ""
echo "🔗 Connection String:"
echo "postgresql://${DB_USERNAME}:${DB_PASSWORD}@${RDS_ENDPOINT}:5432/${DB_NAME}"
echo ""
echo "⚠️  IMPORTANTE: Salve essas credenciais em local seguro!"
echo ""
echo "📋 Próximos passos:"
echo "1. Execute: ./04-create-elasticache.sh"
echo "2. Adicione as credenciais no Secrets Manager"
echo ""

# Salvar informações em arquivo
cat > rds-info.txt << EOF
RDS_ENDPOINT=${RDS_ENDPOINT}
DB_NAME=${DB_NAME}
DB_USERNAME=${DB_USERNAME}
DB_PASSWORD=${DB_PASSWORD}
DB_CONNECTION_STRING=postgresql://${DB_USERNAME}:${DB_PASSWORD}@${RDS_ENDPOINT}:5432/${DB_NAME}
EOF

echo "💾 Informações salvas em: rds-info.txt"
