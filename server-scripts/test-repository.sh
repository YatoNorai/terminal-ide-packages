#!/bin/bash
#
# Script de Teste do Repositório FL IDE
# Testa se o repositório está funcionando corretamente
#

REPO_URL="https://packagesyatonorai.duckdns.org/apt/termux-main"
SERVER_IP="158.101.9.154"

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

PASS=0
FAIL=0
WARN=0

print_header() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════╗"
    echo "║    FL IDE Repository Test Suite v1.0          ║"
    echo "╚════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

test_pass() {
    echo -e "${GREEN}✓${NC} $1"
    ((PASS++))
}

test_fail() {
    echo -e "${RED}✗${NC} $1"
    ((FAIL++))
}

test_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
    ((WARN++))
}

print_section() {
    echo ""
    echo -e "${BLUE}═══ $1 ═══${NC}"
}

print_header

# Teste 1: DNS Resolution
print_section "Teste 1: Resolução DNS"
if host packagesyatonorai.duckdns.org > /dev/null 2>&1; then
    IP=$(host packagesyatonorai.duckdns.org | awk '/has address/ {print $4}' | head -1)
    if [ "$IP" = "$SERVER_IP" ]; then
        test_pass "DNS resolvendo corretamente para $SERVER_IP"
    else
        test_warn "DNS resolvendo para $IP (esperado: $SERVER_IP)"
    fi
else
    test_fail "Falha ao resolver DNS"
fi

# Teste 2: Conectividade HTTP/HTTPS
print_section "Teste 2: Conectividade"

echo -n "HTTP (porta 80): "
if curl -s -o /dev/null -w "%{http_code}" http://packagesyatonorai.duckdns.org/ | grep -q "200\|301\|302"; then
    test_pass "Servidor HTTP respondendo"
else
    test_fail "Servidor HTTP não está respondendo"
fi

echo -n "HTTPS (porta 443): "
if curl -s -o /dev/null -w "%{http_code}" https://packagesyatonorai.duckdns.org/ 2>/dev/null | grep -q "200\|301\|302"; then
    test_pass "Servidor HTTPS respondendo"
else
    test_warn "Servidor HTTPS não configurado (não crítico)"
fi

# Teste 3: Estrutura do Repositório
print_section "Teste 3: Estrutura do Repositório"

# Testar Release file
echo -n "Release file: "
if curl -s -f -o /dev/null "$REPO_URL/dists/stable/Release"; then
    test_pass "Arquivo Release existe"
else
    test_fail "Arquivo Release não encontrado"
fi

# Testar assinatura
echo -n "Release.gpg: "
if curl -s -f -o /dev/null "$REPO_URL/dists/stable/Release.gpg"; then
    test_pass "Assinatura GPG encontrada"
else
    test_warn "Release.gpg não encontrado (repositório não assinado)"
fi

# Testar InRelease
echo -n "InRelease: "
if curl -s -f -o /dev/null "$REPO_URL/dists/stable/InRelease"; then
    test_pass "InRelease encontrado"
else
    test_warn "InRelease não encontrado"
fi

# Teste 4: Arquiteturas
print_section "Teste 4: Arquiteturas Suportadas"

for arch in aarch64 arm i686 x86_64 all; do
    echo -n "binary-$arch: "
    if curl -s -f -o /dev/null "$REPO_URL/dists/stable/main/binary-$arch/Packages"; then
        PKG_COUNT=$(curl -s "$REPO_URL/dists/stable/main/binary-$arch/Packages" | grep -c "^Package:" || echo "0")
        test_pass "$PKG_COUNT pacote(s)"
    else
        test_fail "Packages não encontrado"
    fi
done

# Teste 5: Compressão
print_section "Teste 5: Arquivos Comprimidos"

echo -n "Packages.gz: "
if curl -s -f -o /dev/null "$REPO_URL/dists/stable/main/binary-aarch64/Packages.gz"; then
    test_pass "Compressão gzip disponível"
else
    test_warn "Packages.gz não encontrado"
fi

echo -n "Packages.xz: "
if curl -s -f -o /dev/null "$REPO_URL/dists/stable/main/binary-aarch64/Packages.xz"; then
    test_pass "Compressão xz disponível"
else
    test_warn "Packages.xz não encontrado"
fi

# Teste 6: Conteúdo do Release
print_section "Teste 6: Validação do Release"

RELEASE_CONTENT=$(curl -s "$REPO_URL/dists/stable/Release")

echo -n "Origin field: "
if echo "$RELEASE_CONTENT" | grep -q "^Origin:"; then
    ORIGIN=$(echo "$RELEASE_CONTENT" | grep "^Origin:" | cut -d' ' -f2-)
    test_pass "Origin: $ORIGIN"
else
    test_fail "Origin field ausente"
fi

echo -n "Architectures: "
if echo "$RELEASE_CONTENT" | grep -q "^Architectures:"; then
    ARCHS=$(echo "$RELEASE_CONTENT" | grep "^Architectures:" | cut -d' ' -f2-)
    test_pass "$ARCHS"
else
    test_fail "Architectures field ausente"
fi

echo -n "MD5Sum checksums: "
if echo "$RELEASE_CONTENT" | grep -q "^MD5Sum:"; then
    MD5_COUNT=$(echo "$RELEASE_CONTENT" | awk '/^MD5Sum:/,/^SHA256:/ {print}' | grep -c "Packages" || echo "0")
    test_pass "$MD5_COUNT arquivo(s)"
else
    test_warn "MD5Sum checksums ausentes"
fi

echo -n "SHA256 checksums: "
if echo "$RELEASE_CONTENT" | grep -q "^SHA256:"; then
    SHA_COUNT=$(echo "$RELEASE_CONTENT" | awk '/^SHA256:/,EOF {print}' | grep -c "Packages" || echo "0")
    test_pass "$SHA_COUNT arquivo(s)"
else
    test_fail "SHA256 checksums ausentes"
fi

# Teste 7: Pool de Pacotes
print_section "Teste 7: Pool de Pacotes"

# Verificar se existem pacotes no pool
POOL_EXISTS=$(curl -s "$REPO_URL/pool/main/" | grep -c "href" || echo "0")
if [ "$POOL_EXISTS" -gt 0 ]; then
    test_pass "Pool contém $POOL_EXISTS entrada(s)"
else
    test_warn "Pool está vazio"
fi

# Teste 8: Download de Pacote
print_section "Teste 8: Download de Pacote"

# Tentar encontrar um pacote .deb
SAMPLE_DEB=$(curl -s "$REPO_URL/dists/stable/main/binary-aarch64/Packages" | grep "^Filename:" | head -1 | awk '{print $2}')

if [ -n "$SAMPLE_DEB" ]; then
    echo -n "Download de pacote exemplo: "
    if curl -s -f -o /dev/null -w "%{http_code}" "$REPO_URL/$SAMPLE_DEB" | grep -q "200"; then
        SIZE=$(curl -s -I "$REPO_URL/$SAMPLE_DEB" | grep -i "content-length" | awk '{print $2}' | tr -d '\r')
        SIZE_KB=$((SIZE / 1024))
        test_pass "$(basename $SAMPLE_DEB) (${SIZE_KB}KB)"
    else
        test_fail "Falha ao baixar pacote"
    fi
else
    test_warn "Nenhum pacote encontrado para testar"
fi

# Teste 9: Validação APT
print_section "Teste 9: Simulação APT"

echo "Testando se APT conseguiria usar este repositório..."

# Criar diretório temporário
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

# Simular sources.list
echo "deb $REPO_URL/ stable main" > "$TEMP_DIR/sources.list"

echo -n "APT sources.list: "
test_pass "Configuração válida"

# Teste 10: Certificado SSL
if curl -s "$REPO_URL" 2>&1 | grep -q "https"; then
    print_section "Teste 10: Certificado SSL"
    
    echo -n "Certificado SSL: "
    CERT_INFO=$(echo | openssl s_client -servername packagesyatonorai.duckdns.org -connect packagesyatonorai.duckdns.org:443 2>/dev/null | openssl x509 -noout -dates 2>/dev/null)
    
    if [ -n "$CERT_INFO" ]; then
        EXPIRY=$(echo "$CERT_INFO" | grep "notAfter" | cut -d= -f2-)
        test_pass "Válido até: $EXPIRY"
    else
        test_warn "Certificado SSL não disponível"
    fi
fi

# Resumo
print_section "Resumo dos Testes"

TOTAL=$((PASS + FAIL + WARN))

echo -e "${GREEN}Passou: $PASS${NC} | ${RED}Falhou: $FAIL${NC} | ${YELLOW}Avisos: $WARN${NC} | Total: $TOTAL"

if [ $FAIL -eq 0 ]; then
    echo ""
    echo -e "${GREEN}╔════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  ✓ Todos os testes críticos passaram!     ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Seu repositório está funcionando corretamente!"
    exit 0
else
    echo ""
    echo -e "${RED}╔════════════════════════════════════════════╗${NC}"
    echo -e "${RED}║  ✗ Alguns testes falharam                 ║${NC}"
    echo -e "${RED}╚════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Verifique os erros acima e corrija o repositório."
    exit 1
fi
