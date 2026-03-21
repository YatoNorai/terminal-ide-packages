# FL IDE - Terminal Packages

Projeto Termux modificado para FL IDE (`com.yato.fl_ide`)

## Quick Start

### 1. Servidor
```bash
cd server-scripts
sudo ./setup-server.sh
sudo ./prepare-server-for-cicd.sh
```

### 2. SSH
```bash
cd server-scripts
./setup-ssh-key.sh
```

### 3. GitHub
- Settings → Secrets → Actions
- Add: `SSH_PRIVATE_KEY` (conteúdo da chave privada)

### 4. Deploy
```bash
git add .
git commit -m "Setup FL IDE CI/CD"
git push origin main
```

## Estrutura

```
.github/workflows/fl-ide-workflow.yml  - GitHub Actions
scripts/publish-packages.sh            - Publicar pacotes
server-scripts/                        - Scripts do servidor
docs/                                  - Documentação completa
```

## Repositório
- URL: https://packagesyatonorai.duckdns.org/apt/termux-main
- Servidor: ubuntu@158.101.9.154

## Documentação
Veja `docs/QUICKSTART_GITHUB_ACTIONS.md`
