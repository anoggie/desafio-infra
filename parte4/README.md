# Parte 4: E-mail e Deliverability (Exim)

**Contexto Operacional:** O cliente informa que os e-mails enviados pelo site estão chegando na pasta de spam ou não estão sendo entregues aos destinatários.

**Premissa de Investigação:** Um problema de entregabilidade pode ocorrer em diferentes camadas do fluxo de envio. Antes de assumir que a causa é reputação, blacklist ou configuração DNS, o primeiro passo é identificar em qual etapa a mensagem está sendo rejeitada ou penalizada.

#### Diferenciação por Camadas

A investigação deve isolar cada componente envolvido no envio:

- **MTA (Exim):** verificar se a mensagem foi aceita para envio, processada corretamente e entregue ao servidor remoto.
- **Autenticação DNS:** validar SPF, DKIM, DMARC e PTR/rDNS para confirmar a legitimidade do remetente.
- **Reputação do IP:** identificar bloqueios em RBLs, histórico de spam ou baixa reputação junto aos provedores.
- **Servidor destinatário:** analisar as respostas SMTP retornadas por Gmail, Outlook ou outros provedores para identificar rejeições ou limitações.

## 1. Análise dos Logs do Exim

Começaria pelos logs do Exim para entender o que aconteceu com a mensagem após o envio.

```bash
tail -f /var/log/exim_mainlog
```

Se eu tiver o ID da mensagem, utilizaria:

```bash
exigrep <MESSAGE_ID> /var/log/exim_mainlog
```

O objetivo é verificar se o Exim aceitou a mensagem, se houve tentativa de entrega e qual resposta foi retornada pelo servidor remoto. Nessa etapa procuro principalmente códigos SMTP 4xx e 5xx, mensagens de bounce retornadas pelo servidor de destino, falhas de autenticação (SPF/DKIM) e indícios de bloqueios ou problemas de reputação.

Também verificaria se existem mensagens acumuladas na fila:

```bash
exim -bp
```

Uma fila crescente pode indicar problemas de entrega, rejeições pelos destinatários ou dificuldades de comunicação com servidores remotos.

## 2. Validação das Configurações DNS

Validaria SPF, DKIM, DMARC e PTR/rDNS, pois esses registros são utilizados pelos provedores para confirmar a legitimidade do remetente. Por exemplo:

```bash
dig TXT dominio.com
```
para consultar o registro SPF configurado para o domínio.

```bash
dig TXT selector._domainkey.dominio.com
```
para DKIM:

```bash
dig TXT _dmarc.dominio.com
```
para DMARC:

Também verificaria o DNS reverso:

```bash
dig -x IP_DO_SERVIDOR
```
Além da existência dos registros, eu confirmaria se existe alinhamento entre hostname, PTR/rDNS e o nome apresentado pelo servidor durante o HELO/EHLO., já que inconsistências costumam impactar negativamente a entregabilidade.

Falhas nessas configurações costumam impactar diretamente a reputação do domínio e aumentar a probabilidade de rejeição ou classificação como spam.

## 3. Verificação de Blacklists e Reputação

Os próprios logs do Exim podem indicar bloqueios por reputação, com mensagens citando **Spamhaus**, **Barracuda** ou outras **RBLs** _(Real-time Blackhole Lists)_.

Além dos logs, consultaria serviços como **MXToolbox**, **Spamhaus** e **Barracuda** para confirmar a listagem e identificar o motivo do bloqueio.

O mais importante nessa etapa não é apenas remover o IP da blacklist, mas identificar a causa raiz do problema, como envio abusivo, contas comprometidas ou formulários explorados.

## 4. Diferenciação entre problema de configuração e reputação

Se os logs mostrarem falhas de SPF, DKIM, DMARC, PTR ou erros SMTP relacionados à autenticação, provavelmente trata-se de um problema de configuração.

Por outro lado, quando todas as validações estão corretas e mesmo assim as mensagens são rejeitadas ou entregues em spam, os indícios apontam para reputação do IP ou do domínio.

A principal diferença é que problemas de configuração costumam gerar erros objetivos e reproduzíveis, enquanto problemas de reputação dependem da avaliação realizada pelos provedores de destino.

## 5. Comunicação com o cliente durante a investigação

Manteria o cliente informado sobre o andamento da análise sem utilizar termos excessivamente técnicos.

> Estamos verificando o fluxo de entrega dos e-mails para identificar em qual etapa ocorre o problema. A análise inclui tanto as configurações do domínio quanto as respostas dos provedores que recebem as mensagens. Assim que identificarmos a causa, informaremos as correções necessárias e os próximos passos.

Dessa forma, o cliente acompanha a investigação de forma clara, mesmo sem conhecimento técnico sobre infraestrutura de e-mail.