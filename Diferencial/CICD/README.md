# Opção B: CI/CD

## Objetivo

Implementar um pipeline básico de CI/CD utilizando GitHub Actions para automatizar o processo de entrega de uma aplicação PHP em um servidor Linux.

A proposta é garantir que cada alteração enviada para a branch principal passe por validações mínimas antes de ser disponibilizada em produção, reduzindo riscos de falhas durante o deploy.

## Estratégia de Deploy

O pipeline é acionado automaticamente a cada envio de código para a branch principal e segue o fluxo abaixo:

```text
Push → Testes → Build → Transferência → Implantação
```

Cada etapa possui uma responsabilidade específica:

* **Testes:** validação básica da aplicação antes da publicação.
* **Build:** preparação do artefato que será implantado no servidor.
* **Transferência:** envio dos arquivos para o ambiente de destino através de SSH/SCP.
* **Implantação:** atualização da aplicação e recarga dos serviços necessários.

Essa abordagem evita que alterações sejam copiadas manualmente para o servidor, tornando o processo mais previsível, reproduzível e auditável.

## Funcionamento

O workflow realiza inicialmente o checkout do código e prepara o ambiente de execução utilizando PHP 8.4.

>A implementação do pipeline encontra-se no arquivo `.github/workflows/deploy.yml`

Em seguida, são instaladas as dependências da aplicação e executada uma etapa de testes. Para fins deste desafio, essa etapa pode ser representada por um placeholder, mas em um cenário real seria comum executar ferramentas como PHPUnit ou testes específicos do framework utilizado.

Após a validação, é gerado um artefato compactado da aplicação, que é transferido para o servidor Linux utilizando uma conexão SSH autenticada por chave privada.

No servidor, o pacote é extraído no diretório da aplicação e os serviços necessários são recarregados para que a nova versão passe a atender as requisições.

## Segurança das Credenciais

Credenciais nunca devem ser armazenadas diretamente no repositório.

Para isso, utilizaria os GitHub Secrets para armazenar informações sensíveis como:

* `SERVER_HOST`
* `SERVER_USER`
* `SERVER_SSH_KEY`

Dessa forma, as credenciais permanecem criptografadas e são disponibilizadas apenas durante a execução do pipeline.

Essa abordagem reduz significativamente o risco de exposição acidental de senhas ou chaves privadas através do código-fonte, histórico de commits ou pull requests.

## Validação

O workflow foi validado utilizando uma VM Linux própria como destino de deploy.

Durante os testes, o GitHub Actions realizou autenticação via chave SSH, transferiu artefatos e executou comandos remotos com sucesso, confirmando o funcionamento da estrutura proposta.

## Considerações

A solução proposta atende aos requisitos do desafio ao automatizar testes, build e deploy utilizando GitHub Actions e SSH.

Em ambientes de produção reais, seria interessante complementar o pipeline com recursos adicionais, como análise estática de código, aprovações manuais, notificações, rollback automatizado e estratégias de atualização sem indisponibilidade.

Ainda que simplificado para fins do desafio, o pipeline proposto contempla todas as etapas solicitadas no enunciado: execução de testes, geração de artefato, transferência segura para o servidor e implantação automatizada da aplicação.
