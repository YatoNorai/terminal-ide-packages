# 🚀 Quick Start: GitHub Actions para FL IDE

## ⚡ Configuração em 5 Passos

### Passo 1: Preparar o Servidor (10 minutos)

```bash
# 1. Conectar ao servidor
ssh root@158.101.9.154

# 2. Download e executar script de preparação
wget https://seu-repo/prepare-server-for-cicd.sh
chmod +x prepare-server-for-cicd.sh
sudo ./prepare-server-for-cicd.sh

# 3. Executar setup do servidor (se ainda não fez)
wget https://seu-repo/setup-server.sh
chmod +x setup-server.sh
sudo ./setup-server.sh
```

### Passo 2: Configurar Chave SSH (5 minutos)

No seu computador:

```bash
# 1. Extrair chave pública da privada
chmod +x setup-ssh-key.sh
./setup-ssh-key.sh

# Ou manualmente:
ssh-keygen -y -f ssh-key-2026-03-14.key > ssh-key-2026-03-14.pub

# 2. Adicionar ao servidor
cat ssh-key-2026-03-14.pub | ssh ubuntu@158.101.9.154 'cat >> ~/.ssh/authorized_keys'

# 3. Testar conexão
ssh -i ssh-key-2026-03-14.key ubuntu@158.101.9.154
```

### Passo 3: Configurar GitHub Secrets (5 minutos)

No GitHub, vá em: **Settings → Secrets and variables → Actions**

#### Secret Obrigatório:

**`SSH_PRIVATE_KEY`**
```bash
# Copiar todo o conteúdo do arquivo:
cat ssh-key-2026-03-14.key

# Cole no GitHub (incluindo linhas BEGIN e END)
```

#### Secrets Opcionais (para assinatura GPG):

**`GPG_PRIVATE_KEY`**
```bash
gpg --armor --export-secret-keys yato@fl-ide.dev
```

**`GPG_PASSPHRASE`**
```
Sua senha GPG (ou deixe vazio)
```

### Passo 4: Adicionar Workflow ao Repositório (2 minutos)

```bash
# No repositório do projeto
mkdir -p .github/workflows
cp fl-ide-workflow.yml .github/workflows/

# Adicionar script de publicação
cp publish-packages.sh scripts/

# Commit
git add .github/workflows/fl-ide-workflow.yml
git add scripts/publish-packages.sh
git commit -m "Add GitHub Actions CI/CD"
git push origin main
```

### Passo 5: Testar (5 minutos)

```bash
# Opção A: Executar manualmente
# 1. Ir em GitHub → Actions
# 2. Selecionar "Build and Deploy FL IDE Packages"
# 3. Click "Run workflow"
# 4. Escolher: bash, aarch64
# 5. Executar

# Opção B: Modificar um pacote
echo "# Teste" >> packages/bash/README.md
git add packages/bash/README.md
git commit -m "Test CI/CD"
git push origin main

# Acompanhar em: https://github.com/SEU-USUARIO/SEU-REPO/actions
```

---

## 📁 Estrutura de Arquivos

```
seu-repositorio/
├── .github/
│   └── workflows/
│       └── fl-ide-workflow.yml          ← Copiar este arquivo
│
├── packages/
│   ├── apt/
│   ├── bash/
│   └── ...
│
├── scripts/
│   ├── build-package.sh
│   ├── build-bootstraps.sh
│   ├── publish-packages.sh              ← Copiar este arquivo
│   └── run-docker.sh
│
└── README.md
```

---

## 🔄 Fluxo Automático

```
┌─────────────────────┐
│  git push main      │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ GitHub Actions      │
│ - Detecta mudanças  │
│ - Compila pacotes   │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ Upload via SSH      │
│ ubuntu@158.101.9.154│
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ publish-packages.sh │
│ - Organiza .deb     │
│ - Gera índices      │
│ - Assina (GPG)      │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ Repositório Online  │
│ packagesyatonorai   │
│ .duckdns.org        │
└─────────────────────┘
```

---

## ✅ Checklist Completo

### No Servidor:
- [ ] Script `prepare-server-for-cicd.sh` executado
- [ ] Script `setup-server.sh` executado
- [ ] Nginx configurado e rodando
- [ ] Chave pública SSH adicionada ao `~/.ssh/authorized_keys`
- [ ] Usuário `ubuntu` pode usar sudo sem senha
- [ ] Porta 22 aberta no firewall

### No GitHub:
- [ ] Secret `SSH_PRIVATE_KEY` configurado
- [ ] Workflow em `.github/workflows/fl-ide-workflow.yml`
- [ ] Script `publish-packages.sh` em `scripts/`
- [ ] Secrets GPG configurados (se for usar assinatura)

### Testes:
- [ ] Conexão SSH manual funcionando
- [ ] Workflow executado manualmente com sucesso
- [ ] Primeiro pacote compilado e publicado
- [ ] Repositório acessível via browser
- [ ] APT update funcionando no dispositivo

---

## 🎯 Comandos Úteis

### Ver logs do workflow
```bash
# Usar GitHub CLI
gh run list
gh run view --log
```

### Ver logs do servidor
```bash
ssh ubuntu@158.101.9.154 'tail -f /var/log/nginx/fl-ide-packages-*.log'
```

### Testar repositório
```bash
curl https://packagesyatonorai.duckdns.org/apt/termux-main/dists/stable/Release
```

### Limpar builds antigos
```bash
# No GitHub, ir em Actions → Gerenciar → Deletar runs antigos
```

---

## 🐛 Problemas Comuns

### "Permission denied (publickey)"
→ Chave SSH não configurada corretamente
→ Solução: Revisar Passo 2

### "sudo: a password is required"
→ Usuário ubuntu não tem sudo sem senha
→ Solução: Executar `prepare-server-for-cicd.sh` no servidor

### "No space left on device"
→ Servidor sem espaço
→ Solução: Limpar arquivos temporários ou aumentar espaço

### "Repository not accessible"
→ Nginx não configurado ou não rodando
→ Solução: Executar `setup-server.sh` e verificar `systemctl status nginx`

---

## 📊 Monitoramento

### Dashboard do GitHub Actions:
`https://github.com/SEU-USUARIO/SEU-REPO/actions`

### Status do servidor:
```bash
ssh ubuntu@158.101.9.154 'sudo systemctl status nginx'
```

### Espaço em disco:
```bash
ssh ubuntu@158.101.9.154 'df -h'
```

---

## 🎉 Resultado Final

Após configurar tudo:

1. **Você modifica** um pacote
2. **Faz commit** e push
3. **GitHub Actions compila** automaticamente
4. **Deploy automático** para o servidor
5. **Usuários podem** fazer `apt update && apt upgrade`

**Tudo automático! 🚀**

---

## 📞 Precisa de Ajuda?

1. Verifique os logs do workflow no GitHub Actions
2. Verifique os logs do servidor
3. Consulte `GUIA_SECRETS_GITHUB.md` para detalhes
4. Teste cada passo manualmente

---

**Tempo total de configuração: ~30 minutos**

**Depois disso: Deploy automático para sempre! 🎊**
