# 📦 Guia de Modificações - Terminal Packages para FL IDE

## ✅ Modificações Realizadas

Todas as modificações necessárias foram feitas diretamente nos arquivos do projeto original. Aqui está o resumo:

### 1. **scripts/properties.sh**
```bash
# Alterado de:
TERMUX_APP_PACKAGE="com.itsaky.androidide"
TERMUX_REPO_PACKAGE="com.itsaky.androidide"

# Para:
TERMUX_APP_PACKAGE="com.yato.fl_ide"
TERMUX_REPO_PACKAGE="com.yato.fl_ide"
```

**Impacto:** Define o nome do pacote do seu aplicativo FL IDE e os diretórios base:
- `/data/data/com.yato.fl_ide/files`
- `/data/data/com.yato.fl_ide/cache`
- `/data/data/com.yato.fl_ide/cgct`

---

### 2. **repo.json**
```json
{
  "url": "https://packagesyatonorai.duckdns.org/apt/termux-main"
}
```

**Impacto:** Aponta para o SEU servidor de pacotes.

---

### 3. **packages/apt/build.sh**
```bash
# Linha 74-75:
echo "# The main FL IDE repository"
echo "deb https://packagesyatonorai.duckdns.org/apt/termux-main/ stable main"
```

**Impacto:** O APT no dispositivo do usuário usará seu servidor para baixar pacotes.

---

### 4. **packages/termux-keyring/build.sh**
- **Versão alterada:** 3.11 → 1.0
- **Maintainer:** @termux → @yato
- **Descrição:** "GPG public keys for the FL IDE repositories"
- **Chaves instaladas:**
  - `yato.gpg` - Sua chave pessoal
  - `fl-ide-autobuilds.gpg` - Chave para builds automáticos via CI

**Impacto:** Sistema de verificação de assinaturas dos pacotes.

---

### 5. **scripts/generate-bootstraps.sh**
- **URL do repositório:** `https://packagesyatonorai.duckdns.org/apt/termux-main`
- **Pacote androidide-tools REMOVIDO**
- **Comentários atualizados:** AndroidIDE → FL IDE

---

### 6. **scripts/build-bootstraps.sh**
```bash
# Linha 272:
# It defaults to 'com.yato.fl_ide'
```

---

### 7. **Chaves GPG Criadas**
Duas novas chaves GPG foram geradas:

**yato.gpg:**
- Name: Yato FL IDE
- Email: yato@fl-ide.dev
- Tipo: RSA 2048

**fl-ide-autobuilds.gpg:**
- Name: FL IDE Autobuilds
- Email: autobuilds@fl-ide.dev
- Tipo: RSA 2048

⚠️ **IMPORTANTE:** Estas são chaves de exemplo! Você deve gerar suas próprias chaves de produção.

---

### 8. **Pacote androidide-tools**
❌ **REMOVIDO** conforme solicitado.

---

## 🔧 Como Configurar seu Servidor de Pacotes

Seu servidor está em: **158.101.9.154** (packagesyatonorai.duckdns.org)

### Estrutura de Diretórios Necessária:

```
/var/www/html/apt/termux-main/
├── dists/
│   └── stable/
│       ├── Release
│       ├── Release.gpg
│       ├── InRelease
│       └── main/
│           ├── binary-aarch64/
│           │   ├── Packages
│           │   ├── Packages.gz
│           │   └── Packages.xz
│           ├── binary-arm/
│           │   ├── Packages
│           │   ├── Packages.gz
│           │   └── Packages.xz
│           ├── binary-i686/
│           │   └── (mesma estrutura)
│           └── binary-x86_64/
│               └── (mesma estrutura)
└── pool/
    └── main/
        ├── a/
        │   └── apt/
        │       └── apt_2.7.6_aarch64.deb
        ├── b/
        │   └── bash/
        │       └── bash_5.2.15_aarch64.deb
        └── ... (outros pacotes)
```

---

## 📝 Script de Configuração do Servidor

### 1. Instalar Dependências no Servidor

```bash
# No seu servidor (158.101.9.154)
sudo apt update
sudo apt install -y nginx dpkg-dev apt-utils gnupg2
```

---

### 2. Configurar Nginx

```bash
# Criar arquivo de configuração
sudo nano /etc/nginx/sites-available/packages
```

Conteúdo:
```nginx
server {
    listen 80;
    listen [::]:80;
    server_name packagesyatonorai.duckdns.org 158.101.9.154;

    root /var/www/html;
    autoindex on;

    location /apt/termux-main {
        alias /var/www/html/apt/termux-main;
        autoindex on;
    }

    location ~ \.deb$ {
        types { application/vnd.debian.binary-package deb; }
    }
}
```

```bash
# Ativar o site
sudo ln -s /etc/nginx/sites-available/packages /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

---

### 3. Criar Estrutura de Diretórios

```bash
# Criar diretórios
sudo mkdir -p /var/www/html/apt/termux-main/{dists/stable/main,pool/main}

# Criar diretórios para cada arquitetura
for arch in aarch64 arm i686 x86_64; do
    sudo mkdir -p /var/www/html/apt/termux-main/dists/stable/main/binary-$arch
done

# Permissões
sudo chown -R www-data:www-data /var/www/html/apt
sudo chmod -R 755 /var/www/html/apt
```

---

### 4. Script para Publicar Pacotes .deb

Salve como `publish-packages.sh`:

```bash
#!/bin/bash
#
# Script para publicar pacotes .deb no repositório FL IDE
#

REPO_DIR="/var/www/html/apt/termux-main"
POOL_DIR="$REPO_DIR/pool/main"
DISTS_DIR="$REPO_DIR/dists/stable/main"

# Cores para output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== FL IDE Package Publisher ===${NC}"

# Verificar se foi passado um diretório com .deb
if [ -z "$1" ]; then
    echo -e "${RED}Uso: $0 /caminho/para/diretorio/com/debs${NC}"
    exit 1
fi

DEB_SOURCE_DIR="$1"

if [ ! -d "$DEB_SOURCE_DIR" ]; then
    echo -e "${RED}Erro: Diretório $DEB_SOURCE_DIR não existe!${NC}"
    exit 1
fi

echo "Procurando arquivos .deb em: $DEB_SOURCE_DIR"

# Copiar todos os .deb para o pool
for deb in "$DEB_SOURCE_DIR"/*.deb; do
    if [ -f "$deb" ]; then
        # Extrair informações do pacote
        PKG_NAME=$(dpkg-deb -f "$deb" Package)
        PKG_ARCH=$(dpkg-deb -f "$deb" Architecture)
        FIRST_LETTER=${PKG_NAME:0:1}
        
        # Criar diretório no pool
        PKG_DIR="$POOL_DIR/$FIRST_LETTER/$PKG_NAME"
        sudo mkdir -p "$PKG_DIR"
        
        # Copiar o .deb
        echo -e "${GREEN}Copiando: $(basename $deb)${NC}"
        sudo cp "$deb" "$PKG_DIR/"
    fi
done

echo ""
echo -e "${GREEN}Gerando índices de pacotes...${NC}"

# Gerar índices para cada arquitetura
for arch in aarch64 arm i686 x86_64 all; do
    ARCH_DIR="$DISTS_DIR/binary-$arch"
    sudo mkdir -p "$ARCH_DIR"
    
    echo "Processando arquitetura: $arch"
    
    # Gerar Packages
    cd "$REPO_DIR"
    sudo dpkg-scanpackages --arch "$arch" pool/ > "$ARCH_DIR/Packages" 2>/dev/null
    
    # Comprimir
    sudo gzip -9c "$ARCH_DIR/Packages" > "$ARCH_DIR/Packages.gz"
    sudo xz -9c "$ARCH_DIR/Packages" > "$ARCH_DIR/Packages.xz"
done

echo ""
echo -e "${GREEN}Gerando Release files...${NC}"

# Gerar Release
cd "$REPO_DIR/dists/stable"
sudo apt-ftparchive release . > Release

echo ""
echo -e "${GREEN}✓ Pacotes publicados com sucesso!${NC}"
echo -e "URL do repositório: ${GREEN}https://packagesyatonorai.duckdns.org/apt/termux-main/${NC}"
```

Tornar executável:
```bash
chmod +x publish-packages.sh
```

---

### 5. Como Usar o Script

```bash
# Após compilar os pacotes, você terá um diretório com .deb
# Por exemplo: /home/builder/termux-packages/output

sudo ./publish-packages.sh /home/builder/termux-packages/output
```

---

## 🔐 Gerando Suas Próprias Chaves GPG (Produção)

```bash
# 1. Gerar chave pessoal
gpg --full-generate-key
# Escolha: RSA e RSA, 4096 bits, não expira
# Nome: Yato
# Email: seu-email@dominio.com

# 2. Listar chaves
gpg --list-keys

# 3. Exportar chave pública
gpg --export "Yato" > yato.gpg

# 4. Exportar chave privada (guarde com segurança!)
gpg --export-secret-keys "Yato" > yato-private.gpg

# 5. Gerar chave para autobuilds (mesmos passos)
gpg --full-generate-key
gpg --export "FL IDE Autobuilds" > fl-ide-autobuilds.gpg

# 6. Copiar para o projeto
cp yato.gpg /caminho/para/terminal-packages-master/packages/termux-keyring/
cp fl-ide-autobuilds.gpg /caminho/para/terminal-packages-master/packages/termux-keyring/
```

---

## 🚀 Como Compilar os Pacotes

### Usando Docker (Recomendado)

```bash
# 1. Clonar o projeto modificado
cd terminal-packages-master

# 2. Build usando Docker
./scripts/run-docker.sh ./build-package.sh apt

# 3. Os .deb estarão em: ./output/
```

### Build de Bootstrap

```bash
# Gerar bootstraps para todas as arquiteturas
./scripts/run-docker.sh ./scripts/build-bootstraps.sh

# Apenas para aarch64
./scripts/run-docker.sh ./scripts/build-bootstraps.sh --architectures aarch64

# Com pacotes adicionais
./scripts/run-docker.sh ./scripts/build-bootstraps.sh --add openssh,git
```

---

## ✅ Checklist de Verificação

- [x] `scripts/properties.sh` - TERMUX_APP_PACKAGE = com.yato.fl_ide
- [x] `repo.json` - URL do seu servidor
- [x] `packages/apt/build.sh` - sources.list com sua URL
- [x] `packages/termux-keyring/build.sh` - Chaves FL IDE
- [x] `scripts/generate-bootstraps.sh` - URL do repositório
- [x] `scripts/build-bootstraps.sh` - Documentação atualizada
- [x] Chaves GPG criadas (yato.gpg, fl-ide-autobuilds.gpg)
- [x] Pacote androidide-tools removido
- [ ] Servidor web configurado
- [ ] Estrutura de diretórios criada
- [ ] Primeiros pacotes publicados
- [ ] Teste de `apt update` no dispositivo

---

## 🐛 Troubleshooting

### Erro: "repository is under maintenance or down"
```bash
# No servidor, verifique:
sudo nginx -t
sudo systemctl status nginx
curl http://localhost/apt/termux-main/dists/stable/main/binary-aarch64/Packages
```

### Erro de GPG: "NO_PUBKEY"
```bash
# As chaves precisam estar em:
/var/www/html/apt/termux-main/dists/stable/Release.gpg
```

### Pacotes não aparecem no `apt search`
```bash
# Regenerar índices:
sudo ./publish-packages.sh /caminho/para/debs
```

---

## 📚 Recursos Adicionais

- [Termux Build Environment](https://github.com/termux/termux-packages/wiki)
- [Debian Repository Format](https://wiki.debian.org/DebianRepository/Format)
- [APT Configuration](https://manpages.debian.org/testing/apt/sources.list.5.en.html)

---

**Projeto modificado com sucesso para FL IDE! 🎉**

**Próximos passos:**
1. Configure o servidor seguindo este guia
2. Compile seus primeiros pacotes
3. Publique no repositório
4. Teste no aplicativo FL IDE
