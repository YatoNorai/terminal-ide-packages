#!/bin/bash
#
# Script de Setup Automático do GitHub - FL IDE
# Este script configura tudo automaticamente
#

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════════╗
║     FL IDE - GitHub Setup Automático          ║
╚═══════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Verificar se está no diretório correto
if [ ! -f "repo.json" ] || [ ! -d "packages" ]; then
    echo -e "${RED}❌ Erro: Execute este script no diretório terminal-packages-master/${NC}"
    exit 1
fi

echo -e "${YELLOW}Este script vai:${NC}"
echo "1. Inicializar repositório Git"
echo "2. Criar .gitignore"
echo "3. Fazer commit inicial"
echo "4. Mostrar como criar repositório no GitHub"
echo "5. Mostrar como configurar Secrets"
echo ""
read -p "Continuar? (s/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Ss]$ ]]; then
    exit 0
fi

# Passo 1: Inicializar Git
echo -e "${BLUE}[1/5]${NC} Inicializando repositório Git..."

if [ -d ".git" ]; then
    echo -e "${YELLOW}⚠ Repositório Git já existe${NC}"
else
    git init
    echo -e "${GREEN}✓ Git inicializado${NC}"
fi

# Passo 2: Criar .gitignore
echo -e "${BLUE}[2/5]${NC} Criando .gitignore..."

cat > .gitignore << 'GITIGNORE'
# Build outputs
output/
*.deb
bootstrap-*.zip
.built-packages/
debs/

# Docker
.docker-*/

# Temporary files
*.tmp
*.log
*~
.DS_Store

# IDE
.vscode/
.idea/

# Python
__pycache__/
*.pyc

# Secrets (IMPORTANTE!)
*.key
*.pem
*-private.gpg
private-key.asc

# Local configs
local.properties
GITIGNORE

echo -e "${GREEN}✓ .gitignore criado${NC}"

# Passo 3: Configurar Git
echo -e "${BLUE}[3/5]${NC} Configurando Git..."

# Verificar se tem nome/email configurado
if [ -z "$(git config user.name)" ]; then
    read -p "Seu nome: " GIT_NAME
    git config user.name "$GIT_NAME"
fi

if [ -z "$(git config user.email)" ]; then
    read -p "Seu email: " GIT_EMAIL
    git config user.email "$GIT_EMAIL"
fi

echo -e "${GREEN}✓ Git configurado${NC}"

# Passo 4: Commit inicial
echo -e "${BLUE}[4/5]${NC} Fazendo commit inicial..."

git add .
git commit -m "Initial commit - FL IDE terminal packages

- Configurado para com.yato.fl_ide
- Repositório: https://packagesyatonorai.duckdns.org/apt/termux-main
- GitHub Actions CI/CD configurado
- Scripts de servidor incluídos
"

echo -e "${GREEN}✓ Commit inicial criado${NC}"

# Passo 5: Instruções
echo ""
echo -e "${GREEN}═══════════════════════════════════════════════${NC}"
echo -e "${GREEN}     ✓ Repositório Git Pronto!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════${NC}"
echo ""

echo -e "${BLUE}Agora siga estes passos:${NC}"
echo ""

echo -e "${YELLOW}═══ 1. CRIAR REPOSITÓRIO NO GITHUB ═══${NC}"
echo ""
echo "1.1. Abra: https://github.com/new"
echo "1.2. Nome do repositório: fl-ide-packages (ou outro nome)"
echo "1.3. Descrição: FL IDE Terminal Packages Repository"
echo "1.4. Escolha: Public ou Private"
echo "1.5. NÃO marque 'Initialize with README'"
echo "1.6. Clique em 'Create repository'"
echo ""
read -p "Pressione ENTER quando tiver criado o repositório..."

echo ""
echo -e "${YELLOW}═══ 2. QUAL É A URL DO SEU REPOSITÓRIO? ═══${NC}"
echo ""
echo "Exemplo: https://github.com/seu-usuario/fl-ide-packages"
echo ""
read -p "Cole a URL aqui: " REPO_URL

# Adicionar remote
echo ""
echo -e "${BLUE}Adicionando remote...${NC}"
git remote add origin "$REPO_URL" 2>/dev/null || git remote set-url origin "$REPO_URL"
echo -e "${GREEN}✓ Remote configurado${NC}"

# Push
echo ""
echo -e "${BLUE}Fazendo push para GitHub...${NC}"
git branch -M main
git push -u origin main

echo ""
echo -e "${GREEN}✓ Código enviado para GitHub!${NC}"
echo ""

# Configurar Secrets
echo -e "${YELLOW}═══ 3. CONFIGURAR SECRETS ═══${NC}"
echo ""
echo "Agora você precisa adicionar o Secret SSH no GitHub:"
echo ""
echo "3.1. Abra: $REPO_URL/settings/secrets/actions"
echo "3.2. Clique em 'New repository secret'"
echo "3.3. Name: SSH_PRIVATE_KEY"
echo "3.4. Secret: Cole o conteúdo do arquivo server-scripts/ssh-key-2026-03-14.key"
echo ""
echo -e "${YELLOW}IMPORTANTE:${NC} Cole TODO o conteúdo, incluindo as linhas:"
echo "  -----BEGIN RSA PRIVATE KEY-----"
echo "  [... todo o conteúdo ...]"
echo "  -----END RSA PRIVATE KEY-----"
echo ""

# Preparar chave para copiar
if [ -f "server-scripts/ssh-key-2026-03-14.key" ]; then
    echo -e "${GREEN}Sua chave SSH está em:${NC} server-scripts/ssh-key-2026-03-14.key"
    echo ""
    echo -e "${BLUE}Copie este conteúdo:${NC}"
    echo "────────────────────────────────────────────────"
    cat server-scripts/ssh-key-2026-03-14.key
    echo "────────────────────────────────────────────────"
    echo ""
fi

read -p "Pressione ENTER quando tiver configurado o Secret..."

echo ""
echo -e "${YELLOW}═══ 4. CONFIGURAR SERVIDOR ═══${NC}"
echo ""
echo "No seu servidor (158.101.9.154), execute:"
echo ""
echo "  cd /tmp"
echo "  wget $REPO_URL/raw/main/server-scripts/setup-server.sh"
echo "  chmod +x setup-server.sh"
echo "  sudo ./setup-server.sh"
echo ""
echo "  wget $REPO_URL/raw/main/server-scripts/prepare-server-for-cicd.sh"
echo "  chmod +x prepare-server-for-cicd.sh"
echo "  sudo ./prepare-server-for-cicd.sh"
echo ""

echo -e "${YELLOW}═══ 5. TESTAR ═══${NC}"
echo ""
echo "Faça uma modificação simples e push:"
echo ""
echo "  echo '# Test' >> README.md"
echo "  git add README.md"
echo "  git commit -m 'Test CI/CD'"
echo "  git push"
echo ""
echo "Depois vá em: $REPO_URL/actions"
echo "E veja o workflow executando!"
echo ""

echo -e "${GREEN}╔═══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║           ✓ Setup Completo!                   ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════╝${NC}"
echo ""
echo "Seu repositório: $REPO_URL"
echo "Actions: $REPO_URL/actions"
echo "Secrets: $REPO_URL/settings/secrets/actions"
echo ""
echo -e "${YELLOW}Próximo comando:${NC} Configurar o servidor!"
