#!/bin/bash

# Script para criar cluster EKS para o AlphaCopilot
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
CLUSTER_NAME="alphacopilot-eks"
REGION="sa-east-1"
NODE_TYPE="t3.large"
NODE_COUNT=2

echo "🚀 Criando cluster EKS: ${CLUSTER_NAME}"
echo "📍 Região: ${REGION}"
echo "🖥️  Tipo de instância: ${NODE_TYPE}"
echo "📊 Número de nós: ${NODE_COUNT}"
echo ""

# Verificar se eksctl está instalado
if ! command -v eksctl &> /dev/null; then
    echo "❌ eksctl não encontrado. Instale eksctl primeiro:"
    echo "   https://eksctl.io/installation/"
    exit 1
fi

# Verificar se AWS CLI está configurado
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI não configurado. Execute 'aws configure' primeiro."
    exit 1
fi

echo "✅ Pré-requisitos verificados. Iniciando criação do cluster..."
echo ""

# Criar cluster EKS
eksctl create cluster \
  --name ${CLUSTER_NAME} \
  --region ${REGION} \
  --nodes ${NODE_COUNT} \
  --node-type ${NODE_TYPE} \
  --with-oidc \
  --ssh-access \
  --ssh-public-key ~/.ssh/id_rsa.pub \
  --managed

echo ""
echo "✅ Cluster EKS criado com sucesso!"
echo ""
echo "📋 Próximos passos:"
echo "1. Configure kubectl: aws eks update-kubeconfig --region ${REGION} --name ${CLUSTER_NAME}"
echo "2. Verifique os nós: kubectl get nodes"
echo "3. Execute o próximo script: ./02-install-alb-controller.sh"
echo ""

# Configurar kubectl automaticamente
echo "🔧 Configurando kubectl..."
aws eks update-kubeconfig --region ${REGION} --name ${CLUSTER_NAME}

echo "✅ kubectl configurado!"
echo ""
echo "🎉 Cluster EKS está pronto para uso!"
