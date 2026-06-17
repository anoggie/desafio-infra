# Parte 1: Linux e troubleshooting de problemas​

**Contexto Operacional:** O cliente reportou um erro HTTP 502 (Bad Gateway). O Nginx está recusando conexões e não há histórico de mudanças recentes no ambiente.

**Premissa de Investigação:** Um erro 502 indica que o Nginx não conseguiu obter uma resposta válida do serviço upstream. A investigação deve seguir o caminho inverso da requisição para identificar em qual camada ocorre a falha.

#### Diferenciação por Camadas

A investigação isolará cada componente do fluxo da requisição:

- Servidor Web (Nginx): validado através dos logs, status do serviço e teste de configuração (`nginx -t`). Erros nessa camada normalmente aparecem antes do encaminhamento para o backend.

- Aplicação (PHP-FPM): validada através do status do serviço, logs do PHP-FPM, disponibilidade do socket/porta e análise de consumo de recursos. Falhas nessa camada costumam gerar erros de conexão recusada ou timeout.

- Rede/Comunicação: validada verificando a existência do socket Unix ou conectividade TCP entre Nginx e PHP-FPM. Falhas nessa camada podem ocorrer por portas incorretas, sockets inexistentes, permissões ou regras de firewall.

---

## 1. Isolamento do Problema

O primeiro passo não é criar achismos sobre o estado do sistema, mas interrogar o Nginx para entender o motivo da falha de conexão com o backend.

**Comando:**
```bash
tail -n 50 /var/log/nginx/error.log
```
Aqui, buscamos o sintoma puro para definir o próximo 

`Connection refused / No such file...`: O backend está 'morto' ou não escuta no endereço correto.

`Permission denied`: Problema de permissão. O Nginx não tem acesso ao socket Unix do PHP.

`upstream timed out`: A comunicação funciona, mas a aplicação está travada (gargalo de processamento do código, do banco de dados ou de uma API externa).

## 2. Mapeamento de Comunicação

Se o Nginx relatar falha de conexão, precisamos confirmar onde ele está tentando se conectar e se o PHP-FPM concorda com esse endereço.

Comandos:
```bash
# 1. Identificar para onde o Nginx está enviando o tráfego:
grep -R "fastcgi_pass" /etc/nginx/sites-enabled/

# 2. Validar a existência do Socket ou Porta (exemplo Unix Socket e PHP 8.4)
ls -lah /run/php/php8.4-fpm.sock
```
Se o `fastcgi_pass` aponta para um socket (ex: /run/php/php-fpm.sock), mas o comando `ls` mostra que o arquivo não existe, significa que o serviço do PHP não inicializou corretamente ou crashou a ponto de perder o arquivo temporário de comunicação.

## 3. Validação Direta do PHP-FPM

Se o Nginx diz que não consegue falar com o PHP-FPM, testamos o PHP-FPM diretamente para isolar o culpado.

```bash
# Teste de conectividade física com o Socket Unix
ss -lpn | grep php

# Validação do status e logs internos do gerenciador de processos
systemctl status php8.4-fpm
journalctl -u php8.4-fpm -n 30 --no-pager
```
O comando `ss` permite verificar se o PHP-FPM está escutando na porta ou socket esperado. Caso não exista nenhum listener associado ao serviço, isso indica que o PHP-FPM não iniciou corretamente ou encerrou inesperadamente.

Em seguida, inspecionamos o `journalctl` buscando mensagens como `server reached pm.max_children setting`. Isso indica que o PHP-FPM está vivo, mas exauriu seus "workers" e não consegue aceitar nenhuma nova requisição.

## 4. Validação da Configuração do Nginx

Mesmo sem acesso ao histórico de mudanças, é importante verificar se a configuração carregada pelo Nginx está válida. Erros de sintaxe ou referências incorretas podem comprometer a comunicação com o backend e resultar em falhas de serviço.
```bash
nginx -t
```
Caso sejam encontrados erros, a saída do comando indicará o arquivo e a linha afetada, direcionando a correção da configuração.
## 5. Análise de Recursos Globais e Intervenção do SO (OOM Killer)

Se o processo do PHP-FPM desapareceu ou "morreu" sem deixar logs aparentes na aplicação, a causa mais comum é a saturação de memória RAM. O sistema operacional simplesmente "mata" o serviço.

```bash
# Fotografia atual da memória
free -h

# Busca por assassinatos de processos pelo Kernel:
dmesg -T | grep -i "Out of memory"
```
Se o Kernel disparou um evento `Out of memory: Killed process (php-fpm)`, o erro 502 ocorreu porque o Linux encerrou o processo do backend para evitar o travamento total do servidor.

## Possíveis causas identificadas durante a investigação

1. PHP-FPM indisponível ou encerrado inesperadamente.
2. Problemas de permissão no socket Unix utilizado pelo Nginx.
3. Timeout da aplicação ou dependências externas.
4. Exaustão de workers do PHP-FPM (pm.max_children).
5. Encerramento do processo pelo OOM Killer devido à falta de memória.

## Bônus: Script de Health Check

Para monitoramento proativo, foi desenvolvido um script que verifica periodicamente o status do Nginx e PHP-FPM, registrando alertas em log caso algum serviço esteja indisponível.

Este script foi desenvolvido com foco em **portabilidade** e **auto-recuperação**:

1. **Detecção automática do PHP-FPM**: Não depende de versões _hardcoded_, funcionando em qualquer ambiente com qualquer versão do PHP.

2. **Auto-recuperação**: Se um serviço estiver parado, o script tenta reiniciá-lo automaticamente antes de disparar o alerta.

3. **Validação de camadas**:
   - Serviço rodando? (systemctl)
   - Serviço respondendo? (HTTP 200)
   - Comunicação funcionando? (socket existe)

## Lições Aprendidas e Boas Práticas

| Ordem | Ação | Motivo |
|-------|------|--------|
| 1º | Logs do Nginx | O erro é reportado pelo Nginx, ele tem a informação mais precisa |
| 2º | Mapeamento da comunicação | Confirma se a configuração está correta |
| 3º | Status do PHP-FPM | Isola se o problema é no backend |
| 4º | Teste de configuração | Verifica se a configuração está íntegra |
| 5º | Recursos do sistema | Investiga causas externas (OOM, memória) |

### Prevenção de Futuros Incidentes

1. **Monitoramento proativo**: Implementar o `health_check.sh` com agendamento via cron
2. **Alertas**: Configurar notificações quando `pm.max_children` for atingido
3. **Log rotation**: Garantir que os logs não cresçam indefinidamente
4. **Teste de configuração**: Sempre usar `nginx -t` antes de recarregar
5. **Documentação**: Manter registro de intervenções para análise de padrões
