#!/bin/bash

# Script para configurar GitHub Actions com AWS OIDC
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
REGION="sa-east-1"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
GITHUB_ORG="${GITHUB_ORG:-seu-usuario}"
GITHUB_REPO="${GITHUB_REPO:-alphacopilot}"
ROLE_NAME="AlphaCopilotGitHubActionsRole"

echo "🔗 Configurando GitHub Actions com AWS OIDC"
echo "📍 Região: ${REGION}"
echo "🏢 Account ID: ${ACCOUNT_ID}"
echo "📦 GitHub: ${GITHUB_ORG}/${GITHUB_REPO}"
echo ""

# Verificar se AWS CLI está configurado
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI não configurado. Execute 'aws configure' primeiro."
    exit 1
fi

# Solicitar informações do GitHub se não fornecidas
if [ "${GITHUB_ORG}" = "seu-usuario" ]; then
    echo "⚠️  Configure as variáveis de ambiente:"
    echo "   export GITHUB_ORG=seu-usuario-github"
    echo "   export GITHUB_REPO=alphacopilot"
    echo ""
    read -p "Digite seu usuário/organização GitHub: " GITHUB_ORG
    read -p "Digite o nome do repositório: " GITHUB_REPO
fi

# 1. Criar OIDC Identity Provider para GitHub
echo "🔐 Configurando OIDC Identity Provider..."

# Verificar se já existe
OIDC_EXISTS=$(aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[?contains(Arn, `token.actions.githubusercontent.com`)]' --output text || echo "")

if [ -z "${OIDC_EXISTS}" ]; then
    # Baixar o certificado do GitHub
    curl -o github-actions-oidc-cert.pem https://token.actions.githubusercontent.com/.well-known/jwks_uri
    
    # Criar OIDC provider
    aws iam create-open-id-connect-provider \
        --url https://token.actions.githubusercontent.com \
        --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 \
        --client-id-list sts.amazonaws.com \
        --region ${REGION}
    
    echo "✅ OIDC Identity Provider criado!"
else
    echo "✅ OIDC Identity Provider já existe!"
fi

# 2. Criar Trust Policy para GitHub Actions
echo "📋 Criando Trust Policy..."

TRUST_POLICY='{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Federated": "arn:aws:iam::'${ACCOUNT_ID}':oidc-provider/token.actions.githubusercontent.com"
            },
            "Action": "sts:AssumeRoleWithWebIdentity",
            "Condition": {
                "StringEquals": {
                    "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
                },
                "StringLike": {
                    "token.actions.githubusercontent.com:sub": [
                        "repo:'${GITHUB_ORG}'/'${GITHUB_REPO}':ref:refs/heads/main",
                        "repo:'${GITHUB_ORG}'/'${GITHUB_REPO}':ref:refs/heads/staging",
                        "repo:'${GITHUB_ORG}'/'${GITHUB_REPO}':ref:refs/heads/develop"
                    ]
                }
            }
        }
    ]
}'

echo "${TRUST_POLICY}" > github-trust-policy.json

# 3. Criar Role para GitHub Actions
echo "👤 Criando IAM Role para GitHub Actions..."

aws iam create-role \
    --role-name ${ROLE_NAME} \
    --assume-role-policy-document file://github-trust-policy.json \
    --description "Role for GitHub Actions CI/CD pipeline" || echo "Role já existe, atualizando trust policy..."

# Atualizar trust policy se role já existir
aws iam update-assume-role-policy \
    --role-name ${ROLE_NAME} \
    --policy-document file://github-trust-policy.json

# 4. Criar Permission Policy
echo "📜 Criando Permission Policy..."

PERMISSION_POLICY='{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ecr:BatchCheckLayerAvailability",
                "ecr:GetDownloadUrlForLayer",
                "ecr:BatchGetImage",
                "ecr:GetAuthorizationToken",
                "ecr:InitiateLayerUpload",
                "ecr:UploadLayerPart",
                "ecr:CompleteLayerUpload",
                "ecr:PutImage"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "eks:DescribeCluster",
                "eks:ListClusters"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "sts:GetCallerIdentity"
            ],
            "Resource": "*"
        }
    ]
}'

echo "${PERMISSION_POLICY}" > github-permission-policy.json

# Criar ou atualizar política
aws iam create-policy \
    --policy-name AlphaCopilotGitHubActionsPolicy \
    --policy-document file://github-permission-policy.json \
    --description "Permissions for AlphaCopilot GitHub Actions" || echo "Política já existe, atualizando..."

# Se a política já existe, criar nova versão
POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/AlphaCopilotGitHubActionsPolicy"
aws iam create-policy-version \
    --policy-arn ${POLICY_ARN} \
    --policy-document file://github-permission-policy.json \
    --set-as-default 2>/dev/null || echo "Política configurada"

# 5. Anexar políticas ao role
echo "🔗 Anexando políticas ao role..."

aws iam attach-role-policy \
    --role-name ${ROLE_NAME} \
    --policy-arn ${POLICY_ARN}

# Anexar política gerenciada para EKS
aws iam attach-role-policy \
    --role-name ${ROLE_NAME} \
    --policy-arn arn:aws:iam::aws:policy/AmazonEKSClusterPolicy

echo "✅ Políticas anexadas!"

# 6. Criar ConfigMap para aws-auth (se necessário)
echo "🗺️  Configurando acesso ao EKS..."

# Obter ARN do role
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

# Verificar se kubectl está configurado
if kubectl get configmap aws-auth -n kube-system &> /dev/null; then
    echo "⚠️  ConfigMap aws-auth já existe."
    echo "   Para adicionar o role GitHub Actions, execute:"
    echo "   kubectl edit configmap aws-auth -n kube-system"
    echo ""
    echo "   Adicione esta entrada em mapRoles:"
    echo "   - rolearn: ${ROLE_ARN}"
    echo "     username: github-actions"
    echo "     groups:"
    echo "       - system:masters"
else
    echo "📋 Criando ConfigMap aws-auth..."
    
    cat > aws-auth-configmap.yaml << EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: aws-auth
  namespace: kube-system
data:
  mapRoles: |
    - rolearn: ${ROLE_ARN}
      username: github-actions
      groups:
        - system:masters
EOF
    
    kubectl apply -f aws-auth-configmap.yaml
    echo "✅ ConfigMap aws-auth criado!"
fi

# 7. Gerar secrets para GitHub
echo "🔑 Gerando informações para GitHub Secrets..."

echo ""
echo "📋 Configure estes secrets no GitHub:"
echo "🔗 Vá para: https://github.com/${GITHUB_ORG}/${GITHUB_REPO}/settings/secrets/actions"
echo ""
echo "AWS_ACCOUNT_ID: ${ACCOUNT_ID}"
echo "AWS_ROLE_ARN: ${ROLE_ARN}"
echo "AWS_REGION: ${REGION}"
echo ""

# Salvar informações
cat > github-actions-info.txt << EOF
GITHUB_ORG=${GITHUB_ORG}
GITHUB_REPO=${GITHUB_REPO}
AWS_ACCOUNT_ID=${ACCOUNT_ID}
AWS_ROLE_ARN=${ROLE_ARN}
AWS_REGION=${REGION}
OIDC_PROVIDER_ARN=arn:aws:iam::${ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com
EOF

echo "💾 Informações salvas em: github-actions-info.txt"
echo ""

# 8. Criar ambientes no GitHub (instruções)
echo "🌍 Configure os ambientes no GitHub:"
echo "1. Vá para: https://github.com/${GITHUB_ORG}/${GITHUB_REPO}/settings/environments"
echo "2. Crie os ambientes: development, staging, production"
echo "3. Configure protection rules para production (require reviews)"
echo ""

echo "✅ GitHub Actions configurado com sucesso!"
echo ""
echo "📋 Próximos passos:"
echo "1. Configure os secrets no GitHub"
echo "2. Crie os ambientes no GitHub"
echo "3. Faça push para testar o pipeline"
echo "4. Configure Slack webhook (opcional)"
echo ""

# Cleanup
rm -f github-trust-policy.json github-permission-policy.json aws-auth-configmap.yaml github-actions-oidc-cert.pem
