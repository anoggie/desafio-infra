# Opção A: Docker

## Objetivo

Criar um ambiente de desenvolvimento local utilizando Docker Compose contendo:

- Nginx
- PHP-FPM
- MariaDB

Além disso:

- O Nginx deve servir um arquivo index.php contendo phpinfo()
- Os dados do MariaDB devem persistir entre reinicializações através de um volume Docker

## Funcionamento

A arquitetura foi organizada da seguinte forma:

```bash
Cliente -> Nginx -> PHP-FPM
``` 

O Nginx recebe as requisições HTTP e encaminha os arquivos PHP para o container PHP-FPM através da rede interna criada automaticamente pelo Docker Compose.

O MariaDB é executado em um container separado, permitindo que a aplicação utilize um banco de dados persistente sem depender de serviços instalados no host.

## Persistência de Dados

Para garantir a persistência dos dados do banco de dados entre reinicializações dos containers, foi utilizado um volume nomeado:

```yml
volumes:
  mariadb_data:
```

Esse volume é montado em `/var/lib/mysql`, que é o diretório padrão utilizado pelo MariaDB para armazenar seus dados.

## Validação

A solução foi validada em uma VM Debian utilizando Docker Compose.

Inicialização do ambiente

```bash
sudo docker compose up -d
```

Verificação dos containers

```bash
sudo docker compose ps
```

Resultado
```bash
NAME                    IMAGE                STATUS
diferencial-mariadb-1   mariadb:11           Up
diferencial-nginx-1     nginx:1.27-alpine    Up
diferencial-php-1       php:8.4-fpm-alpine   Up
```

Após a inicialização dos serviços, foi possível acessar a aplicação através do navegador em ```http://localhost:8080```

A página exibiu corretamente o resultado do `phpinfo()`, validando a integração entre Nginx e PHP-FPM.

## Observações

Durante os testes utilizei o mapeamento `8080:80`, pois a porta 80 da máquina de testes já estava sendo utilizada por uma instalação local do Nginx. Em um ambiente sem conflitos, o mapeamento poderia ser realizado diretamente em `80:80`.

Os testes confirmaram o funcionamento dos três serviços, a integração entre Nginx e PHP-FPM e a persistência dos dados do MariaDB através de volume Docker.
