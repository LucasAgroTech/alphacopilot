#!/bin/bash

# Script para configurar ECR (Elastic Container Registry)
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
REGION="sa-east-1"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
API_REPO="alphacopilot/api"
WEB_REPO="alphacopilot/web"

echo "📦 Configurando ECR para AlphaCopilot"
echo "📍 Região: ${REGION}"
echo "🏢 Account ID: ${ACCOUNT_ID}"
echo ""

# Verificar se AWS CLI está configurado
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI não configurado. Execute 'aws configure' primeiro."
    exit 1
fi

# 1. Criar repositórios ECR
echo "🏗️  Criando repositórios ECR..."

# API Repository
aws ecr create-repository \
    --repository-name ${API_REPO} \
    --region ${REGION} \
    --image-scanning-configuration scanOnPush=true \
    --encryption-configuration encryptionType=AES256 || echo "Repositório API já existe"

# Web Repository  
aws ecr create-repository \
    --repository-name ${WEB_REPO} \
    --region ${REGION} \
    --image-scanning-configuration scanOnPush=true \
    --encryption-configuration encryptionType=AES256 || echo "Repositório Web já existe"

echo "✅ Repositórios ECR criados!"
echo ""

# 2. Configurar políticas de lifecycle
echo "🔄 Configurando políticas de lifecycle..."

# Política para manter apenas 10 imagens mais recentes
LIFECYCLE_POLICY='{
    "rules": [
        {
            "rulePriority": 1,
            "description": "Keep last 10 images",
            "selection": {
                "tagStatus": "any",
                "countType": "imageCountMoreThan",
                "countNumber": 10
            },
            "action": {
                "type": "expire"
            }
        }
    ]
}'

# Aplicar política ao repositório API
aws ecr put-lifecycle-policy \
    --repository-name ${API_REPO} \
    --lifecycle-policy-text "${LIFECYCLE_POLICY}" \
    --region ${REGION}

# Aplicar política ao repositório Web
aws ecr put-lifecycle-policy \
    --repository-name ${WEB_REPO} \
    --lifecycle-policy-text "${LIFECYCLE_POLICY}" \
    --region ${REGION}

echo "✅ Políticas de lifecycle configuradas!"
echo ""

# 3. Obter URLs dos repositórios
API_REPO_URI="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com/${API_REPO}"
WEB_REPO_URI="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com/${WEB_REPO}"

echo "📋 Informações dos Repositórios:"
echo "🔗 API Repository URI: ${API_REPO_URI}"
echo "🔗 Web Repository URI: ${WEB_REPO_URI}"
echo ""

# 4. Testar autenticação Docker
echo "🔐 Testando autenticação Docker com ECR..."
aws ecr get-login-password --region ${REGION} | docker login --username AWS --password-stdin ${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com

if [ $? -eq 0 ]; then
    echo "✅ Autenticação Docker com ECR bem-sucedida!"
else
    echo "❌ Falha na autenticação Docker. Verifique se Docker está rodando."
fi
echo ""

# 5. Criar política IAM para GitHub Actions
echo "📋 Criando política IAM para GitHub Actions..."

GITHUB_ACTIONS_POLICY='{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ecr:BatchCheckLayerAvailability",
                "ecr:GetDownloadUrlForLayer",
                "ecr:BatchGetImage",
                "ecr:GetAuthorizationToken"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "ecr:InitiateLayerUpload",
                "ecr:UploadLayerPart",
                "ecr:CompleteLayerUpload",
                "ecr:PutImage"
            ],
            "Resource": [
                "arn:aws:ecr:'${REGION}':'${ACCOUNT_ID}':repository/'${API_REPO}'",
                "arn:aws:ecr:'${REGION}':'${ACCOUNT_ID}':repository/'${WEB_REPO}'"
            ]
        },
        {
            "Effect": "Allow",
            "Action": [
                "eks:DescribeCluster",
                "eks:ListClusters"
            ],
            "Resource": "*"
        }
    ]
}'

echo "${GITHUB_ACTIONS_POLICY}" > github-actions-ecr-policy.json

aws iam create-policy \
    --policy-name AlphaCopilotGitHubActionsECRPolicy \
    --policy-document file://github-actions-ecr-policy.json \
    --region ${REGION} || echo "Política já existe, atualizando..."

# Se a política já existe, vamos atualizá-la
POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/AlphaCopilotGitHubActionsECRPolicy"
aws iam create-policy-version \
    --policy-arn ${POLICY_ARN} \
    --policy-document file://github-actions-ecr-policy.json \
    --set-as-default 2>/dev/null || echo "Política configurada"

echo "✅ Política IAM criada!"
echo ""

# 6. Comandos úteis para desenvolvimento
echo "🛠️  Comandos úteis para desenvolvimento:"
echo ""
echo "# Login no ECR:"
echo "aws ecr get-login-password --region ${REGION} | docker login --username AWS --password-stdin ${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
echo ""
echo "# Build e push da API:"
echo "docker build -t ${API_REPO} ./api"
echo "docker tag ${API_REPO}:latest ${API_REPO_URI}:latest"
echo "docker push ${API_REPO_URI}:latest"
echo ""
echo "# Build e push da Web:"
echo "docker build -t ${WEB_REPO} ./web"  
echo "docker tag ${WEB_REPO}:latest ${WEB_REPO_URI}:latest"
echo "docker push ${WEB_REPO_URI}:latest"
echo ""

# 7. Salvar informações
cat > ecr-info.txt << EOF
ECR_REGION=${REGION}
ECR_ACCOUNT_ID=${ACCOUNT_ID}
API_REPO_URI=${API_REPO_URI}
WEB_REPO_URI=${WEB_REPO_URI}
ECR_LOGIN_CMD=aws ecr get-login-password --region ${REGION} | docker login --username AWS --password-stdin ${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com
EOF

echo "💾 Informações salvas em: ecr-info.txt"
echo ""
echo "✅ ECR configurado com sucesso!"
echo ""
echo "📋 Próximos passos:"
echo "1. Configure GitHub Actions: ./09-setup-github-actions.sh"
echo "2. Faça build das imagens Docker"
echo "3. Configure deployment automatizado"
echo ""

# Cleanup
rm -f github-actions-ecr-policy.json
