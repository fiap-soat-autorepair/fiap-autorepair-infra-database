# fiap-autorepair-infra-database

Terraform do banco de dados gerenciado (Azure SQL) do FIAP SOAT Tech Challenge, Fase 3 (ticket 49).

Cria um servidor Azure SQL com um banco gratuito por ambiente (`autorepair_hom` e `autorepair_prod`), gera as senhas e grava as connection strings no Key Vault compartilhado. O schema **não** mora aqui: ele continua no `db/init.sql` do repo da API, aplicado pelo deploy da API.

## Sumário

- [O que é criado](#o-que-é-criado)
- [Decisões](#decisões)
- [Pipeline](#pipeline)
- [Pré-requisitos](#pré-requisitos)
- [Rodando localmente](#rodando-localmente)
- [Ordem de provisionamento](#ordem-de-provisionamento)

## O que é criado

| Recurso | Nome | Observação |
|---|---|---|
| Resource group | `rg-autorepair-data` | |
| Servidor Azure SQL | `sql-autorepair-<sufixo>` | O sufixo aleatório existe porque o nome vira `<nome>.database.windows.net`, global na Azure |
| Bancos | `autorepair_hom`, `autorepair_prod` | Oferta gratuita (serverless, 32 GB, pausa sozinho; esgotada a cota do mês, pausa em vez de cobrar) |
| Firewall | `AllowAllWindowsAzureIps` (+ `allow-admin` opcional) | Ver decisão 3 |
| Segredos no Key Vault | `<env>-sql-admin-connection-string`, `<env>-sql-api-connection-string`, `<env>-sql-auth-connection-string` | Lidos pelo deploy da API e pela Function App |

Usuários de cada banco, criados pelo pipeline depois do `apply` (`scripts/create-app-users.sql`):

| Usuário | Permissão | Quem usa |
|---|---|---|
| `autorepair_api` | `db_datareader` + `db_datawriter` (sem DDL) | A API em execução |
| `autorepair_auth` | `SELECT` em `dbo.Customers (Id, Document, IsActive)`, concedido pelo `db/init.sql` da API | A function de autenticação por CPF |
| administrador do servidor | tudo | Só os pipelines: este (criar usuários) e o deploy da API (aplicar o schema) |

## Decisões

Propostas pelo assistente na sessão autônoma de 2026-12-26, **ainda não revisadas pelo usuário**. As decisões do refinamento (Azure SQL free, um banco por ambiente, `plan` na `develop` e `apply` na `main`) estão no backlog da API, ticket 49.

1. **Um servidor, dois bancos, um único estado.** A oferta gratuita é por banco (até 10 por assinatura), e o servidor não custa nada. Um estado por ambiente obrigaria a ter dois servidores ou a importar o servidor nos dois estados. Rejeitado: um servidor por ambiente, que dobra o que gerenciar sem isolar nada que importe num projeto acadêmico.
2. **Usuários de aplicação com o mínimo de permissão, criados por SQL no pipeline.** A API roda sem DDL, e a function só enxerga três colunas de uma tabela. O Terraform não tem como criar usuário de banco sem um provider de terceiros, então o pipeline roda um script idempotente com `azure/sql-action`. A permissão da function em `dbo.Customers` fica no `init.sql` da API, porque a tabela só existe depois que o deploy da API aplica o schema. Rejeitado: a API e a function usarem o administrador, como na Fase 2. É mais simples, mas qualquer vazamento da connection string da function daria escrita no banco inteiro.
3. **Firewall com a regra "serviços da Azure", sem rede privada.** O AKS e a Function App Flex Consumption saem por IPs da Azure que mudam. A regra `0.0.0.0` libera só tráfego de dentro da Azure, mas de **qualquer** assinatura: a proteção real é a senha. Rejeitado: private endpoint com VNet integration, que exige VNet, DNS privado e integração da function, com custo e complexidade fora do orçamento do crédito de estudante.
4. **Connection strings no Key Vault, não em segredos do GitHub.** O Key Vault é criado pelo bootstrap (repo `fiap-autorepair-infra-k8s`). O deploy da API e a Function App (por Key Vault reference) leem de lá, então nenhuma senha passa por um segredo copiado à mão. O timeout de conexão é de 60 s porque o banco gratuito leva até ~1 min para sair da pausa.
5. **Senhas só com letras e números (32 caracteres).** Elas entram em connection string e em literal SQL. Sem caracteres especiais, não há escape a errar em nenhum dos dois.

## Pipeline

`.github/workflows/terraform.yml`. Entra na Azure por OIDC (identidade gerenciada do bootstrap), sem senha guardada no GitHub.

| Evento | Jobs |
|---|---|
| PR para `develop` ou `main` | `Format and Validate`, `Plan` (sem environment, subject `pull_request`) |
| Push na `develop` | `Format and Validate`, `Plan (develop)` (environment `homologacao`) |
| Push na `main` | `Format and Validate`, `Apply` (environment `producao`): `terraform apply` e depois os usuários dos dois bancos |
| Manual (`workflow_dispatch`) | `plan`, ou `destroy` (só na `main`) para desligar tudo e parar de gastar crédito |

As senhas são publicadas como outputs mascarados dentro do próprio job de apply. Elas não passam de um job para outro porque o GitHub descarta outputs de job que contêm valores mascarados.

## Pré-requisitos

O [bootstrap](https://github.com/fiap-soat-autorepair/fiap-autorepair-infra-k8s/tree/develop/bootstrap) precisa ter rodado uma vez. Ele cria o estado remoto, o Key Vault e a identidade, e define as variáveis da organização que este pipeline usa:

`AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `SHARED_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT`, `KEY_VAULT_NAME`.

## Rodando localmente

Só para validar; o `apply` é do pipeline.

```bash
cd terraform
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
```

## Ordem de provisionamento

1. Bootstrap (`fiap-autorepair-infra-k8s/bootstrap`)
2. **Este repo** (banco)
3. `fiap-autorepair-infra-k8s` (cluster, gateway, chave do JWT)
4. `fiap-autorepair-auth-function` (lê a connection string `*-sql-auth-*` e a chave do JWT)
5. `fiap-autorepair-api` (aplica o schema com o administrador e sobe com `*-sql-api-*`)
