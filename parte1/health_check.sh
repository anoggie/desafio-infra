#!/bin/bash
# Script de health check para Nginx e PHP-FPM
# Uso: ./health_check.sh
# Agendamento: */5 * * * * /usr/local/bin/health_check.sh

set -e

LOG_FILE="/var/log/health_check.log"

log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# Início do log
log_message "========================================="
log_message "Iniciando Health Check"

# Detecta automaticamente o serviço PHP-FPM instalado
PHP_SERVICE=$(systemctl list-unit-files 2>/dev/null | awk '/php.*-fpm.service/ {print $1}' | head -n1)

# ---------------------- 1. VERIFICA NGINX ----------------------
if systemctl is-active --quiet nginx; then
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost)
    if [ "$HTTP_CODE" = "200" ]; then
        log_message "OK - Nginx está rodando e respondeu HTTP 200"
    else
        log_message "ALERTA - Nginx está rodando, mas respondeu HTTP $HTTP_CODE"
    fi
else
    log_message "ALERTA - Nginx está parado"

    # Tenta reiniciar automaticamente
    log_message "Tentando reiniciar Nginx..."
    if systemctl restart nginx 2>/dev/null; then
        log_message "Nginx reiniciado com sucesso"
    else
        log_message "Falha ao reiniciar Nginx"
    fi
fi

# ---------------------- 2. VERIFICA PHP-FPM ----------------------
if [ -z "$PHP_SERVICE" ]; then
    log_message "❌ ALERTA - Nenhum serviço PHP-FPM encontrado"
else
    if systemctl is-active --quiet "$PHP_SERVICE"; then
        log_message "OK - $PHP_SERVICE está ativo"
    else
        log_message "ALERTA - $PHP_SERVICE está inativo"

        # Tenta reiniciar automaticamente
        log_message "Tentando reiniciar $PHP_SERVICE..."
        if systemctl restart "$PHP_SERVICE" 2>/dev/null; then
            log_message "$PHP_SERVICE reiniciado com sucesso"
        else
            log_message "Falha ao reiniciar $PHP_SERVICE"
        fi
    fi
fi

# ---------------------- 3. VERIFICA SOCKET DO PHP (opcional) ----------------------
PHP_SOCKET=$(grep -r "fastcgi_pass" /etc/nginx/sites-enabled/ 2>/dev/null | grep -o "unix:[^;]*" | head -1 | cut -d: -f2)

if [ -n "$PHP_SOCKET" ]; then
    if [ -S "$PHP_SOCKET" ]; then
        log_message "OK - Socket PHP existe: $PHP_SOCKET"
    else
        log_message "ALERTA - Socket PHP NÃO encontrado: $PHP_SOCKET"
    fi
fi

# ---------------------- 4. FINALIZA ----------------------
log_message "Health Check concluído"
log_message "========================================="

exit 0
