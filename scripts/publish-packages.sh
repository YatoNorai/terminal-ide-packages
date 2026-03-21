#!/bin/bash
#
# Script para Publicar e Assinar Pacotes .deb no Repositório FL IDE
# Uso: ./publish-packages.sh /caminho/para/diretorio/com/debs [--sign]
#

set -e

REPO_DIR="/var/www/html/apt/termux-main"
POOL_DIR="$REPO_DIR/pool/main"
DISTS_DIR="$REPO_DIR/dists/stable"
MAIN_DIR="$DISTS_DIR/main"

# Configurações GPG
GPG_KEY_ID="yato@fl-ide.dev"  # Altere para o email da sua chave GPG
SIGN_PACKAGES=false

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════╗"
    echo "║     FL IDE Package Publisher v1.0             ║"
    echo "╚═══════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_usage() {
    echo "Uso: $0 /caminho/para/diretorio/com/debs [--sign]"
    echo ""
    echo "Opções:"
    echo "  --sign    Assinar pacotes e repositório com GPG"
    echo ""
    echo "Exemplo:"
    echo "  $0 /home/builder/termux-packages/output"
    echo "  $0 /home/builder/termux-packages/output --sign"
}

# Processar argumentos
while [[ $# -gt 0 ]]; do
    case $1 in
        --sign)
            SIGN_PACKAGES=true
            shift
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        *)
            if [ -z "$DEB_SOURCE_DIR" ]; then
                DEB_SOURCE_DIR="$1"
            fi
            shift
            ;;
    esac
done

print_header

# Verificar argumentos
if [ -z "$DEB_SOURCE_DIR" ]; then
    echo -e "${RED}Erro: Diretório com pacotes .deb não especificado!${NC}"
    echo ""
    print_usage
    exit 1
fi

if [ ! -d "$DEB_SOURCE_DIR" ]; then
    echo -e "${RED}Erro: Diretório '$DEB_SOURCE_DIR' não existe!${NC}"
    exit 1
fi

# Verificar se há arquivos .deb
DEB_COUNT=$(find "$DEB_SOURCE_DIR" -maxdepth 1 -name "*.deb" | wc -l)
if [ "$DEB_COUNT" -eq 0 ]; then
    echo -e "${RED}Erro: Nenhum arquivo .deb encontrado em '$DEB_SOURCE_DIR'${NC}"
    exit 1
fi

echo -e "${GREEN}Encontrados $DEB_COUNT pacote(s) .deb${NC}"
echo -e "Origem: ${YELLOW}$DEB_SOURCE_DIR${NC}"
echo -e "Destino: ${YELLOW}$REPO_DIR${NC}"
echo ""

if [ "$SIGN_PACKAGES" = true ]; then
    echo -e "${YELLOW}⚠ Modo de assinatura GPG ATIVADO${NC}"
    echo -e "Chave GPG: ${YELLOW}$GPG_KEY_ID${NC}"
    
    # Verificar se a chave existe
    if ! gpg --list-keys "$GPG_KEY_ID" &> /dev/null; then
        echo -e "${RED}Erro: Chave GPG '$GPG_KEY_ID' não encontrada!${NC}"
        echo "Configure a chave GPG primeiro:"
        echo "  gpg --list-keys"
        exit 1
    fi
    echo ""
fi

echo -e "${BLUE}[1/5]${NC} Copiando pacotes para o pool..."

COPIED=0
SKIPPED=0

for deb in "$DEB_SOURCE_DIR"/*.deb; do
    if [ -f "$deb" ]; then
        # Extrair informações do pacote
        PKG_NAME=$(dpkg-deb -f "$deb" Package 2>/dev/null || echo "unknown")
        PKG_VERSION=$(dpkg-deb -f "$deb" Version 2>/dev/null || echo "0")
        PKG_ARCH=$(dpkg-deb -f "$deb" Architecture 2>/dev/null || echo "all")
        
        if [ "$PKG_NAME" = "unknown" ]; then
            echo -e "${RED}  ✗ Pulando arquivo inválido: $(basename "$deb")${NC}"
            ((SKIPPED++))
            continue
        fi
        
        FIRST_LETTER=${PKG_NAME:0:1}
        PKG_DIR="$POOL_DIR/$FIRST_LETTER/$PKG_NAME"
        
        # Criar diretório
        mkdir -p "$PKG_DIR"
        
        # Copiar o .deb
        DEB_BASENAME=$(basename "$deb")
        echo -e "${GREEN}  ✓${NC} $PKG_NAME ${YELLOW}$PKG_VERSION${NC} ($PKG_ARCH)"
        cp "$deb" "$PKG_DIR/"
        ((COPIED++))
    fi
done

echo ""
echo -e "Copiados: ${GREEN}$COPIED${NC} | Pulados: ${YELLOW}$SKIPPED${NC}"
echo ""

echo -e "${BLUE}[2/5]${NC} Gerando índices de pacotes por arquitetura..."

# Gerar Packages para cada arquitetura
for arch in aarch64 arm i686 x86_64 all; do
    ARCH_DIR="$MAIN_DIR/binary-$arch"
    mkdir -p "$ARCH_DIR"
    
    echo -e "  → ${YELLOW}binary-$arch${NC}"
    
    # Gerar arquivo Packages
    cd "$REPO_DIR"
    dpkg-scanpackages --arch "$arch" pool/ 2>/dev/null > "$ARCH_DIR/Packages" || true
    
    # Verificar se gerou algum conteúdo
    if [ ! -s "$ARCH_DIR/Packages" ]; then
        echo "Package: dummy" > "$ARCH_DIR/Packages"
        echo "Version: 1.0" >> "$ARCH_DIR/Packages"
        echo "Architecture: $arch" >> "$ARCH_DIR/Packages"
        echo "Maintainer: FL IDE <yato@fl-ide.dev>" >> "$ARCH_DIR/Packages"
        echo "Description: Placeholder package" >> "$ARCH_DIR/Packages"
        echo "" >> "$ARCH_DIR/Packages"
    fi
    
    # Comprimir
    gzip -9c "$ARCH_DIR/Packages" > "$ARCH_DIR/Packages.gz"
    xz -9c "$ARCH_DIR/Packages" > "$ARCH_DIR/Packages.xz"
    
    # Contar pacotes
    PKG_COUNT=$(grep -c "^Package:" "$ARCH_DIR/Packages" || echo "0")
    echo -e "    ${GREEN}✓${NC} $PKG_COUNT pacote(s)"
done

echo ""
echo -e "${BLUE}[3/5]${NC} Gerando arquivo Release..."

# Gerar Release principal
cd "$DISTS_DIR"

cat > Release << EOF
Origin: FL IDE
Label: FL IDE Repository
Suite: stable
Codename: stable
Version: 1.0
Architectures: all aarch64 arm i686 x86_64
Components: main
Description: FL IDE Package Repository
Date: $(date -R)
EOF

# Adicionar checksums
echo "MD5Sum:" >> Release
for file in main/binary-*/Packages*; do
    if [ -f "$file" ]; then
        md5sum "$file" | awk '{print " " $1, $2, "'"$file"'"}' >> Release
    fi
done

echo "SHA256:" >> Release
for file in main/binary-*/Packages*; do
    if [ -f "$file" ]; then
        sha256sum "$file" | awk '{print " " $1, $2, "'"$file"'"}' >> Release
    fi
done

echo -e "${GREEN}  ✓${NC} Release criado"

echo ""
echo -e "${BLUE}[4/5]${NC} Assinando repositório..."

if [ "$SIGN_PACKAGES" = true ]; then
    # Limpar assinaturas antigas
    rm -f Release.gpg InRelease
    
    # Assinar com GPG
    echo -e "  → Criando ${YELLOW}Release.gpg${NC}..."
    gpg --default-key "$GPG_KEY_ID" -abs -o Release.gpg Release
    
    echo -e "  → Criando ${YELLOW}InRelease${NC}..."
    gpg --default-key "$GPG_KEY_ID" --clearsign -o InRelease Release
    
    echo -e "${GREEN}  ✓${NC} Repositório assinado com GPG"
else
    echo -e "${YELLOW}  ⊘${NC} Assinatura GPG desativada (use --sign para ativar)"
    # Criar arquivos vazios para evitar erros
    touch Release.gpg InRelease
fi

echo ""
echo -e "${BLUE}[5/5]${NC} Ajustando permissões..."
chown -R www-data:www-data "$REPO_DIR"
chmod -R 755 "$REPO_DIR"
echo -e "${GREEN}  ✓${NC} Permissões ajustadas"

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║          Publicação Concluída! 🎉             ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════╝${NC}"
echo ""
echo -e "📊 Estatísticas:"
echo -e "   Pacotes publicados: ${GREEN}$COPIED${NC}"
echo -e "   Arquiteturas: ${YELLOW}5${NC} (aarch64, arm, i686, x86_64, all)"
echo -e "   Assinado: $([ "$SIGN_PACKAGES" = true ] && echo -e "${GREEN}Sim${NC}" || echo -e "${YELLOW}Não${NC}")"
echo ""
echo -e "🌐 URL do Repositório:"
echo -e "   ${BLUE}https://packagesyatonorai.duckdns.org/apt/termux-main/${NC}"
echo ""
echo -e "📝 Adicione ao sources.list do dispositivo:"
echo -e "   ${YELLOW}deb https://packagesyatonorai.duckdns.org/apt/termux-main/ stable main${NC}"
echo ""
echo -e "🔧 Teste o repositório:"
echo -e "   ${YELLOW}curl -I https://packagesyatonorai.duckdns.org/apt/termux-main/dists/stable/Release${NC}"
echo ""
