# 🤖 Configuração do GitHub Actions para FL IDE

## Preparação

### 1. Configurar Secrets no GitHub

Vá em: **Settings → Secrets and variables → Actions → New repository secret**

#### Secrets Necessários:

##### `GPG_PRIVATE_KEY`
```bash
# No seu computador, exportar chave privada GPG
gpg --armor --export-secret-keys yato@fl-ide.dev > private.key

# Copiar todo o conteúdo do arquivo private.key
cat private.key

# Colar no GitHub Secret
```

##### `GPG_PASSPHRASE`
```
# Se sua chave GPG tem senha, adicione aqui
# Caso contrário, deixe em branco ou use: ""
```

##### `SSH_PRIVATE_KEY`
```bash
# Gerar par de chaves SSH no servidor
ssh-keygen -t rsa -b 4096 -C "github-actions@fl-ide" -f ~/.ssh/github_actions -N ""

# No servidor, adicionar a chave pública ao authorized_keys
cat ~/.ssh/github_actions.pub >> ~/.ssh/authorized_keys

# Copiar a chave PRIVADA para o GitHub Secret
cat ~/.ssh/github_actions

# Colar no GitHub Secret
```

##### `TELEGRAM_BOT_TOKEN` (Opcional)
```
# Se quiser notificações no Telegram
# Criar bot com @BotFather e obter token
```

##### `TELEGRAM_CHAT_ID` (Opcional)
```
# ID do chat onde receberá notificações
# Obter usando: https://api.telegram.org/bot<TOKEN>/getUpdates
```

---

## 2. Copiar Workflow para o Repositório

```bash
# No seu repositório local
mkdir -p .github/workflows
cp github-actions-workflow.yml .github/workflows/build-and-publish.yml

# Commitar
git add .github/workflows/build-and-publish.yml
git commit -m "Add CI/CD workflow"
git push origin main
```

---

## 3. Copiar Script de Publicação

```bash
# Adicionar o script ao repositório
cp publish-packages.sh scripts/
chmod +x scripts/publish-packages.sh

git add scripts/publish-packages.sh
git commit -m "Add package publishing script"
git push origin main
```

---

## 4. Preparar o Servidor

### Configurar Acesso SSH

```bash
# No servidor (158.101.9.154)
# Garantir que a chave pública do GitHub Actions está autorizada
nano ~/.ssh/authorized_keys
# Colar a chave pública gerada anteriormente

# Verificar permissões
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

### Instalar Dependências

```bash
# No servidor
sudo apt update
sudo apt install -y dpkg-dev apt-utils gnupg2
```

### Importar Chave GPG no Servidor

```bash
# Copiar a chave privada GPG para o servidor
scp private.key root@158.101.9.154:/tmp/

# No servidor, importar
ssh root@158.101.9.154
gpg --import /tmp/private.key
rm /tmp/private.key

# Verificar
gpg --list-keys
```

---

## Como Usar

### Execução Automática

O workflow será executado automaticamente quando:

1. **Push para main/master**: Qualquer alteração em `packages/` ou `scripts/`
2. **Pull Request**: Para testar antes de mergear
3. **Manual**: Via interface do GitHub Actions

### Execução Manual

1. Ir em: **Actions** no seu repositório GitHub
2. Selecionar: **Build and Publish FL IDE Packages**
3. Clicar em: **Run workflow**
4. Escolher a branch
5. Clicar em: **Run workflow**

---

## Monitoramento

### Ver Logs

1. Ir em **Actions**
2. Clicar no workflow em execução
3. Ver logs detalhados de cada job

### Verificar Artefatos

Os pacotes compilados ficam disponíveis para download por 7 dias:

1. Ir em **Actions**
2. Clicar no workflow concluído
3. **Artifacts** na seção inferior

---

## Troubleshooting

### Erro: "gpg: signing failed: Inappropriate ioctl for device"

```yaml
# Adicionar ao workflow antes do passo de assinatura:
- name: Configure GPG
  run: |
    export GPG_TTY=$(tty)
    echo "use-agent" >> ~/.gnupg/gpg.conf
    echo "pinentry-mode loopback" >> ~/.gnupg/gpg.conf
```

### Erro: SSH "Permission denied"

```bash
# No servidor, verificar:
sudo tail -f /var/log/auth.log

# Verificar permissões:
ls -la ~/.ssh/

# Testar conexão:
ssh -v root@158.101.9.154
```

### Build falha: "No space left on device"

```yaml
# Adicionar limpeza antes do build:
- name: Free disk space
  run: |
    sudo rm -rf /usr/share/dotnet
    sudo rm -rf /opt/ghc
    sudo rm -rf /usr/local/share/boost
    df -h
```

### Packages não aparecem no repositório

```bash
# No servidor, verificar logs:
tail -f /var/log/nginx/fl-ide-packages-error.log

# Verificar permissões:
ls -la /var/www/html/apt/termux-main/

# Executar script manualmente:
./scripts/publish-packages.sh /tmp/fl-ide-packages --sign
```

---

## Otimizações

### Cache de Dependências

```yaml
# Adicionar cache ao workflow:
- name: Cache Docker layers
  uses: actions/cache@v3
  with:
    path: /tmp/.buildx-cache
    key: ${{ runner.os }}-buildx-${{ github.sha }}
    restore-keys: |
      ${{ runner.os }}-buildx-
```

### Build Matrix Inteligente

```yaml
# Buildar apenas pacotes modificados:
strategy:
  matrix:
    include: ${{ fromJson(needs.detect-changes.outputs.matrix) }}
```

### Notificações Personalizadas

```yaml
# Adicionar webhook do Discord:
- name: Discord notification
  uses: sarisia/actions-status-discord@v1
  if: always()
  with:
    webhook: ${{ secrets.DISCORD_WEBHOOK }}
    status: ${{ job.status }}
    title: "FL IDE Package Build"
    description: "Build completed"
```

---

## Fluxo Completo

```mermaid
graph TD
    A[Developer modifica pacote] -->|git push| B[GitHub Actions Trigger]
    B --> C[Detectar mudanças]
    C --> D[Build pacotes modificados]
    D --> E[Build bootstrap se necessário]
    E --> F[Download artefatos]
    F --> G[Assinar com GPG]
    G --> H[Transfer SSH para servidor]
    H --> I[Executar publish-packages.sh]
    I --> J[Atualizar repositório]
    J --> K[Notificação de sucesso]
```

---

## Checklist de Configuração

- [ ] Secrets configurados no GitHub
- [ ] SSH funcionando entre GitHub Actions e servidor
- [ ] GPG configurado no servidor
- [ ] Script publish-packages.sh no repositório
- [ ] Workflow YAML no .github/workflows/
- [ ] Primeiro build manual executado com sucesso
- [ ] Repositório acessível após publicação
- [ ] Notificações funcionando (opcional)

---

## Comandos Úteis

```bash
# Testar build local antes de fazer push
./scripts/run-docker.sh ./build-package.sh bash

# Ver status do último workflow
gh run list --limit 1

# Ver logs do último run
gh run view --log

# Cancelar workflow em execução
gh run cancel

# Executar workflow manualmente
gh workflow run build-and-publish.yml
```

---

**Seu CI/CD está pronto! 🚀**

Agora cada alteração nos pacotes será automaticamente compilada e publicada no seu servidor.
