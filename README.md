# Teste Técnico - Umbler

## Estrutura do Repositório

```text
parte1/        -> Shell Script e Monitoramento
parte2/        -> Provisionamento Automatizado
parte3/        -> Gerenciamento de Configuração com Puppet
parte4/        -> Perguntas Conceituais
Diferencial/
├── Docker/    -> Desafio A
└── CICD/      -> Desafio B
```

## Decisões Tomadas

Procurei priorizar soluções simples, reproduzíveis e próximas de cenários reais de administração de sistemas.

Ao longo do desafio, optei por documentar não apenas as respostas, mas também os testes feitos para validar os comportamentos descritos. Sempre que possível, executei os exemplos em ambiente próprio para confirmar o funcionamento das soluções antes de documentá-las.

Na parte de Puppet, embora eu não possuísse experiência prévia com a ferramenta, aproveitei conhecimentos anteriores em Ansible e Salt Stack para compreender rapidamente os conceitos equivalentes. Fiz o uso de IA como ferramenta de apoio para acelerar o aprendizado da sintaxe e construção dos primeiros manifests, realizando posteriormente validações práticas em ambiente de testes para confirmar seu comportamento.

## O que foi validado

### Parte 1

* Execução do script de monitoramento
* Geração de logs
* Tratamento básico de indisponibilidade do serviço

### Parte 2

* Execução do script de provisionamento
* Instalação e configuração dos componentes previstos
* Geração de logs de execução

### Parte 3

* Instalação do Puppet em ambiente Debian
* Execução de manifests
* Teste prático de convergência e idempotência

### Parte 4

* Raciocínio em torno da análise de logs do Exim para identificação de falhas de entrega
* Validação de registros DNS (SPF, DKIM, DMARC, PTR/rDNS)
* Verificação de blacklists e reputação do IP
* Diferenciação entre problemas de configuração e reputação
* Estratégia de comunicação com cliente não técnico

### Diferencial A — Docker

* Ambiente executado com Docker Compose
* Integração entre Nginx, PHP-FPM e MariaDB validada
* Acesso ao `phpinfo()` através do navegador
* Persistência de dados configurada através de volume Docker

### Diferencial B — CI/CD

* Workflow desenvolvido utilizando GitHub Actions
* Validação do fluxo de autenticação via SSH
* Transferência de artefatos para uma VM Linux de testes
* Execução de comandos remotos durante o processo de deploy

## O que eu faria diferente com mais tempo

Alguns pontos que poderiam ser evoluídos caso o escopo permitisse maior aprofundamento:

* Estruturar o exemplo de Puppet utilizando módulos completos, Roles/Profiles e Hiera.
* Adicionar testes automatizados para os scripts das Partes 1 e 2.
* Expandir o ambiente Docker com variáveis de ambiente externas e health checks.
* Implementar uma estratégia de rollback no pipeline de CI/CD.
* Adicionar validações automatizadas e análise estática de código no workflow.

## Considerações Finais

O principal objetivo durante a execução do desafio foi demonstrar raciocínio operacional, automação e preocupação com validação prática das soluções propostas.

Sempre que possível, procurei executar e testar os exemplos em ambiente próprio, utilizando a documentação apenas como complemento do processo de aprendizado e validação.
