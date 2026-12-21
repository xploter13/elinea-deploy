# Fase 10 — Integração entre Hub, E-commerce e AI

O Hub lista vínculos da empresa ativa e consulta o Core novamente ao
abrir uma conta. Os endpoints de autenticação existentes aceitam o
contexto da conta em `site_id` (E-commerce) ou `tenant_id` (AI).
Os logins diretos continuam usando os contratos anteriores, incluindo
o slug do workspace na AI. A API proprietária valida conta, credenciais
e permissões. O E-commerce conclui o segundo fator antes de salvar a
sessão no Admin. Uma sessão existente em contexto diferente exige
uma escolha explícita.

Os destinos configurados no Hub recebem somente o ID público da conta.
O faturamento abre no Admin para a loja escolhida. No Site, a empresa
sugerida na contratação depende de confirmação da titularidade no Core.
O checkout usa o fluxo de autorização e confirmação já existente.

Remover um vínculo no Core bloqueia novas aberturas pelo Hub. Uma sessão
de produto continua regida pela API do produto. O acesso direto e a
contratação sem associação ao Hub continuam disponíveis. SSO permanece
uma evolução com contrato próprio.

## Alterações

- Hub, Admin E-commerce e SPA AI tratam a abertura por conta vinculada.
- SDK transporta a referência no corpo do login. A OpenAPI da AI
  documenta a seleção por slug ou ID.
- As APIs dos produtos validam o contexto sem alterar a autoridade
  das credenciais. O Site confirma a empresa com o Core antes de
  enviar a autorização de provisionamento.

## Verificações

- Core com 7 testes e 146 verificações, AI API com 32 e 146, e recorte
  de autenticação, tenancy e contratação do E-commerce com 25 e 160.
- SDK com 72 testes. Admin E-commerce com 40 e Site com 23. Hub com
  3 e SPA AI com 2. Builds das quatro aplicações passaram.
- Chromium com as três APIs em SQLite descartável. Foram verificados
  navegação Hub→AI e Hub→Admin, seleção da conta, sessão já aberta,
  segundo fator, faturamento, revogação no Core e acesso direto aos
  produtos com as chamadas ao Core bloqueadas no navegador.
- Checkout verificado separadamente no Chromium com Core real, planos
  e pagamento simulados. A empresa sugerida foi selecionada após a
  autenticação e a autorização seguiu no corpo da requisição.

A validação é local. A Fase 11 trata do Site institucional.
