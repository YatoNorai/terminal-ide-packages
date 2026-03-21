#!/bin/bash
#
# Script de Preparação do Servidor para GitHub Actions CI/CD
# Execute este script no servidor ANTES de configurar o GitHub Actions
#
# Uso: sudo ./prepare-server-for-cicd.sh
#

set -e

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Variáveis
UBUNTU_USER="ubuntu"
PUBLISH_SCRIPT="/usr/local/bin/publish-packages.sh"
REPO_DIR="/var/www/html/apt/termux-main"

echo -e "${BLUE}"
echo "╔════════════════════════════════════════════════╗"
echo "║   Preparação do Servidor para GitHub Actions  ║"
echo "║              FL IDE CI/CD Setup                ║"
echo "╚════════════════════════════════════════════════╝"
echo -e "${NC}"

# Verificar se está rodando como root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Por favor, execute como root (sudo)${NC}"
    exit 1
fi

echo -e "${YELLOW}[1/7]${NC} Verificando usuário ubuntu..."

# Verificar se usuário ubuntu existe
if ! id "$UBUNTU_USER" &>/dev/null; then
    echo -e "${YELLOW}Criando usuário ubuntu...${NC}"
    useradd -m -s /bin/bash $UBUNTU_USER
    echo -e "${GREEN}✓ Usuário criado${NC}"
else
    echo -e "${GREEN}✓ Usuário ubuntu já existe${NC}"
fi

echo -e "${YELLOW}[2/7]${NC} Configurando permissões sudo..."

# Configurar sudo sem senha para ubuntu
SUDOERS_FILE="/etc/sudoers.d/ubuntu-nopasswd"

if [ ! -f "$SUDOERS_FILE" ]; then
    echo "$UBUNTU_USER ALL=(ALL) NOPASSWD: ALL" > "$SUDOERS_FILE"
    chmod 0440 "$SUDOERS_FILE"
    echo -e "${GREEN}✓ Sudo sem senha configurado${NC}"
else
    echo -e "${GREEN}✓ Sudo já configurado${NC}"
fi

echo -e "${YELLOW}[3/7]${NC} Configurando diretório SSH..."

# Criar diretório .ssh para o usuário ubuntu
UBUNTU_HOME="/home/$UBUNTU_USER"
SSH_DIR="$UBUNTU_HOME/.ssh"

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"
chown $UBUNTU_USER:$UBUNTU_USER "$SSH_DIR"

# Criar authorized_keys se não existir
if [ ! -f "$SSH_DIR/authorized_keys" ]; then
    touch "$SSH_DIR/authorized_keys"
    chmod 600 "$SSH_DIR/authorized_keys"
    chown $UBUNTU_USER:$UBUNTU_USER "$SSH_DIR/authorized_keys"
fi

echo -e "${GREEN}✓ Diretório SSH configurado${NC}"

# Verificar se a chave pública já está no authorized_keys
echo ""
echo -e "${BLUE}═══ IMPORTANTE ═══${NC}"
echo "Você precisa adicionar a chave pública SSH do GitHub Actions"
echo "ao arquivo: $SSH_DIR/authorized_keys"
echo ""
echo -e "${YELLOW}Para adicionar a chave:${NC}"
echo "1. No seu computador, extraia a chave pública da privada:"
echo "   ssh-keygen -y -f ssh-key-2026-03-14.key > public-key.pub"
echo ""
echo "2. Copie a chave pública para o servidor:"
echo "   cat public-key.pub | ssh ubuntu@158.101.9.154 'cat >> ~/.ssh/authorized_keys'"
echo ""

read -p "Pressione ENTER quando já tiver adicionado a chave pública..."

echo -e "${YELLOW}[4/7]${NC} Instalando dependências..."

apt update -qq
apt install -y dpkg-dev apt-utils gnupg2 gzip xz-utils curl nginx

echo -e "${GREEN}✓ Dependências instaladas${NC}"

echo -e "${YELLOW}[5/7]${NC} Configurando estrutura de diretórios..."

# Criar estrutura do repositório
mkdir -p "$REPO_DIR"/{dists/stable/main,pool/main}

# Criar diretórios para cada arquitetura
for arch in aarch64 arm i686 x86_64 all; do
    mkdir -p "$REPO_DIR/dists/stable/main/binary-$arch"
done

# Criar diretórios organizados por letra no pool
for letter in {a..z} {0..9}; do
    mkdir -p "$REPO_DIR/pool/main/$letter"
done

echo -e "${GREEN}✓ Estrutura de diretórios criada${NC}"

echo -e "${YELLOW}[6/7]${NC} Configurando permissões do repositório..."

# Dar permissão ao usuário ubuntu no repositório
chown -R www-data:www-data "$REPO_DIR"
chmod -R 755 "$REPO_DIR"

# Permitir que ubuntu modifique o repositório
usermod -a -G www-data $UBUNTU_USER

echo -e "${GREEN}✓ Permissões configuradas${NC}"

echo -e "${YELLOW}[7/7]${NC} Verificando script de publicação..."

# Criar diretório para scripts
mkdir -p /usr/local/bin

if [ ! -f "$PUBLISH_SCRIPT" ]; then
    echo -e "${YELLOW}Script de publicação não encontrado${NC}"
    echo "Você precisará enviar o publish-packages.sh via GitHub Actions"
    echo "ou copiá-lo manualmente para: $PUBLISH_SCRIPT"
else
    chmod +x "$PUBLISH_SCRIPT"
    echo -e "${GREEN}✓ Script de publicação encontrado${NC}"
fi

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║     ✓ Servidor Preparado com Sucesso!         ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════╝${NC}"
echo ""

echo -e "${BLUE}Resumo da Configuração:${NC}"
echo "───────────────────────────────────────────────"
echo -e "Usuário SSH: ${GREEN}ubuntu@158.101.9.154${NC}"
echo -e "Repositório: ${GREEN}$REPO_DIR${NC}"
echo -e "Script de publicação: ${GREEN}$PUBLISH_SCRIPT${NC}"
echo -e "Sudo sem senha: ${GREEN}Ativado${NC}"
echo ""

echo -e "${YELLOW}Próximos passos:${NC}"
echo "1. ✓ Adicionar chave pública SSH ao authorized_keys (já feito?)"
echo "2. ⚠ Configurar Nginx (execute ./setup-server.sh se ainda não fez)"
echo "3. ⚠ Configurar SSL/HTTPS (recomendado)"
echo "4. ⚠ Importar chaves GPG (se for assinar pacotes)"
echo "5. ⚠ Configurar Secrets no GitHub"
echo "6. ⚠ Fazer primeiro push e testar workflow"
echo ""

echo -e "${BLUE}Teste a conexão SSH:${NC}"
echo "No seu computador:"
echo "  ssh -i ssh-key-2026-03-14.key ubuntu@158.101.9.154"
echo ""

echo -e "${BLUE}Verificar logs do deploy:${NC}"
echo "  tail -f /var/log/nginx/fl-ide-packages-access.log"
echo ""

# Teste final
echo -e "${YELLOW}Testando permissões...${NC}"

# Criar arquivo de teste como usuário ubuntu
sudo -u $UBUNTU_USER touch /tmp/test-ubuntu-permissions && \
    rm /tmp/test-ubuntu-permissions && \
    echo -e "${GREEN}✓ Permissões do usuário ubuntu funcionando${NC}" || \
    echo -e "${RED}✗ Problema nas permissões do usuário ubuntu${NC}"

# Verificar se ubuntu pode escrever no repositório
if [ -d "$REPO_DIR" ]; then
    sudo -u $UBUNTU_USER test -w "$REPO_DIR" && \
        echo -e "${GREEN}✓ Usuário ubuntu pode escrever no repositório${NC}" || \
        echo -e "${YELLOW}⚠ Usuário ubuntu não pode escrever diretamente (ok, usará sudo)${NC}"
fi

echo ""
echo -e "${GREEN}Setup completo! Pronto para GitHub Actions! 🚀${NC}"
