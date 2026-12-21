# Fase 9 — SPA Elínea AI

O projeto `elinea-ai-spa` tem repositório local independente em `develop`.
O painel usa Nuxt, Vue, `@elinea/ui/painel` e `@elinea/sdk/ai`.
A URL padrão local da API é `http://127.0.0.1:8180/api/v1`.

| Tela | Contrato utilizado |
| --- | --- |
| Entrar e sair | `POST /auth/login` e `POST /auth/logout` |
| Visão geral e restauração de sessão | `GET /auth/me` |
| Membros | `GET /tenant/members` com paginação, filtro de papel e ordem |
| Configurações | `GET /tenant` e `PATCH /tenant/settings` para idioma e fuso horário |

A API AI autoriza o workspace, a leitura de membros e a alteração de
preferências. A sessão é própria da AI e pode ser restaurada na mesma aba.
O Hub pode usar o endereço público da SPA como destino de uma conta AI
vinculada. Agentes, campanhas, leads e operações comerciais ficam para
quando os respectivos contratos estiverem disponíveis.

## Arquivos e validação

- A SPA contém páginas, sessão, componentes do painel e testes das URLs
  da API e da validade da sessão.
- Build, geração estática, typecheck e dois testes Node passaram.
- A suíte da API AI passou com 31 testes e 139 verificações.
- Teste no Chromium com API AI real e SQLite descartável cobriu login,
  revogação, preferências, validação de fuso, papéis, paginação, filtro,
  isolamento entre dois workspaces e navegação móvel.

O aceite é local. A Fase 10 trata da integração entre as aplicações.
