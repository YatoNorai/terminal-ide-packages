#!/bin/bash
#
# Script de Configuração Automática do Servidor FL IDE Packages
# Execute este script no seu servidor (158.101.9.154)
#

set -e

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}"
echo "╔════════════════════════════════════════════╗"
echo "║  FL IDE Package Server Setup Script       ║"
echo "║  Configuração Automática do Repositório   ║"
echo "╚════════════════════════════════════════════╝"
echo -e "${NC}"

# Verificar se está rodando como root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Por favor, execute como root (sudo)${NC}"
    exit 1
fi

REPO_BASE="/var/www/html/apt/termux-main"
NGINX_CONF="/etc/nginx/sites-available/fl-ide-packages"

echo -e "${YELLOW}[1/6]${NC} Instalando dependências..."
apt update -qq
apt install -y nginx dpkg-dev apt-utils gnupg2 gzip xz-utils curl

echo -e "${YELLOW}[2/6]${NC} Criando estrutura de diretórios..."
mkdir -p "$REPO_BASE"/{dists/stable/main,pool/main}

# Criar diretórios para cada arquitetura
for arch in aarch64 arm i686 x86_64 all; do
    mkdir -p "$REPO_BASE/dists/stable/main/binary-$arch"
    echo "  ✓ binary-$arch"
done

# Criar diretórios organizados por letra no pool
for letter in {a..z} {0..9}; do
    mkdir -p "$REPO_BASE/pool/main/$letter"
done

echo -e "${YELLOW}[3/6]${NC} Configurando Nginx..."
cat > "$NGINX_CONF" << 'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name packagesyatonorai.duckdns.org 158.101.9.154;

    root /var/www/html;
    
    # Logging
    access_log /var/log/nginx/fl-ide-packages-access.log;
    error_log /var/log/nginx/fl-ide-packages-error.log;

    # Aumentar buffer para pacotes grandes
    client_max_body_size 500M;

    location /apt/termux-main {
        alias /var/www/html/apt/termux-main;
        autoindex on;
        autoindex_exact_size off;
        autoindex_localtime on;
        
        # Headers para cache
        add_header Cache-Control "public, max-age=3600";
    }

    # Servir arquivos .deb com tipo MIME correto
    location ~ \.deb$ {
        types { application/vnd.debian.binary-package deb; }
        add_header Content-Disposition 'attachment';
    }

    # Servir arquivos de índice comprimidos
    location ~ \.(gz|xz)$ {
        add_header Content-Encoding gzip;
    }

    # Bloquear acesso a arquivos sensíveis
    location ~ /\. {
        deny all;
    }
}
EOF

# Ativar configuração
ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

echo -e "${YELLOW}[4/6]${NC} Testando configuração do Nginx..."
nginx -t

echo -e "${YELLOW}[5/6]${NC} Configurando permissões..."
chown -R www-data:www-data /var/www/html/apt
chmod -R 755 /var/www/html/apt

echo -e "${YELLOW}[6/6]${NC} Reiniciando Nginx..."
systemctl reload nginx
systemctl enable nginx

echo ""
echo -e "${GREEN}═══════════════════════════════════════════${NC}"
echo -e "${GREEN}✓ Configuração concluída com sucesso!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════${NC}"
echo ""
echo -e "📁 Diretório do repositório: ${YELLOW}$REPO_BASE${NC}"
echo -e "🌐 URL do repositório: ${YELLOW}http://packagesyatonorai.duckdns.org/apt/termux-main/${NC}"
echo -e "📝 Logs: ${YELLOW}/var/log/nginx/fl-ide-packages-*.log${NC}"
echo ""
echo -e "${YELLOW}Próximos passos:${NC}"
echo "1. Configure SSL/HTTPS (recomendado com Let's Encrypt)"
echo "2. Use o script publish-packages.sh para adicionar pacotes"
echo "3. Configure GitHub Actions para CI/CD automático"
echo ""

# Criar arquivo de teste
echo -e "${YELLOW}Criando arquivo de teste...${NC}"
mkdir -p "$REPO_BASE/test"
echo "FL IDE Package Repository - $(date)" > "$REPO_BASE/test/index.html"

echo -e "${GREEN}Teste de acesso:${NC}"
echo "curl http://localhost/apt/termux-main/test/"
echo ""

# Teste de acesso local
if curl -s -f http://localhost/apt/termux-main/test/ > /dev/null; then
    echo -e "${GREEN}✓ Servidor está respondendo corretamente!${NC}"
else
    echo -e "${RED}✗ Erro: Servidor não está respondendo${NC}"
    echo "Verifique os logs: journalctl -xeu nginx"
fi

echo ""
echo -e "${YELLOW}Firewall:${NC} Certifique-se que a porta 80 está aberta"
echo "sudo ufw allow 80/tcp"
echo "sudo ufw allow 443/tcp  # Para HTTPS"
