# Fase 8 — Elínea Hub

## Entrega

O `elinea-hub-spa` é um repositório local independente em `develop`, com
Nuxt SPA, Vue, `@elinea/ui/painel` e `@elinea/sdk/core`. A API Core é a
fonte de identidade, empresas, membros e vínculos. O contexto da empresa
persiste por aba e é revalidado ao restaurar a sessão.

O portal entrega visão geral, contas vinculadas, exploração do E-commerce,
gestão de membros para proprietários e consulta da conta. Assinaturas e
financeiro encaminham para o faturamento do E-commerce quando há loja
vinculada e URL configurada. Contratação, entrada em produto e suporte
dependem de destinos disponíveis no ambiente. O Hub usa referências de
contas do Core, enquanto status comercial, permissões do produto e
cobrança permanecem nas APIs proprietárias. SSO e o painel operacional da
AI pertencem a fases posteriores.

## Arquivos

- Novo app Nuxt, páginas e componentes de portal em `elinea-hub-spa/app`.
- Sessão e carregamento por empresa em `app/composables`. Links de saída
  autorizados pela configuração pública em `app/utils/destinations.ts`.
- Configuração, lockfile, instruções de execução e testes de destinos no Hub.
- Correção no formulário e no teste do checkout do Site para preservar a
  empresa durante a atualização dos planos.

## Verificações

- Hub com build, geração estática, typecheck e dois testes Node aprovados.
- Chromium com Core real em SQLite descartável. Login e expiração, seleção
  e restauração da empresa, ausência de dados da empresa anterior durante
  uma falha, nova tentativa, permissão de proprietário, remoção/inclusão
  de membros, faturamento, oferta de E-commerce e navegação móvel.
- Site com build e 23 testes Node aprovados. No Chromium móvel, com Core
  real e planos e pagamento simulados, o checkout enviou a autorização da
  empresa após atualizar os planos. A autorização permaneceu no corpo da
  requisição.

A entrega foi validada localmente. A Fase 9 é a SPA da AI, limitada às
capacidades reais da API.
