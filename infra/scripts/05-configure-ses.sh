#!/bin/bash

# Script para configurar SES (Simple Email Service) para o AlphaCopilot
# Autor: AlphaCopilot Team
# Data: $(date)

set -e

# Variáveis
REGION="sa-east-1"
DOMAIN_NAME="${DOMAIN_NAME:-exemplo.com}"
SENDER_EMAIL="${SENDER_EMAIL:-no-reply@${DOMAIN_NAME}}"

echo "📧 Configurando SES para AlphaCopilot"
echo "📍 Região: ${REGION}"
echo "🌐 Domínio: ${DOMAIN_NAME}"
echo "📮 Email remetente: ${SENDER_EMAIL}"
echo ""

# Verificar se AWS CLI está configurado
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI não configurado. Execute 'aws configure' primeiro."
    exit 1
fi

# Solicitar domínio se não foi fornecido
if [ "${DOMAIN_NAME}" = "exemplo.com" ]; then
    echo "⚠️  Por favor, configure as variáveis de ambiente:"
    echo "   export DOMAIN_NAME=seu-dominio.com"
    echo "   export SENDER_EMAIL=no-reply@seu-dominio.com"
    echo ""
    echo "📋 Ou edite este script diretamente."
    echo ""
    read -p "Digite seu domínio (ex: meusite.com): " DOMAIN_NAME
    SENDER_EMAIL="no-reply@${DOMAIN_NAME}"
fi

echo "🔍 Verificando status atual do SES..."

# Verificar se o domínio já está verificado
VERIFICATION_STATUS=$(aws ses get-identity-verification-attributes \
    --identities ${DOMAIN_NAME} \
    --region ${REGION} \
    --query "VerificationAttributes.\"${DOMAIN_NAME}\".VerificationStatus" \
    --output text 2>/dev/null || echo "NotFound")

if [ "${VERIFICATION_STATUS}" = "Success" ]; then
    echo "✅ Domínio ${DOMAIN_NAME} já está verificado no SES!"
else
    echo "📋 Iniciando verificação do domínio..."
    
    # Verificar domínio no SES
    aws ses verify-domain-identity \
        --domain ${DOMAIN_NAME} \
        --region ${REGION}
    
    # Obter token de verificação
    VERIFICATION_TOKEN=$(aws ses get-identity-verification-attributes \
        --identities ${DOMAIN_NAME} \
        --region ${REGION} \
        --query "VerificationAttributes.\"${DOMAIN_NAME}\".VerificationToken" \
        --output text)
    
    echo ""
    echo "📋 Configuração DNS necessária:"
    echo "🏷️  Tipo: TXT"
    echo "📝 Nome: _amazonses.${DOMAIN_NAME}"
    echo "💬 Valor: ${VERIFICATION_TOKEN}"
    echo ""
    echo "⚠️  IMPORTANTE: Adicione este registro TXT no seu DNS (Route 53, Cloudflare, etc.)"
    echo ""
fi

# Verificar se o email específico está verificado
EMAIL_VERIFICATION_STATUS=$(aws ses get-identity-verification-attributes \
    --identities ${SENDER_EMAIL} \
    --region ${REGION} \
    --query "VerificationAttributes.\"${SENDER_EMAIL}\".VerificationStatus" \
    --output text 2>/dev/null || echo "NotFound")

if [ "${EMAIL_VERIFICATION_STATUS}" = "Success" ]; then
    echo "✅ Email ${SENDER_EMAIL} já está verificado no SES!"
else
    echo "📧 Verificando email específico..."
    aws ses verify-email-identity \
        --email-address ${SENDER_EMAIL} \
        --region ${REGION}
    
    echo ""
    echo "📬 Um email de verificação foi enviado para: ${SENDER_EMAIL}"
    echo "   Clique no link do email para completar a verificação."
    echo ""
fi

# Verificar status de sandbox
SANDBOX_STATUS=$(aws ses get-send-quota --region ${REGION} --query 'Max24HourSend' --output text)

if [ "${SANDBOX_STATUS}" = "200.0" ]; then
    echo "⚠️  SES está em modo SANDBOX (limitado)"
    echo ""
    echo "📋 Para sair do sandbox:"
    echo "1. Acesse: https://console.aws.amazon.com/ses/"
    echo "2. Vá em 'Sending statistics' > 'Request production access'"
    echo "3. Preencha o formulário de solicitação"
    echo ""
else
    echo "✅ SES está em modo PRODUÇÃO!"
fi

# Configurar políticas de configuração (opcional)
echo "🔧 Configurando conjunto de configuração..."
aws ses create-configuration-set \
    --configuration-set Name=alphacopilot-config \
    --region ${REGION} 2>/dev/null || echo "Conjunto de configuração já existe"

# Salvar informações
cat > ses-info.txt << EOF
AWS_REGION=${REGION}
SES_SENDER_EMAIL=${SENDER_EMAIL}
SES_DOMAIN=${DOMAIN_NAME}
SES_CONFIGURATION_SET=alphacopilot-config
EOF

echo ""
echo "✅ Configuração SES concluída!"
echo ""
echo "📋 Informações salvas em: ses-info.txt"
echo ""
echo "📋 Próximos passos:"
echo "1. Aguarde a verificação DNS (pode levar até 72h)"
echo "2. Execute: ./06-setup-secrets.sh"
echo "3. Solicite saída do sandbox se necessário"
echo ""
echo "🔍 Para verificar status:"
echo "   aws ses get-identity-verification-attributes --identities ${DOMAIN_NAME} --region ${REGION}"
