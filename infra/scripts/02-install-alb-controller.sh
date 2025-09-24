#!/bin/bash

# Script para instalar AWS Load Balancer Controller
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
CLUSTER_NAME="alphacopilot-eks"
REGION="sa-east-1"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "🔧 Instalando AWS Load Balancer Controller"
echo "📍 Região: ${REGION}"
echo "🏢 Account ID: ${ACCOUNT_ID}"
echo "🎯 Cluster: ${CLUSTER_NAME}"
echo ""

# Verificar se helm está instalado
if ! command -v helm &> /dev/null; then
    echo "❌ Helm não encontrado. Instale helm primeiro:"
    echo "   https://helm.sh/docs/intro/install/"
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

# 1. Criar IAM role para AWS Load Balancer Controller
echo "📋 Criando IAM role para AWS Load Balancer Controller..."

# Download da política IAM
curl -o iam_policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.7.2/docs/install/iam_policy.json

# Criar política IAM
aws iam create-policy \
    --policy-name AWSLoadBalancerControllerIAMPolicy \
    --policy-document file://iam_policy.json \
    --region ${REGION} || echo "Política já existe, continuando..."

# Criar service account com IRSA
eksctl create iamserviceaccount \
  --cluster=${CLUSTER_NAME} \
  --namespace=kube-system \
  --name=aws-load-balancer-controller \
  --role-name AmazonEKSLoadBalancerControllerRole \
  --attach-policy-arn=arn:aws:iam::${ACCOUNT_ID}:policy/AWSLoadBalancerControllerIAMPolicy \
  --approve \
  --region=${REGION} || echo "Service account já existe, continuando..."

echo "✅ IAM role criado com sucesso!"
echo ""

# 2. Adicionar repositório Helm do EKS
echo "📦 Adicionando repositório Helm do EKS..."
helm repo add eks https://aws.github.io/eks-charts
helm repo update

echo "✅ Repositório Helm adicionado!"
echo ""

# 3. Obter VPC ID do cluster
echo "🔍 Obtendo VPC ID do cluster..."
VPC_ID=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query "cluster.resourcesVpcConfig.vpcId" --output text)
echo "🌐 VPC ID: ${VPC_ID}"
echo ""

# 4. Instalar AWS Load Balancer Controller
echo "🚀 Instalando AWS Load Balancer Controller..."
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=${CLUSTER_NAME} \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set region=${REGION} \
  --set vpcId=${VPC_ID}

echo ""
echo "✅ AWS Load Balancer Controller instalado com sucesso!"
echo ""

# 5. Verificar instalação
echo "🔍 Verificando instalação..."
kubectl get deployment -n kube-system aws-load-balancer-controller

echo ""
echo "📋 Próximos passos:"
echo "1. Aguarde alguns minutos para o controller ficar pronto"
echo "2. Crie um certificado ACM para seu domínio no console AWS"
echo "3. Execute: ./03-create-rds.sh"
echo ""
echo "🎉 ALB Controller está pronto para uso!"

# Cleanup
rm -f iam_policy.json
