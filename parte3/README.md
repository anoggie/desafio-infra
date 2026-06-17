# Parte 3: Gerenciamento de Configuração com Puppet

## Contexto

Embora eu tenha mais experiência com **Ansible** e **Salt Stack** do que com **Puppet**, os conceitos fundamentais de Infraestrutura como Código são bastante semelhantes: definição de estado desejado, gerenciamento declarativo de recursos e idempotência. Com isso, consegui analisar a abordagem do Puppet focando nos conceitos e na sua forma de implementação.

## 1. Como organizaria um manifest Puppet para garantir que o Nginx esteja instalado, ativo e com uma configuração padrão em todos os servidores da frota?

Estruturaria a solução em um módulo dedicado ao Nginx, responsável por gerenciar os três componentes fundamentais do serviço:

- Instalação do pacote
- Gerenciamento do arquivo de configuração
- Controle do serviço.

A classe principal do módulo declararia os recursos `package`, `file` e `service`, garantindo que o Nginx esteja instalado, possua uma configuração padronizada e permaneça habilitado e em execução.

Utilizaria templates para gerar o arquivo `nginx.conf`, permitindo parametrizar valores como quantidade de _workers_, portas ou caminhos específicos sem precisar duplicar código.

Também definiria dependências explícitas entre os recursos. Exemplo:

- O arquivo de configuração depende da instalação do pacote;
- O serviço depende do pacote e da configuração;
- Alterações na configuração notificam o serviço para recarregar ou reiniciar quando necessário.

Para aplicar essa configuração na frota, utilizaria Node Classification ou uma estrutura baseada em Roles/Profiles. Dessa forma, a lógica do Nginx fica centralizada em um único módulo reutilizável, facilitando manutenção e reduzindo risco de divergência entre servidores.

## 2. Como o Puppet garante idempotência? O que acontece se o manifest rodar duas vezes num servidor já configurado?

O Puppet trabalha de forma declarativa: o manifest descreve o estado desejado do sistema, não os passos necessários para chegar até ele.

Durante a execução, o Puppet compara o estado atual da máquina com o catálogo gerado a partir dos manifests. Somente recursos que estejam fora do estado esperado são modificados.

Ou seja:

- Se o pacote Nginx não estiver instalado, ele será instalado;
- Se o arquivo de configuração estiver diferente do template definido, ele será atualizado;
- Se o serviço estiver parado, ele será iniciado.
- Se tudo já estiver conforme definido no catálogo, nenhuma ação será executada.

Isso garante a idempotência, portanto, executar o mesmo manifest repetidamente produz o mesmo resultado final sem gerar alterações desnecessárias.
Essa característica é especialmente importante em ambientes grandes, onde os agentes Puppet executam verificações periódicas para manter a infraestrutura em conformidade com o estado desejado.

## 3. Como lidaria com diferenças entre grupos de servidores? (Ex.: um grupo usa Nginx e outro LiteSpeed)

Para lidar com diferentes perfis de servidores, utilizaria a abordagem Roles/Profiles combinada com Hiera.

As roles representam a função de negócio de cada máquina. Por exemplo:

- `role::web_nginx`
- `role::web_litespeed`
- `role::api`
- `role::cache`

Cada role inclui apenas os módulos necessários para aquele tipo de servidor.

Já o Hiera seria utilizado para armazenar dados específicos de cada ambiente ou grupo de máquinas, como:

- Portas de escuta
- Caminhos de log
- Quantidade de workers
- Configurações de ambiente (produção, homologação ou desenvolvimento)

Essa separação entre código e dados evita duplicação de manifests e torna a solução mais escalável. Alterações operacionais podem ser realizadas apenas nos dados do Hiera, sem necessidade de modificar a lógica dos módulos.

Além disso, essa abordagem facilita a expansão da infraestrutura. Caso um novo grupo de servidores precise utilizar outro servidor web além de Nginx ou LiteSpeed, basta criar uma nova role reutilizando os mesmos padrões de organização.

## Bônus: Manifest simples

Como eu não possuía experiência prévia com Puppet, realizei alguns testes em uma VM Debian no meu ambiente para validar na prática os conceitos de gerenciamento declarativo, convergência e idempotência descritos anteriormente.

Manifest utilizado:
```puppet
package { 'nginx':
  ensure => installed,
}

file { '/tmp/puppet-test.txt':
  ensure  => file,
  content => "Arquivo gerenciado pelo Puppet\n",
}

service { 'nginx':
  ensure => running,
  enable => true,
  require => Package['nginx'],
}
```

Esse manifest possui três responsabilidades:

- Garantir que o pacote Nginx esteja instalado
- Criar um arquivo gerenciado pelo Puppet
- Garantir que o serviço Nginx esteja habilitado e em execução

#### Primeira execução

Antes da execução, removi o Nginx da máquina para validar o processo completo de instalação.

```bash
sudo puppet apply nginx.pp
```

Resultado
```bash
Notice: Compiled catalog for umbler-test.internal in environment production in 0.22 seconds
Notice: /Stage[main]/Main/Package[nginx]/ensure: created
Notice: /Stage[main]/Main/File[/tmp/puppet-test.txt]/ensure: defined content as '{sha256}b0ec464f240aa408c4349c38172574099fc6d11c32485228698f52c94cd9cdb3'
Notice: Applied catalog in 3.31 seconds
```

O Puppet detectou que o pacote não estava instalado e realizou a instalação automaticamente. Também criou o arquivo definido no manifest.

Teste de Idempotência

Ao executar o mesmo manifest novamente:

```bash
sudo puppet apply nginx.pp
```

Resultado
```bash
Notice: Compiled catalog for umbler-test.internal in environment production in 0.22 seconds
Notice: Applied catalog in 0.18 seconds
```

Observa-se que, na segunda execução, nenhum recurso foi criado ou modificado. O Puppet apenas validou que o estado atual da máquina já correspondia ao catálogo definido.

Nenhuma alteração adicional foi necessária, pois o estado atual já correspondia ao estado desejado definido no catálogo.

Esse comportamento demonstra a característica de idempotência do Puppet: múltiplas execuções produzem o mesmo resultado final sem gerar mudanças desnecessárias.

Os testes permitiram validar na prática os principais conceitos estudados durante a análise do Puppet: gerenciamento declarativo de recursos, convergência para o estado desejado e idempotência. Embora eu não tivesse experiência prévia com a ferramenta, a execução dos manifests demonstrou na prática um modelo bastante semelhante ao encontrado em outras soluções de configuração como Ansible e Salt Stack.

Como parte do processo de aprendizado, utilizei IA como ferramenta de apoio para acelerar a familiarização com a sintaxe do Puppet e construir os primeiros exemplos. Os manifests foram posteriormente executados, ajustados e validados manualmente em ambiente de testes, permitindo confirmar seu funcionamento e compreender na prática os conceitos de convergência e idempotência discutidos nesta análise.
