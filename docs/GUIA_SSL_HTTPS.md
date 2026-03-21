# 🔒 Configuração de SSL/HTTPS para FL IDE Repository

## Por que HTTPS é importante?

- **Segurança**: Protege contra ataques man-in-the-middle
- **Integridade**: Garante que os pacotes não foram modificados em trânsito
- **Confiança**: APT prefere repositórios HTTPS
- **Moderno**: Padrão da indústria

---

## Método 1: Let's Encrypt (Gratuito e Recomendado)

### Pré-requisitos
- Domínio apontando para seu servidor (já tem: packagesyatonorai.duckdns.org)
- Porta 80 e 443 abertas
- Servidor rodando

### Instalação do Certbot

```bash
# Instalar Certbot
sudo apt update
sudo apt install -y certbot python3-certbot-nginx

# Obter certificado SSL
sudo certbot --nginx -d packagesyatonorai.duckdns.org

# Responda as perguntas:
# Email: seu-email@dominio.com
# Termos: Aceitar
# Compartilhar email: Opcional
# Redirecionar HTTP para HTTPS: Sim (recomendado)
```

### Configuração Automática

O Certbot modificará automaticamente sua configuração do Nginx para:
- Usar HTTPS na porta 443
- Redirecionar HTTP (porta 80) para HTTPS
- Configurar os certificados

### Renovação Automática

```bash
# Testar renovação
sudo certbot renew --dry-run

# Certbot cria um cronjob automático, mas você pode verificar:
sudo systemctl status certbot.timer

# Ou adicionar manualmente ao crontab:
sudo crontab -e
# Adicione:
0 3 * * * certbot renew --quiet --post-hook "systemctl reload nginx"
```

---

## Método 2: DuckDNS SSL (Alternativa)

DuckDNS oferece certificados Let's Encrypt integrados:

```bash
# 1. Criar diretório
mkdir ~/duckdns
cd ~/duckdns

# 2. Baixar script
wget https://www.duckdns.org/update/linux_cron.sh
chmod +x linux_cron.sh

# 3. Editar o script com seu token DuckDNS
nano linux_cron.sh
# Altere: domains=packagesyatonorai
# Altere: token=SEU_TOKEN_DUCKDNS

# 4. Executar
./linux_cron.sh

# 5. Configurar cronjob
crontab -e
# Adicione:
*/5 * * * * ~/duckdns/linux_cron.sh >/dev/null 2>&1
```

---

## Configuração Manual do Nginx com SSL

Se o Certbot não configurar automaticamente, aqui está a configuração manual:

```nginx
# /etc/nginx/sites-available/fl-ide-packages

# Redirecionar HTTP para HTTPS
server {
    listen 80;
    listen [::]:80;
    server_name packagesyatonorai.duckdns.org;
    
    return 301 https://$server_name$request_uri;
}

# Servidor HTTPS
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name packagesyatonorai.duckdns.org;

    # Certificados SSL
    ssl_certificate /etc/letsencrypt/live/packagesyatonorai.duckdns.org/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/packagesyatonorai.duckdns.org/privkey.pem;

    # Configurações SSL modernas
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers on;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # HSTS (HTTP Strict Transport Security)
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

    # Outras configurações de segurança
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    root /var/www/html;
    
    access_log /var/log/nginx/fl-ide-packages-access.log;
    error_log /var/log/nginx/fl-ide-packages-error.log;

    client_max_body_size 500M;

    location /apt/termux-main {
        alias /var/www/html/apt/termux-main;
        autoindex on;
        autoindex_exact_size off;
        autoindex_localtime on;
        
        add_header Cache-Control "public, max-age=3600";
    }

    location ~ \.deb$ {
        types { application/vnd.debian.binary-package deb; }
        add_header Content-Disposition 'attachment';
    }

    location ~ \.(gz|xz)$ {
        add_header Content-Encoding gzip;
    }

    location ~ /\. {
        deny all;
    }
}
```

### Aplicar Configuração

```bash
# Testar configuração
sudo nginx -t

# Recarregar Nginx
sudo systemctl reload nginx
```

---

## Verificação

### Testar HTTPS

```bash
# Teste básico
curl -I https://packagesyatonorai.duckdns.org/apt/termux-main/

# Testar certificado
openssl s_client -connect packagesyatonorai.duckdns.org:443 -servername packagesyatonorai.duckdns.org

# Verificar validade do certificado
echo | openssl s_client -servername packagesyatonorai.duckdns.org -connect packagesyatonorai.duckdns.org:443 2>/dev/null | openssl x509 -noout -dates
```

### Testar APT

No dispositivo Android (Termux/FL IDE):

```bash
# Atualizar sources.list
echo "deb https://packagesyatonorai.duckdns.org/apt/termux-main/ stable main" > $PREFIX/etc/apt/sources.list

# Testar
apt update
apt search bash
```

---

## Troubleshooting

### Erro: "certificate verify failed"

```bash
# No dispositivo, instalar certificados
apt install ca-certificates

# Ou forçar HTTPS sem verificação (não recomendado para produção)
echo 'Acquire::https::Verify-Peer "false";' > $PREFIX/etc/apt/apt.conf.d/99verify-peer.conf
```

### Erro: "443 connection refused"

```bash
# Verificar firewall
sudo ufw status
sudo ufw allow 443/tcp

# Verificar se Nginx está escutando na 443
sudo netstat -tlnp | grep :443
```

### Renovação falhou

```bash
# Verificar logs
sudo journalctl -u certbot -n 50

# Renovar manualmente
sudo certbot renew --force-renewal
```

---

## Segurança Adicional

### 1. Rate Limiting (Proteção contra DDoS)

```nginx
# No bloco http do nginx.conf
http {
    limit_req_zone $binary_remote_addr zone=repolimit:10m rate=10r/s;
    
    # No bloco server
    location /apt/termux-main {
        limit_req zone=repolimit burst=20 nodelay;
        # ... resto da configuração
    }
}
```

### 2. Bloquear IPs Maliciosos

```nginx
# /etc/nginx/conf.d/blocklist.conf
deny 192.168.1.100;
deny 10.0.0.0/8;
# allow all;
```

### 3. Monitoramento de Logs

```bash
# Instalar fail2ban
sudo apt install fail2ban

# Criar filtro para repositório
sudo nano /etc/fail2ban/filter.d/nginx-repo.conf

# Conteúdo:
[Definition]
failregex = ^<HOST> .* "(GET|POST|HEAD).*" (404|403|500) .*$
ignoreregex =

# Configurar jail
sudo nano /etc/fail2ban/jail.local

# Adicionar:
[nginx-repo]
enabled = true
port = http,https
logpath = /var/log/nginx/fl-ide-packages-error.log
maxretry = 10
bantime = 3600
```

---

## Checklist Final

- [ ] Certificado SSL instalado
- [ ] HTTPS funcionando
- [ ] Redirecionamento HTTP → HTTPS ativo
- [ ] Renovação automática configurada
- [ ] APT consegue acessar via HTTPS
- [ ] Certificado válido no dispositivo
- [ ] Logs de acesso funcionando
- [ ] Firewall configurado (portas 80 e 443)

---

**Seu repositório agora está seguro com HTTPS! 🔒**
