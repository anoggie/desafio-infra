#!/bin/bash
# Script para privisionamento automatizado de ambiente de hospedagem compartilhada
# Uso: ./provisionar_ambiente.sh <dominio>

set -euo pipefail  # Em caso de erro, evita variáveis vazias

# ---------------------- CONFIGURAÇÕES ----------------------
LOG_FILE="/var/log/provisionamento.log"      # Logging
NGINX_AVAILABLE="/etc/nginx/sites-available" # Diretório de configurações disponíveis
NGINX_ENABLED="/etc/nginx/sites-enabled"     # Diretório de configurações ativas
WWW_GROUP="www-data"                         # Grupo do Nginx (Debian e derivados)
BASE_HOME="/home"                            # Diretório base para as homes
PHP_FPM_SOCKET="/var/run/php/php8.4-fpm.sock"

# ---------------------- FUNÇÕES AUXILIARES ----------------------

# Registrar mensagens com timestamp
log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
    echo "$msg" | tee -a "$LOG_FILE"
}

# Erros e abort
erro() {
    log "ERRO: $*"
    exit 1
}

# Converter domínio em nome de usuário
# Ex.: "meu-site.com.br" -> "meu_site_com_br"
dominio_para_usuario() {
    echo "$1" | \
        tr '.' '_' | \
        tr '[:upper:]' '[:lower:]' | \
        sed 's/[^a-z0-9_]//g' | \
        cut -c1-32
}

# Verifica se está rodando como root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        erro "Este script deve ser executado como root. Use: sudo $0"
    fi
}

# ---------------------- VALIDAÇÃO DE ARGUMENTOS ----------------------

# Verifica se foi passado exatamente 1 argumento
if [[ $# -ne 1 ]]; then
    echo "Uso: $0 <dominio>"
    echo "Exemplo: $0 meusite.com.br"
    exit 1
fi

# Puxa o domínio do argumento
DOMINIO="$1"

# Validação básica do domínio
if ! [[ "$DOMINIO" =~ ^([a-zA-Z0-9][-a-zA-Z0-9]*\.)+[a-zA-Z]{2,}$ ]]; then
    erro "Domínio inválido: $DOMINIO"
fi

# Converte domínio para nome de usuário
USUARIO=$(dominio_para_usuario "$DOMINIO")

# Define os caminhos baseados no usuário
HOME_DIR="$BASE_HOME/$USUARIO"
PUBLIC_HTML="$HOME_DIR/public_html"
CONF_FILE="$NGINX_AVAILABLE/$DOMINIO.conf"
ENABLED_LINK="$NGINX_ENABLED/$DOMINIO.conf"

check_root

# Inicia o log
log "=========================================="
log "Iniciando criação de ambiente para domínio: $DOMINIO"
log "Usuário gerado: $USUARIO"
log "Diretório home: $HOME_DIR"
log "=========================================="

# ---------------------- 1. CRIAR USUÁRIO ----------------------

if id "$USUARIO" &>/dev/null; then
    log "Usuário $USUARIO já existe. Pulando criação."
else
    log "Criando usuário $USUARIO..."

    # -m: cria diretório home
    # -d: especifica diretório home
    # -s: define shell
    # -U: cria grupo com mesmo nome
    if useradd -m -d "$HOME_DIR" -s /bin/bash -U "$USUARIO"; then
        log "Usuário $USUARIO criado com sucesso."
    else
        erro "Falha ao criar usuário $USUARIO"
    fi
fi

# ---------------------- 2. CRIAR ESTRUTURA DE DIRETÓRIOS ----------------------

if [[ -d "$PUBLIC_HTML" ]]; then
    log "Diretório $PUBLIC_HTML já existe. Pulando criação."
else
    log "Criando estrutura de diretórios em $HOME_DIR..."

    # Cria o diretório public_html
    if mkdir -p "$PUBLIC_HTML"; then
        log "Diretório criado: $PUBLIC_HTML"
    else
        erro "Falha ao criar $PUBLIC_HTML"
    fi

    # Ajusta permissões
    # home: 711 (drwx--x--x) - permite atravessar o diretório
    chown "$USUARIO:$USUARIO" "$HOME_DIR"
    chmod 711 "$HOME_DIR"

    # public_html: 755 (drwxr-xr-x) - leitura pública
    chown "$USUARIO:$USUARIO" "$PUBLIC_HTML"
    chmod 755 "$PUBLIC_HTML"

    log "Permissões aplicadas:"
    log "  $HOME_DIR (711) - $USUARIO:$USUARIO"
    log "  $PUBLIC_HTML (755) - $USUARIO:$USUARIO"

    # Gera um index.php de exemplo (opcional)
    if [[ ! -f "$PUBLIC_HTML/index.php" ]]; then
        log "Criando index.php de exemplo..."
        cat > "$PUBLIC_HTML/index.php" <<EOF
<?php
phpinfo();
?>
EOF
        chown "$USUARIO:$USUARIO" "$PUBLIC_HTML/index.php"
        log "index.php criado com sucesso."
    fi
fi

# ---------------------- 3. GERAR VIRTUAL HOST NGINX ----------------------

if [[ -f "$CONF_FILE" ]]; then
    log "Arquivo de configuração $CONF_FILE já existe. Pulando geração."
else
    log "Gerando virtual host para $DOMINIO..."

    # Cria o arquivo de configuração
    cat > "$CONF_FILE" <<EOF
server {
    listen 80;
    server_name $DOMINIO;
    root $PUBLIC_HTML;
    index index.php index.html index.htm;

    location / {
        try_files \$uri \$uri/ =404;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:$PHP_FPM_SOCKET;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF

    if [[ -f "$CONF_FILE" ]]; then
        log "Arquivo $CONF_FILE criado com sucesso."
    else
        erro "Falha ao criar arquivo de configuração $CONF_FILE"
    fi
fi

# ---------------------- 4. ATIVAR VIRTUAL HOST ----------------------

if [[ -L "$ENABLED_LINK" ]] && [[ -e "$ENABLED_LINK" ]]; then
    log "Virtual host já está ativo (link simbólico existe)."
else
    log "Ativando virtual host (criando link simbólico)..."

    # Cria o link simbólico
    if ln -s "$CONF_FILE" "$ENABLED_LINK"; then
        log "Link simbólico criado: $ENABLED_LINK -> $CONF_FILE"
    else
        erro "Falha ao criar link simbólico."
    fi
fi

# ---------------------- 5. VALIDAR E RECARREGAR NGINX ----------------------

log "Validando configuração do Nginx..."

# Executa nginx -t para verificar a sintaxe e guarda a saída
if nginx -t 2>&1 | tee -a "$LOG_FILE"; then
    log "Configuração válida. Recarregando Nginx..."

    # Nginx reload
    if systemctl reload nginx; then
        log "Nginx recarregado com sucesso."
    else
        erro "Falha ao recarregar Nginx."
    fi
else
    erro "Configuração inválida. O Nginx NÃO foi recarregado. Verifique o arquivo $CONF_FILE"
fi

# ---------------------- 6. FINALIZAR ----------------------

log "=========================================="
log "Ambiente para $DOMINIO configurado com êxito!"
log "Resumo:"
log "  Usuário: $USUARIO"
log "  Home: $HOME_DIR"
log "  Web root: $PUBLIC_HTML"
log "  Virtual host: $CONF_FILE"
log "  Log do Nginx: /var/log/nginx/access.log"
log "  Log de erro: /var/log/nginx/error.log"
log "=========================================="

exit 0
