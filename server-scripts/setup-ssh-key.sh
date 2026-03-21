#!/bin/bash
#
# Script para extrair a chave pública da chave privada SSH
# e adicionar ao servidor automaticamente
#

set -e

PRIVATE_KEY="ssh-key-2026-03-14.key"
PUBLIC_KEY="ssh-key-2026-03-14.pub"
SERVER="ubuntu@158.101.9.154"

echo "🔑 Configurando Acesso SSH ao Servidor FL IDE"
echo "════════════════════════════════════════════════"

# Verificar se a chave privada existe
if [ ! -f "$PRIVATE_KEY" ]; then
    echo "❌ Erro: Arquivo $PRIVATE_KEY não encontrado!"
    echo "Certifique-se de estar no diretório correto."
    exit 1
fi

# Verificar permissões da chave privada
chmod 600 "$PRIVATE_KEY"

echo "✓ Chave privada encontrada"

# Extrair chave pública
echo "📤 Extraindo chave pública..."
ssh-keygen -y -f "$PRIVATE_KEY" > "$PUBLIC_KEY"

echo "✓ Chave pública extraída: $PUBLIC_KEY"
echo ""

# Mostrar a chave pública
echo "📋 Chave Pública SSH:"
echo "────────────────────────────────────────────────"
cat "$PUBLIC_KEY"
echo "────────────────────────────────────────────────"
echo ""

# Opção 1: Adicionar automaticamente
echo "Opção 1: Adicionar automaticamente ao servidor"
echo "⚠️  Isso requer que você já tenha acesso ao servidor via senha ou outra chave"
echo ""
read -p "Deseja tentar adicionar automaticamente? (s/n): " -n 1 -r
echo

if [[ $REPLY =~ ^[Ss]$ ]]; then
    echo "📤 Adicionando chave ao servidor..."
    
    # Tentar adicionar a chave
    if cat "$PUBLIC_KEY" | ssh "$SERVER" 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys'; then
        echo "✅ Chave adicionada com sucesso!"
    else
        echo "❌ Falha ao adicionar. Use a Opção 2 abaixo."
    fi
fi

echo ""
echo "Opção 2: Adicionar manualmente"
echo "────────────────────────────────────────────────"
echo "1. Conecte ao servidor:"
echo "   ssh root@158.101.9.154"
echo ""
echo "2. Execute os comandos:"
echo "   su - ubuntu"
echo "   mkdir -p ~/.ssh"
echo "   chmod 700 ~/.ssh"
echo "   nano ~/.ssh/authorized_keys"
echo ""
echo "3. Cole a chave pública mostrada acima"
echo "4. Salve (Ctrl+O, Enter, Ctrl+X)"
echo "5. Execute:"
echo "   chmod 600 ~/.ssh/authorized_keys"
echo ""

# Testar conexão
echo "🧪 Testando conexão SSH..."
echo ""
read -p "Deseja testar a conexão agora? (s/n): " -n 1 -r
echo

if [[ $REPLY =~ ^[Ss]$ ]]; then
    echo "Conectando..."
    ssh -i "$PRIVATE_KEY" "$SERVER" 'echo "✅ Conexão SSH funcionando!" && echo "Usuário: $(whoami)" && echo "Servidor: $(hostname)"' || {
        echo "❌ Conexão falhou!"
        echo ""
        echo "Troubleshooting:"
        echo "1. Verifique se a chave pública foi adicionada corretamente"
        echo "2. Verifique permissões do arquivo authorized_keys (deve ser 600)"
        echo "3. Verifique permissões do diretório .ssh (deve ser 700)"
        echo "4. Verifique logs: sudo tail /var/log/auth.log"
    }
fi

echo ""
echo "📝 Próximos passos:"
echo "1. ✓ Chave pública extraída"
echo "2. ⚠ Adicionar chave ao servidor (se ainda não fez)"
echo "3. ⚠ Executar prepare-server-for-cicd.sh no servidor"
echo "4. ⚠ Configurar Secrets no GitHub"
echo "5. ⚠ Fazer push do workflow"
echo ""

echo "📄 Arquivos gerados:"
echo "   - $PRIVATE_KEY (mantenha seguro!)"
echo "   - $PUBLIC_KEY (pode compartilhar)"
echo ""

echo "🔐 Para adicionar ao GitHub:"
echo "   Secret Name: SSH_PRIVATE_KEY"
echo "   Secret Value: [conteúdo de $PRIVATE_KEY]"
echo ""

echo "Leia o arquivo GUIA_SECRETS_GITHUB.md para mais detalhes!"
