# Parte 2: Provisionamento automático com Shell Script

## Visão Geral

Este script Bash automatiza a criação de ambientes de hospedagem compartilhada em servidores Linux com Nginx e PHP-FPM.

A solução foi desenvolvida para atender aos requisitos do desafio técnico, simulando o provisionamento de novos clientes em uma infraestrutura de hospedagem compartilhada.

>Durante o desenvolvimento foram utilizadas ferramentas de IA como apoio para consulta de sintaxe Bash, revisão de código e validação de abordagens.
A definição da arquitetura da solução, decisões técnicas, implementação, testes, validação em ambiente real e documentação foram realizadas por mim.

## Evidências de Validação

O script foi executado em ambiente Linux real utilizando o domínio **anoggie.net**.

Validações realizadas:

- Criação automática do usuário Linux.
- Criação da estrutura public_html.
- Geração e ativação do virtual host Nginx.
- Validação da configuração com nginx -t.
- Reload controlado do serviço Nginx.
- Execução repetida para validação da idempotência.
- Teste HTTP utilizando curl --resolve.
- Execução de PHP via PHP-FPM através de página phpinfo().

## Requisitos Atendidos

| Requisito | Implementação | Status |
|-----------|---------------|--------|
| Criar usuário Linux derivado do domínio | Função `dominio_para_usuario()` | ✅ |
| Criar estrutura `/home/usuario/public_html` | `mkdir -p` com permissões adequadas | ✅ |
| Gerar virtual host Nginx | Template com variáveis dinâmicas | ✅ |
| Ativar virtual host | Link simbólico para `sites-enabled` | ✅ |
| Validar Nginx antes de recarregar | `nginx -t` com verificação de retorno | ✅ |
| Recarregar apenas se config for válida | Condicional com `systemctl reload` | ✅ |
| Registrar tudo em log | Função `log()` com timestamp | ✅ |
| Ser idempotente | Verificações de existência antes de criar | ✅ |

---

## Pré-requisitos do Sistema

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install -y nginx php8.4-fpm

# Verificar versões
nginx -v        # nginx/1.18.0 ou superior
php -v          # PHP 8.4.21 ou superior
```

## Configuração do Nginx

- Diretório de configurações disponíveis: `/etc/nginx/sites-available/`
- Diretório de configurações ativas: `/etc/nginx/sites-enabled/`
- Grupo padrão do Nginx: `www-data`
- Socket PHP-FPM: `/var/run/php/php8.4-fpm.sock`

## Permissões de Execução
```bash
chmod +x cria_ambiente.sh
sudo ./cria_ambiente.sh <dominio>
```

## Estrutura do Script
```bash
provisionar_ambiente.sh
│
├── Segurança de execução & Configurações
│   ├── set -euo pipefail
│   └── Variáveis de ambiente (LOG_FILE, NGINX_*, BASE_HOME)
│
├── Funções Auxiliares
│   ├── log()                  - Registra mensagens com timestamp
│   ├── erro()                 - Registra erro e encerra script
│   ├── dominio_para_usuario() - Sanitiza domínio para nome de usuário
│   └── check_root()           - Verifica se é root
│
├── Validação de Argumentos
│   ├── Verifica $# (número de argumentos)
│   └── Define variáveis (DOMINIO, USUARIO, caminhos)
│
├── Etapa 1: Criar Usuário
│   ├── Verifica existência (id)
│   └── Cria com useradd -m -d -s -U
│
├── Etapa 2: Estrutura de Diretórios
│   ├── Verifica existência     (-d)
│   ├── Cria public_html        (mkdir -p)
│   ├── Aplica permissões       (chown, chmod)
│   └── Cria index.php de exemplo
│
├── Etapa 3: Virtual Host Nginx
│   ├── Verifica existência     (-f)
│   └── Gera arquivo .conf com template
│
├── Etapa 4: Ativar Virtual Host
│   ├── Verifica link simbólico (-L -e)
│   └── Cria link               (ln -s)
│
├── Etapa 5: Validar e Recarregar
│   ├── Executa nginx -t
│   └── Se OK: systemctl reload nginx
│
└── Finalização
    ├── Resumo da configuração
    └── Exit 0
```
## Uso
```bash
sudo ./cria_ambiente.sh <dominio>
# Exemplo: sudo ./cria_ambiente.sh meusite.com.br
```
## Principais Decisões Técnicas
#### Conversão de Domínio para Usuário

```bash
dominio_para_usuario() {
    echo "$1" | tr '.' '_' | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_]//g'
}
```
- Substitui . por _ (usuários Linux não aceitam pontos)
- Remove caracteres especiais (segurança)

#### Permissões

- Home: 711 (drwx--x--x) - Nginx precisa apenas atravessar
- public_html: 755 (drwxr-xr-x) - Nginx precisa ler e executar

#### Validação do Nginx

- nginx -t antes de recarregar

- Se falhar, script aborta e não recarrega (segurança)

#### PHP-FPM

- Socket configurado para PHP 8.4: /var/run/php/php8.4-fpm.sock

## Idempotência

| Recurso | Verificação | Comportamento |
|----------|-------------|---------------|
| Usuário Linux | `id "$USUARIO"` | Não recria se existir |
| Diretório web | `-d "$PUBLIC_HTML"` | Não recria se existir |
| Virtual Host | `-f "$CONF_FILE"` | Não sobrescreve configuração existente |
| Link simbólico | `-L "$ENABLED_LINK"` | Não recria se existir |

>Observação: a implementação evita recriação de recursos existentes, porém não realiza reconciliação de configurações previamente alteradas manualmente. Ou seja, o script é idempotente, mas não possui comportamento declarativo semelhante a ferramentas como Ansible.
## Testes Realizados

**Teste 1**: Primeira Execução

```bash
sudo ./provisionar_ambiente.sh anoggie.net
```

Todos os passos executados com sucesso

**Teste 2**: Segunda Execução (Idempotência)

```bash
sudo ./cria_ambiente.sh anoggie.net
```

Todas as etapas puladas, nenhum erro

**Teste 3**: Acesso ao Site

```bash
curl --resolve anoggie.net:80:127.0.0.1 http://anoggie.net/
```

Página `phpinfo() exibida corretamente

## Tratamento de Erros

`set -euo pipefail`: Para o script em qualquer erro

Verificações antes de cada ação (idempotência)

`nginx -t` falha -> script aborta sem recarregar

Todos os erros registrados no log

## Limitações e Melhorias Futuras

Esta implementação foi desenvolvida para atender aos requisitos do desafio técnico e prioriza simplicidade e clareza operacional.

Possíveis evoluções:

- Detectar automaticamente a versão instalada do PHP-FPM.
- Implementar HTTPS automático com Let's Encrypt.
- Gerenciar permissões ACL para ambientes mais complexos.
- Atualizar configurações existentes do Nginx em vez de apenas preservá-las.
- Adicionar rollback automático caso alguma etapa falhe após a criação do usuário.
- Integrar com DNS ou APIs de provisionamento.
