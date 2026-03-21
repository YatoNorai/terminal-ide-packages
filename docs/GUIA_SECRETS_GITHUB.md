# 🔐 Configuração dos Secrets do GitHub - FL IDE

## Passo a Passo Completo

### 1. Acessar Configurações de Secrets

1. Vá para o seu repositório no GitHub
2. Clique em **Settings** (Configurações)
3. No menu lateral, clique em **Secrets and variables** → **Actions**
4. Clique em **New repository secret**

---

## 📝 Secrets Necessários

### Secret 1: `SSH_PRIVATE_KEY` ⭐ **OBRIGATÓRIO**

**Este é o mais importante! Você já tem este arquivo: `ssh-key-2026-03-14.key`**

#### Como adicionar:

1. Abra o arquivo `ssh-key-2026-03-14.key` em um editor de texto
2. Copie **TODO** o conteúdo (incluindo as linhas BEGIN e END)
3. No GitHub:
   - Name: `SSH_PRIVATE_KEY`
   - Secret: Cole todo o conteúdo do arquivo
4. Clique em **Add secret**

**Exemplo do que você deve copiar:**
```
-----BEGIN RSA PRIVATE KEY-----
MIIEpQIBAAKCAQEA1iwx+C6oXW206Bu7HY/mRKkmxzqNNmzrDKWAYEAuowUbyxQu
[... todas as linhas ...]
-----END RSA PRIVATE KEY-----
```

⚠️ **IMPORTANTE**: 
- Copie EXATAMENTE como está no arquivo
- Não adicione espaços ou quebras de linha extras
- Inclua as linhas `-----BEGIN` e `-----END`

---

### Secret 2: `GPG_PRIVATE_KEY` (Opcional - para assinatura)

Se você quiser assinar os pacotes com GPG:

#### Como gerar e adicionar:

```bash
# No seu computador local

# 1. Verificar se já tem chaves GPG
gpg --list-secret-keys

# 2. Se não tiver, gerar uma nova
gpg --full-generate-key
# Escolha:
# - RSA and RSA
# - 4096 bits
# - Não expira (ou escolha um prazo)
# - Nome: Yato FL IDE
# - Email: yato@fl-ide.dev

# 3. Exportar a chave PRIVADA
gpg --armor --export-secret-keys yato@fl-ide.dev > private-key.asc

# 4. Copiar o conteúdo
cat private-key.asc
```

No GitHub:
- Name: `GPG_PRIVATE_KEY`
- Secret: Cole todo o conteúdo do arquivo `private-key.asc`

⚠️ **SEGURANÇA**: Guarde uma cópia backup desta chave privada em local seguro!

---

### Secret 3: `GPG_PASSPHRASE` (Opcional)

Se sua chave GPG tiver senha:

No GitHub:
- Name: `GPG_PASSPHRASE`
- Secret: A senha da sua chave GPG

Se não tiver senha, pode deixar em branco: `""`

---

## 🧪 Testar Configuração

### Teste 1: Verificar SSH no Servidor

```bash
# No seu computador, teste a conexão SSH
ssh -i ssh-key-2026-03-14.key ubuntu@158.101.9.154

# Deve conectar sem pedir senha
# Se conectou, está funcionando!
```

### Teste 2: Executar Workflow Manualmente

1. No GitHub, vá em **Actions**
2. Selecione **Build and Deploy FL IDE Packages**
3. Clique em **Run workflow**
4. Escolha:
   - Branch: `main`
   - Package name: `bash` (para teste)
   - Architecture: `aarch64`
   - Build bootstrap: Não
5. Clique em **Run workflow**

---

## 📋 Checklist de Configuração

Antes de fazer o primeiro push, verifique:

- [ ] Secret `SSH_PRIVATE_KEY` adicionado
- [ ] Conteúdo da chave SSH está completo (BEGIN e END)
- [ ] Testou conexão SSH manualmente
- [ ] Secret `GPG_PRIVATE_KEY` adicionado (se for usar assinatura)
- [ ] Secret `GPG_PASSPHRASE` adicionado (se a chave tiver senha)
- [ ] Workflow YAML está em `.github/workflows/`
- [ ] Script `publish-packages.sh` está em `scripts/`

---

## 🚀 Estrutura Final do Repositório

```
seu-repositorio/
├── .github/
│   └── workflows/
│       └── fl-ide-workflow.yml         ← Workflow
├── packages/
│   ├── apt/
│   ├── bash/
│   └── ...
├── scripts/
│   ├── build-package.sh
│   ├── build-bootstraps.sh
│   └── publish-packages.sh              ← Script de publicação
└── README.md
```

---

## 🔧 Preparação do Servidor

Antes do primeiro deploy automático, prepare o servidor:

```bash
# Conectar ao servidor
ssh -i ssh-key-2026-03-14.key ubuntu@158.101.9.154

# 1. Executar setup inicial (apenas uma vez)
wget https://raw.githubusercontent.com/.../setup-server.sh
chmod +x setup-server.sh
sudo ./setup-server.sh

# 2. Criar diretório para o script de publicação
sudo mkdir -p /usr/local/bin

# 3. Importar chave GPG (se for usar assinatura)
# Copie a chave pública do seu GPG
gpg --armor --export yato@fl-ide.dev > public-key.asc

# No servidor:
gpg --import public-key.asc
```

---

## 📝 Como Funciona o Workflow

### Quando o workflow é executado:

1. **Detecta mudanças**: Verifica quais pacotes foram modificados
2. **Compila pacotes**: Usa Docker para compilar cada pacote modificado
3. **Faz upload**: Envia os .deb para o servidor via SSH
4. **Publica**: Executa o script que organiza e indexa os pacotes
5. **Verifica**: Testa se o repositório está acessível

### Triggers (quando executa automaticamente):

- ✅ Push para branch `main` ou `master` que modifica `packages/` ou `scripts/`
- ✅ Pull Request (apenas compila, não publica)
- ✅ Manualmente via interface do GitHub Actions

---

## 🐛 Troubleshooting

### Erro: "Permission denied (publickey)"

**Problema**: Chave SSH não está configurada corretamente

**Solução**:
1. Verifique se copiou a chave completa (incluindo BEGIN e END)
2. Verifique se não há espaços extras
3. Teste a conexão SSH manualmente

### Erro: "gpg: signing failed"

**Problema**: Chave GPG não está configurada

**Solução**:
1. Se não quer assinatura, remova a flag `--sign` do workflow
2. Ou configure os secrets GPG corretamente

### Erro: "sudo: no tty present and no askpass program specified"

**Problema**: Usuário `ubuntu` precisa de senha para sudo

**Solução no servidor**:
```bash
# Dar permissão sudo sem senha para o usuário ubuntu
sudo visudo

# Adicionar esta linha no final:
ubuntu ALL=(ALL) NOPASSWD: ALL
```

### Erro: "Failed to transfer packages"

**Problema**: Problemas de conectividade ou permissões

**Solução**:
1. Verifique firewall do servidor (porta 22)
2. Verifique se o usuário ubuntu tem permissão de escrita em `/tmp`

---

## ✅ Teste Final

Depois de configurar tudo:

1. Modifique um pacote simples (ex: altere o `build.sh` do bash)
2. Commit e push para `main`
3. Vá em **Actions** no GitHub
4. Acompanhe o workflow executando
5. Verifique se os logs mostram sucesso
6. Teste o repositório:

```bash
# No dispositivo Android/Termux
apt update
apt search bash
```

---

## 🎯 Exemplo de Uso

### Atualizar um pacote:

```bash
# 1. Editar o pacote
nano packages/bash/build.sh

# 2. Commit
git add packages/bash/build.sh
git commit -m "Update bash to version X.Y.Z"
git push origin main

# 3. O GitHub Actions vai:
#    - Detectar mudança em bash
#    - Compilar bash para aarch64 e arm
#    - Enviar para o servidor
#    - Publicar automaticamente

# 4. Aguardar ~10-20 minutos

# 5. Testar no dispositivo
apt update
apt upgrade bash
```

---

## 📊 Monitoramento

Acompanhar builds:
- GitHub Actions: `https://github.com/SEU-USUARIO/SEU-REPO/actions`
- Logs do servidor: `ssh ubuntu@158.101.9.154 'sudo tail -f /var/log/nginx/fl-ide-packages-*.log'`

---

**Tudo pronto! Agora você tem CI/CD automático! 🎉**

Qualquer commit em `packages/` vai automaticamente:
1. Compilar
2. Enviar para o servidor
3. Publicar no repositório
4. Estar disponível para os usuários via `apt update`
