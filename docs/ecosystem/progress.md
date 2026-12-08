# Progresso e retomada

## Estado atual

- Fase 1 concluída: nove repositórios inspecionados, baseline executado e plano registrado.
- Fase 2 concluída: renomeações locais e referências validadas, histórico/remotos preservados; ver `phase-02-reorganization.md`.
- Fase 3 concluída para a biblioteca: 28 componentes Painel, tema opt-in, 25 testes e builds UI/Storefront/Site aprovados; ver `phase-03-ui.md`. Validação visual ocorre na migração do Admin (Fase 5).
- Fase 4 concluída para a biblioteca: clientes independentes, 29 serviços extraídos, 62 testes/typecheck/build/lint aprovados; ver `phase-04-sdk.md`.
- Fase 5 concluída. O usuário confirmou o aceite visual da Gestão e os resultados finais estão na [matriz de aceite](phase-05-consumers.md#aceite-final-da-fase-5). Histórico da migração: Admin migrado para UI/SDK, layout compartilhado, 40 testes e comparação PNG idêntica em três cenários da tela de Clientes. Typecheck tem 28 diagnósticos anteriores (baseline 75). Gestão com adapters HTTP/auth, 14 componentes compartilhados e 39 testes; ainda há recursos pendentes. Site/Storefront aguardam ajustes restantes; ver `phase-05-consumers.md`.
- Fase 6 concluída. Core e SDK implementados, com suíte da API aprovada em PostgreSQL 17.12. Consulte [o relatório da Fase 6](phase-06-core.md).
- Fases 7–13 ainda não iniciadas.
- Produção e remotos não foram alterados.

## Cuidados obrigatórios

- Preservar os dois arquivos `AD` preexistentes do `elinea-site`.
- Não recriar `elinea-ai-agents`: diretório residual removido por instrução explícita do usuário. Preservar os volumes Docker existentes; mounts apontam para `elinea-ai-api`.
- Não confundir baseline falha com regressão. Consultar `phase-01-diagnosis.md`.
- Não remover contratos legados de pacotes nem migrar assinatura/identidade sem transferência explícita da fonte oficial.
- Documentação central versionável fica neste repositório; o workspace continua multirepo.

## Relatório da Fase 1

Objetivo: diagnóstico antes de código. Projetos: os nove existentes. Alterações: somente documentação/inventários deste diretório. Componentes/serviços migrados: nenhum. Dependências atualizadas: nenhuma. Arquivos removidos: nenhum. Builds: SDK, UI, Admin, Gestão, Storefront, Site e assets da API executados. Testes: PHPUnit/Vitest/Node conforme matriz do diagnóstico. Bloqueios: sockets no host contornados por container isolado para SSR; problemas preexistentes de testes/manifests/CRLF registrados. Próxima etapa: reorganização local com preservação de histórico.


## Confirmação de nomenclatura

O usuário confirmou que `elinea-ai-agents` foi renomeado para `elinea-ai-api`.
A API já está no diretório oficial. Referências de módulo do editor foram
ajustadas para `elinea-ai-api.iml`. O diretório residual antigo é somente um
cuidado de compatibilidade dos mounts Docker, sem repositório independente.


## Última validação

- UI: 26 testes, build e lint aprovados.
- SDK: 62 testes, typecheck/build/lint aprovados.
- Admin: 40 testes e build aprovados; typecheck registra 28 diagnósticos anteriores (baseline 75).
- Gestão: 39 testes e build aprovados; typecheck registra 9 diagnósticos anteriores (baseline 55).
- Browser: Admin/Clientes e Gestão/Usuários comparados nos três cenários de tema/resolução;
  última execução teve zero pixels diferentes em todas as seis comparações.
- Infraestrutura: sete testes de governança/renomeação aprovados.
- Fase 5 permanece em andamento. Próximos recursos: widgets exclusivos, layout/tema e
  repositório financeiro da Gestão; concluir Site/Storefront antes de iniciar Core.


## Remoção do diretório antigo de AI — 2026-11-25

Por instrução explícita do usuário, o diretório `elinea-ai-agents` foi removido.
Continha apenas três diretórios vazios, criados pelo bind mount de um Nginx parado.
O container Nginx foi recriado sem iniciar, mantendo seu estado parado, com o bind
mount correto em `elinea-ai-api/docker/nginx/default.conf`. Nenhum volume de dados
foi removido, e os demais serviços continuaram em execução. Os identificadores
legados dos recursos Docker permanecem para compatibilidade dos dados locais.


## Sincronização GitHub — 2026-11-25

Trabalho das fases 1–5 preparado para publicação em `develop`, preservando `master` como produção. A fase 5 continua parcial, conforme os relatórios existentes. A política consta nos AGENTS.md dos nove repositórios e em [github-branches.md](github-branches.md). O Deploy incorporou as correções remotas de produção sem executar deploy. O histórico local divergente com credenciais foi preservado somente em arquivo local; os previews preexistentes do Site não entraram nos commits. A afirmação anterior de que remotos não foram alterados descreve o estado antes desta sincronização autorizada.

Publicação concluída nos nove repositórios e 18 referências remotas verificadas com `git ls-remote`, comparadas aos commits locais. Evidência: [snapshot GitHub](baseline/github-branches-20261125.json), anterior ao commit final deste relatório. `master` e `develop` criadas no AI; `develop` criada no Deploy. Nenhuma `master` existente foi alterada remotamente e nenhum deploy foi executado. Os dois previews AD do Site continuam intactos no índice local. Testes desta sincronização: UI 26, SDK 62, nove arquivos Node do Admin, três da Gestão, oito testes Python de infraestrutura aprovados. Admin/Gestão não têm script npm test; suas suítes foram executadas diretamente pelo runner Node. Builds e demais limitações permanecem registrados nos relatórios das fases anteriores.


## Retomada da Fase 5 — financeiro (2026-11-25)

Repositório financeiro da Gestão migrado para o SDK, preservando imports locais,
contratos, cálculos e comportamento. Evidência:
[phase5-gestao-finance-sdk.json](baseline/phase5-gestao-finance-sdk.json).
SDK: 64 testes/typecheck/build/lint aprovados. Gestão: 39 testes/build aprovados;
typecheck mantém nove diagnósticos históricos, sem novos pares arquivo/código.
A comparação visual não foi executada nesta sessão (socket Docker inacessível e
Chromium ausente); componentes, layout e tema continuam inalterados e pendentes.
Próximo trabalho: widgets e layout/tema da Gestão com validação de equivalência;
concluir revisão e ajustes Site/Storefront antes do Core. A Fase 5 continua aberta.


## Retomada da Fase 5 — UI da Gestão (2026-11-25)

Widgets, AppShell e tema da Gestão agora consomem o UI oficial, preservando
adapters, navegação, tipografia e regras da aplicação. A implementação está
integrada; aceite visual da rodada permanece pendente. Evidência:
[phase5-gestao-ui.json](baseline/phase5-gestao-ui.json).

Checks: UI 32 testes/typecheck/build, Gestão 39 testes/build e Admin 40 testes/build
aprovados. Lint UI sem erros, com 20 warnings. Typecheck da Gestão mantém os nove
diagnósticos anteriores, sem novos pares arquivo/código. Paridade SSR/CSS: 31 checks.
Sem Chromium ou acesso a Docker; download falhou por DNS. Essa comparação
estrutural não substitui o navegador. Build anterior em
`/tmp/elinea-gestao-ui/build-before` para a próxima comparação visual.

Próximo trabalho: executar aceite visual da Gestão, revisar Site/Storefront e
resolver as divergências remanescentes de contratos antes de iniciar Core.
Sem dependências novas, publicação, alteração de banco ou deploy nesta rodada.


## Retomada da Fase 5 — Site/Storefront (2026-11-27)

Site usa o SDK para planos, termos e contratação pública. Storefront usa o SDK
para recuperação de senha pelo Nitro, mantendo sua identidade visual e contextos.
Evidência: [phase5-public-consumers.json](baseline/phase5-public-consumers.json).
SDK: 68 testes/typecheck/build/lint aprovados; Site: 22 testes/typecheck/build (38
rotas estáticas) aprovados; Storefront: 31 testes sem sockets/typecheck/build
aprovados. Regressão dos painéis: Admin 40 testes e Gestão 39 aprovados.

Templates/estilos do Site preservados e nenhum arquivo visual do Storefront
alterado. Chamadas locais BFF e carregamento de assets permanecem nas aplicações.
Typechecks Site/Storefront passaram antes e depois. Mantidos os previews AD.
A fase continua aberta: falta navegador da Gestão e suítes SSR com sockets,
bloqueadas nesta sessão por permissões de rede/Docker. Sem Core ou publicação.

## Retomada da Fase 5 — SSR do Storefront

As cinco suítes SSR do Storefront passaram com 17 cenários usando o Nitro
compilado e uma API fictícia em memória. A fixture de catálogo agora fornece
o número de WhatsApp no campo esperado, resolvendo as duas falhas da baseline.
A comparação visual da Gestão permanece pendente. Consulte os comandos e
limites em [phase-05-consumers.md](phase-05-consumers.md#aceite-ssr-do-storefront).

## Retomada da Fase 5 — typecheck dos painéis

Os diagnósticos TypeScript do Admin e da Gestão foram corrigidos e os
dois comandos de typecheck passaram. O aviso do plugin Vue Router/Volar
continua registrado. A validação visual da Gestão segue pendente.
Consulte [os resultados](phase-05-consumers.md#typecheck-do-admin-e-da-gestão).


## Encerramento da Fase 5

O usuário confirmou a validação visual da Gestão em seu ambiente.
A [matriz de aceite](phase-05-consumers.md#aceite-final-da-fase-5) consolida
a confirmação e os checks registrados de Admin, Gestão, Storefront e Site.
A próxima etapa é a Fase 6, API Core. Restam oito fases.

## Início da Fase 6

O Core tem repositório próprio e entrega local de sessão, empresas, catálogo,
assinaturas e direitos de acesso. Cinco testes PHP e 69 testes do SDK passaram.
Os contratos administrativos HTTP já estão disponíveis no SDK.
A validação em PostgreSQL foi concluída na rodada de aceite abaixo.


## Aceite da Fase 6 em PostgreSQL

A suíte do Core passou em PostgreSQL 17.12 com 7 testes e 136 verificações.
A instância descartável foi encerrada ao fim da execução. Consulte
[o relatório da Fase 6](phase-06-core.md#aceite-em-postgresql).
A próxima etapa é a Fase 7, integração da Gestão com o Core.

## Aceite local da Fase 7

A Gestão passou a consumir os contratos administrativos do Core para
empresas, usuários, catálogo, assinaturas e auditoria. A sessão de operador
é independente da sessão do E-commerce. A Gestão passou em 40 testes,
build, geração estática, typecheck e teste no Chromium com a API real.
Consulte o [relatório da Fase 7](phase-07-gestao.md).
A próxima etapa é a Fase 8, Hub. Restam seis fases.

## Revisão do Core antes da Fase 8

O Core usa o schema MySQL local do E-commerce com tabelas e histórico de
migrations `core_`. A Gestão opera vínculos com lojas e tenants da AI.
O E-commerce continua responsável pelos planos, assinaturas e cobrança.
A inclusão de um vínculo é idempotente, e sua transferência entre
empresas exige remoção e novo cadastro auditados.

A suíte do Core passou em SQLite e MySQL 8.4.7 com 6 testes e 120
verificações em cada banco. No MySQL descartável, as tabelas legadas
simuladas foram preservadas e os comandos de limpeza foram bloqueados.
No MySQL legado local, foram aplicadas somente as migrations do Core.
A estrutura de `users`, `plans`, `subscriptions` e `migrations` foi
conferida antes e depois da execução.

Na Gestão, passaram os 40 testes, o build e o typecheck. No Chromium,
o operador vinculou e removeu referências dos dois produtos, consultou
a auditoria e encerrou a sessão usando o Core no MySQL local.

## Vínculo automático após provisionamento

O proprietário autoriza o produto para uma empresa do Core. O E-commerce
reserva a autorização no checkout e confirma o vínculo após provisionar
a loja. A AI reserva no comando interno de criação do tenant e confirma
após salvar a conta. As confirmações têm chaves separadas por produto e
pendências persistidas para reprocessamento. O Site oferece a seleção
da empresa quando a URL do Core está configurada.

## Aceite local da Fase 8 — Hub

O Hub foi criado em repositório independente e usa o SDK Core e o Painel
do UI. A validação no Chromium com Core real cobriu sessão, troca de
empresa, isolamento, gestão de membros e uso em tela móvel. O checkout
do Site preserva a autorização durante a atualização dos planos.
Consulte o [relatório da Fase 8](phase-08-hub.md). A próxima fase é a AI.

## Aceite local da Fase 9 — SPA Elínea AI

A SPA AI usa o SDK oficial e o Painel do UI. Foram validados o login por
workspace, a restauração e revogação da sessão, as permissões de leitura
e edição, a paginação de membros e o isolamento das preferências no
Chromium com a API AI real em SQLite descartável.
Consulte o [relatório da Fase 9](phase-09-ai-spa.md). A próxima fase é
Integração.

## Aceite local da Fase 10 — Integração

O Hub conferiu os vínculos no Core e abriu as contas corretas no
E-commerce e na AI. O Chromium também confirmou o segundo fator,
a abertura de faturamento por loja, o bloqueio após revogar um vínculo e
o acesso direto aos produtos com o Core indisponível para o navegador.
O Site conferiu a empresa antes de autorizar a contratação. Consulte o
[relatório da Fase 10](phase-10-integracao.md). A próxima etapa é o Site.

## Primeiro incremento da prospecção comercial

A Elínea AI ganhou o menu **Campanhas**. Proprietários e administradores
cadastram a oferta e o público, importam a base de empresas do workspace,
pesquisam leads por segmento e localidade e revisam as abordagens pelo
painel. O texto original, a origem do lead e a decisão ficam registrados.
O worker usa Redis e a pesquisa respeita o limite e a deduplicação da
campanha.

A suíte da API passou em SQLite e PostgreSQL 17. O teste no Chromium usou
uma API real com Redis e worker e cobriu criação, importação, aprovação,
rejeição, filtros, leitura por membro e isolamento entre workspaces. A
seção seguinte registra a entrega da pesquisa externa. A qualificação,
a geração por modelo, o orçamento e a orquestração pelo Paperclip
seguem planejados.

## Pesquisa ao vivo no Google Places

A tela da campanha oferece pesquisa por segmento e localidade com
Places API (New). O servidor guarda a chave criptografada e limita as
consultas por workspace. O painel exibe nomes, endereços, atribuições e
links do Google Maps durante a consulta. A revisão de abordagens continua
disponível para a base própria do workspace.

A suíte final da API passou em SQLite e PostgreSQL 17, com 41 testes e
309 verificações em cada banco. O Chromium verificou filtros da campanha,
exibição dos resultados, atribuição, cota, tela móvel, workspace sem
credencial e orientação para chave inválida com o provedor simulado. Em
30/11/2026, o usuário
configurou uma chave válida no workspace de teste `places-demo` e
confirmou o retorno de empresas reais na campanha **Farmácias no Sul
Fluminense** pelo painel.

## Qualificação pelo ICP e rascunhos

O painel agora permite configurar sinais obrigatórios e de exclusão
por campanha. A avaliação usa os dados próprios do workspace importados
no CSV e exibe o resultado, a pontuação e os sinais que sustentam a
decisão. Leads qualificados ou a confirmar recebem um rascunho com
a oferta e o contexto da empresa. O operador pode reavaliar leads
pendentes e editar, aprovar ou rejeitar a abordagem.

A suíte da API passou com 43 testes em SQLite e PostgreSQL 17. O Chromium
validou a configuração do ICP, a importação, os três resultados da
avaliação, a reavaliação, a aprovação do texto editado e a tela móvel
com dados de teste.

Em 01/12/2026, o usuário confirmou o funcionamento da qualificação pelo
ICP e dos rascunhos no painel, com a campanha **Farmácias do Sul
Fluminense** e a base fictícia do workspace de teste `icp-demo`.

## Rascunhos com OpenAI

O operador pode gerar um rascunho em um lead pendente pelo painel. A
Responses API recebe a oferta e os dados próprios da empresa. O workspace
tem credencial criptografada e cota diária. A API registra a tentativa,
confere a revisão atual antes de salvar e mantém a decisão com a equipe.

A suíte da API passou com 47 testes e 444 verificações em SQLite e
PostgreSQL 17. No Chromium, o provedor simulado cobriu geração, cota,
preservação de edições, tela móvel e aprovação humana. A validação com
uma resposta real depende da credencial do projeto OpenAI no workspace.

## Gerenciamento de chaves de integração

O proprietário do workspace pode cadastrar, testar, trocar e desativar
chaves da OpenAI e do Google Places em **Configurações → Integrações**.
Os dados retornados ao painel se limitam ao estado, à cota e ao último
teste. A API registra a ação e protege a credencial com criptografia.

Os 51 testes da API passaram em SQLite e PostgreSQL 17. O Chromium
validou as operações dos dois provedores com respostas simuladas,
a tela móvel e a restrição por papel.

Em 01/12/2026, o usuário confirmou o funcionamento da tela com chaves
da OpenAI e do Google Places na prévia do workspace
`integracoes-demo`, com acesso de proprietário.

## Orquestração comercial com Paperclip

A API cria uma tarefa para o agente HTTP da empresa vinculada ao
workspace. O callback confirma o vínculo e a execução na API do
Paperclip antes de pesquisar o CSV, deduplicar empresas, avaliar o
ICP e preparar os rascunhos. A aprovação ou rejeição segue no painel
da Elínea AI. Workspaces sem vínculo continuam executando pela fila
Laravel. O vínculo usa um comando interno e uma ponte de rede restrita.

Em 01/12/2026, a suíte da API passou com 54 testes e 614 verificações
em SQLite e PostgreSQL 17. A imagem oficial do Paperclip
`v2026.1117.0` foi testada em modo autenticado, com bancos
descartáveis. A API registrou a tarefa e a execução, o Paperclip
concluiu a tarefa, e um operador aprovou explicitamente o rascunho
que havia sido criado como pendente.

Em 01/12/2026, o usuário confirmou pelo painel a pesquisa de leads
com Paperclip e a revisão das abordagens no workspace de teste
`paperclip-demo`, preparado com uma base CSV fictícia.

## Core na API unificada

O diretório do backend voltou a se chamar `elinea-api`, preservando
o histórico e o remoto Git. O deploy usa o novo caminho de checkout e
mantém os nomes das imagens existentes. O módulo Core registra 21
endpoints em `/api/v1/core`. Os clientes atuais continuam usando
os endereços legados até mudar a URL base por configuração.

Os 30 testes selecionados da API unificada cobriram o Core, a autenticação
e as fronteiras dos módulos. Também passaram os oito testes da API Core
independente, os oito testes do Deploy e a verificação dos termos no
Site. A listagem de rotas em cache apresentou 202 rotas anteriores e
21 do Core.

No MySQL 8.4 descartável, o comando `core:migrate` reaproveitou o
histórico existente. Tokens emitidos nos dois endereços funcionaram no
outro, e a revogação valeu para ambos. As tabelas simuladas do E-commerce
foram preservadas e os comandos destrutivos na conexão Core foram
bloqueados.

### Validação dos consumidores em homologação local

O `elinea-api` foi iniciado com `CORE_MODULE_ENABLED=true`,
configuração e rotas em cache. O Core independente compartilhou o
MySQL 8.4 da homologação local. As quatro migrations do Core tinham
sido aplicadas pela API independente, e `core:migrate` confirmou
que o histórico estava atualizado.

No Chromium, o Hub autenticou o proprietário, carregou a empresa
e exibiu a loja e o workspace vinculados. A Gestão autenticou o
operador e consultou empresas e auditoria. O Site, em `/elinea-ai`,
autenticou o proprietário, listou a empresa, consultou o pedido pelo
Core e encerrou a sessão. As chamadas usaram `/api/v1/core`.
A resposta comercial do Billing e o checkout do E-commerce foram
simulados. O teste não criou cobranças.

O provisionamento da loja e do workspace usou os fluxos existentes
do E-commerce e da AI, com chamadas HTTP reais de reserva e
confirmação pelo novo prefixo e persistência em MySQL 8.4 e
PostgreSQL 17. A repetição da confirmação manteve o vínculo único
e a tentativa de trocar o identificador retornou conflito. As
sessões do Core continuaram interoperáveis e a revogação valeu nos
dois endereços. Os logins diretos da AI, do E-commerce e do Core
independente, além das consultas de planos e termos, responderam nas
rotas legadas.

A criação de usuários passou a validar a unicidade no banco do
Core. A limpeza de sessões passou a usar o modelo de tokens do
Core com a retenção de 24 horas após o vencimento. Os 34 testes
selecionados da API passaram, com 1.919 verificações. Também
passaram os testes locais do Hub, da Gestão e do Site.

A autorização desta rodada foi limitada à homologação local.
A VPS permaneceu com a versão em execução.

## Elínea AI na API unificada

O `elinea-api` registrou 26 rotas em `/api/v1/ai`, equivalentes aos
métodos e caminhos da API independente. As nove migrations da AI
rodaram no MySQL 8.4 compartilhado, em tabelas com prefixo `ai_`.
O template Nginx manteve o contrato legado em `/api/v1` em uma
segunda entrada local. O Paperclip manteve a entrada privada.

A cópia de PostgreSQL 17 preservou IDs, sessões, preferências,
campanha, leads, revisão humana, chaves criptografadas e o vínculo
existente no Core. Uma tentativa com chave incorreta reverteu a
transação de dados. A segunda cópia com o destino preenchido foi
recusada. A criação de um novo workspace respeitou a sequência
da origem e confirmou um vínculo novo por HTTP no Core.

Com Nginx e PHP-FPM, os dois endereços usaram os mesmos dados e
sessões, incluindo revogação e alterações de preferências. O worker
Redis processou uma pesquisa nova e a abordagem só foi aprovada
após a revisão. O Chromium confirmou login e leitura da campanha
migrada na SPA. Os callbacks do Paperclip ficaram restritos à entrada
privada e os testes de compatibilidade simularam os provedores.

Os 52 testes reaproveitados dos contratos e fluxos da AI passaram
em MySQL 8.4 com 609 verificações. A API AI independente passou
nos 54 testes existentes. A suíte completa do `elinea-api` passou
com 386 testes e 5.152 verificações após corrigir um teste legado
de planos para resolver a dependência já usada pelo Form Request.
O corte do endereço legado em um ambiente compartilhado ainda
depende de autorização para publicação. A execução usou bancos
locais de teste.

## Billing na API unificada

O Billing expõe cinco rotas em `/api/v1/billing`, equivalentes
aos métodos e caminhos da API independente. O Core integrado
autoriza o proprietário e chama as ações do Billing diretamente.
O proxy Nginx preservou o contrato legado, inclusive o corpo assinado
dos webhooks.

O Cashier 16.6 e o `stripe-php` 17.6 permaneceram nas versões
instaladas. O cliente da AI fixou a versão Stripe
`2026-11-18.endive`. A assinatura do webhook do Billing foi
aceita nos dois endereços e rejeitada em `/stripe/webhook`,
que pertence ao Cashier.

O comando `billing:migrate` reaproveitou o histórico em SQLite e
PostgreSQL 17. O teste SQLite preservou pedidos ativo, cancelado e
pendente, preço original, identificadores e deduplicação de um
evento já processado. Os arquivos SQLite da prévia anterior
estavam ausentes. A validação usou o esquema legado com dados
de teste e uma nova empresa fictícia para o checkout real no sandbox.

O Chromium verificou oferta de R$ 99/mês, login, abertura do
checkout de sandbox e retorno com pagamento pendente. A sessão
real foi criada com o SDK compartilhado. Os eventos de pagamento,
renovação, falha e cancelamento foram exercitados com respostas
simuladas. Passaram 392 testes na API unificada e cinco na API
Billing independente. A validação ocorreu no ambiente local.

## Agrupamento dos domínios do E-commerce

Os 20 subdomínios das lojas foram agrupados em `app/Modules/Ecommerce`.
O faturamento de pedidos está em `Ecommerce/Finance`, com as assinaturas
do ecossistema em `Billing`. O contexto de site está em
`Ecommerce/Tenant/Context`. `Shared` contém apenas utilitários técnicos.

A comparação com a versão anterior confirmou as 299 rotas com e sem
cache, incluindo métodos, nomes explícitos, ações e middlewares.
Os aliases polimórficos foram preservados. Um job e uma notificação
serializados antes da mudança foram restaurados com o autoload
otimizado. A suíte da API passou com 387 testes e 3.293 verificações.

## Login único pelo Hub

Uma sessão do Core abre o painel da loja e o workspace da AI vinculados
à empresa. Cada associação individual é confirmada por uma sessão direta
do produto e registrada em
`PUT /api/v1/core/companies/{company}/links/{link}/identity`.
O Core emite um código de uso único de 60 segundos. O Hub entrega o código
ao painel na origem configurada, e o produto emite sua sessão com o papel
local. O E-commerce preserva o segundo fator. Os logins diretos continuam
disponíveis.

Com Core e AI ativos na API unificada, o piloto usa `core:migrate`,
`CORE_SINGLE_SIGN_ON_ENABLED` e as origens
`CORE_SINGLE_SIGN_ON_ECOMMERCE_ORIGIN` e `CORE_SINGLE_SIGN_ON_AI_ORIGIN`.
O Hub usa `NUXT_PUBLIC_CORE_SIGN_ON_ENABLED`. O Hub e os painéis apontam
`NUXT_PUBLIC_CORE_API_BASE` para a base `/api/v1/core`, e os painéis
recebem a origem do Hub em `NUXT_PUBLIC_CORE_SIGN_ON_HUB_ORIGIN`.

O Chromium abriu os dois painéis com uma única sessão e confirmou também
os dois logins diretos. A AI rejeitou a criação de campanha para um
`viewer`. O teste da API confirmou a sessão de loja como `staff` e
a exigência do segundo fator quando configurado. O usuário também
confirmou o teste do fluxo em seu ambiente local, em MySQL compartilhado.
`core:migrate` e `ai:migrate` concluíram separadamente. Passaram os
388 testes da API e os 73 testes do SDK. A migration
geral de normalização de CPF continua pendente nesse ambiente devido a
cadastros duplicados preexistentes. A validação ficou no ambiente local.

## Vínculo da loja após a contratação

O e-mail de boas-vindas mantém o botão de criação de senha do Admin e
inclui o endereço do Hub e um convite opcional de sete dias quando
`CORE_HUB_URL` está configurada. Em uma compra autorizada pelo Core,
o provisionamento vincula a loja à empresa e associa a identidade do
lojista quando os e-mails coincidem. Na compra direta, o convite vincula
a loja a uma conta existente ou nova do Core, com seleção de uma empresa
da qual a pessoa seja proprietária quando aplicável.

No teste local, a contratação paga foi reconciliada e o Mailpit recebeu
o e-mail com a criação de senha e o convite. O webhook do sandbox
apontava para a homologação. Para novos checkouts de sandbox iniciados
com `APP_ENV=local`, o Horizon executa tentativas limitadas de
confirmação sem depender do scheduler. A API valida o pagamento no
Stripe antes de provisionar. Os testes cobriram pagamento pendente,
confirmação pela fila e concorrência com o webhook sem duplicar o
e-mail. Passaram 395 testes da API. O SDK e o Hub passaram nos testes
e no build.

Para habilitar os convites em homologação ou produção, o Compose precisa
repassar as variáveis do Core e o deploy precisa executar `core:migrate`.
O checkout desses ambientes continua usando o webhook assinado do Stripe.

## Ativação da loja pelo primeiro acesso

Nas novas compras diretas, criar a senha pelo e-mail de boas-vindas
confirma a identidade e vincula a loja ao Core. A ativação reaproveita
a conta Core existente com sua credencial ou cria a primeira conta com
a senha inicial do Admin. Cada compra direta tem sua própria empresa
quando o pedido não carrega uma empresa autorizada. Compras com uma
empresa autorizada reaproveitam seu vínculo no provisionamento.

O e-mail usa o logotipo do Site, conserva o acesso direto ao Admin e
informa o endereço do Hub. Os convites de versões anteriores continuam
resgatáveis pelo prazo original. O provisionamento autorizado da AI
agora associa o proprietário ativo do workspace à conta que autorizou
a operação. A disponibilidade do workspace continua sendo um estado
separado da confirmação do pagamento no Billing.

Passaram 397 testes da API e oito testes de infraestrutura. O e-mail
foi conferido no Chromium com dados fictícios. O Compose foi validado
com os exemplos dos dois ambientes, e agora repassa as variáveis do
Core para a API, o Horizon e o scheduler. O script roda `core:migrate`
quando o módulo está habilitado. A validação ficou no ambiente local.

## Módulo único de Support

O atendimento saiu de `app/Modules/Ecommerce/Support` para
`app/Modules/Support`. O módulo mantém os chamados do E-commerce na
tabela `tickets`, os caminhos dos anexos, os endpoints e os controles
de acesso por loja, perfil e plano. O bootstrap resolve referências ao
namespace anterior. Esta etapa não exige migration de dados.

A comparação local preservou os contratos das 306 rotas com e sem
cache. Os testes cobriram leitura de chamados e anexos existentes,
isolamento entre lojas e restrições de perfil e plano. Passaram 399
testes da API, além de 31 testes de chamados e permissões com cache
de rotas. A integração de Hub, Gestão e AI virá nas próximas etapas.

### Chamados por empresa e workspace na AI

A tabela `tickets` ganhou produto, empresa e workspace. O E-commerce
mantém os registros e rotas existentes com escopo de loja. A AI cria
e lista chamados no mesmo módulo em `/api/v1/ai/support/tickets`,
usando o workspace autenticado e seu vínculo atual com uma empresa
ativa do Core. O papel de proprietário ou administrador é exigido.
Os chamados ficam separados quando um workspace muda de empresa.

Passaram 400 testes da API. A comparação preservou as 306 rotas
anteriores e confirmou as duas novas rotas da AI. Em MySQL 8.4
descartável, a migration preservou chamados, caminhos dos anexos e
a chave estrangeira da loja. A reversão foi bloqueada enquanto havia
um chamado da AI e preservou os dados legados quando testada somente
com chamados do E-commerce. O painel da AI, o Hub e a Gestão ficam
para a próxima etapa de atendimento.

### Abertura na AI e atendimento pela Gestão

Proprietários e administradores abrem e acompanham chamados em
`Suporte` no painel da AI. A fila `Ecossistema → Suporte` na Gestão
permite ao operador do Core filtrar por empresa e situação, publicar
uma resposta e resolver o chamado. O SDK usa as rotas da AI e o
contrato administrativo `/api/v1/core/admin/support/tickets`.
A resposta mais recente e a data de resolução ficam em `tickets`,
com proteção contra sobrescrita concorrente. Esta etapa reutiliza
a migration anterior de contexto por produto.

Passaram 400 testes da API e 73 testes do SDK, além de 3 testes do
painel da AI e 40 da Gestão. Os dois painéis passaram em build e
verificação de tipos. A comparação local preservou os 308 contratos
anteriores e confirmou a inclusão das duas rotas administrativas,
com cache de rotas compatível.

No Chromium, um proprietário abriu o chamado na AI. Um operador
publicou a resposta e resolveu o chamado na Gestão. O proprietário
conferiu a resposta e cada mudança de situação no painel da AI.
Uma consulta ao MySQL 8.4 descartável confirmou a resolução e a
preservação de um chamado preexistente do E-commerce na mesma tabela.
A etapa seguinte integrou a consulta no Hub por empresa e produto.

### Acompanhamento no Hub por empresa e produto

O Hub passou a consultar `GET /api/v1/core/companies/{company}/support/tickets`
pelo SDK. A navegação inclui Suporte mesmo sem um canal externo
configurado. O proprietário seleciona a empresa, filtra por produto
e acompanha a situação e a última resposta do chamado. Os dados
continuam em `tickets`. A API exige propriedade ativa, o vínculo
do produto com a empresa e, para a AI, o vínculo do workspace.
Ao transferir um workspace, a consulta retira os chamados antigos do
Hub e preserva seus registros na empresa de origem.
Chamados com loja permanecem no suporte operacional do E-commerce.

Passaram 400 testes da API, 73 testes do SDK e 3 testes do Hub.
O Hub e o SDK passaram em build e verificação de tipos. Foram
preservados 310 contratos de rota e o cache incluiu a nova consulta.
No Chromium com MySQL 8.4 descartável, a AI abriu um chamado,
o Hub filtrou por produto e isolou a visibilidade na troca de
empresa, e a resposta final da Gestão apareceu na AI e no Hub.
A consulta foi conferida em viewport móvel. O chamado de loja
permaneceu aberto e intacto na mesma tabela.

### Sessão única na Gestão e cadastro de super administradores

A área Ecossistema usa o topbar, os cards e as tabelas das demais
páginas da Gestão. O SDK usa a sessão da plataforma para acessar
`/api/v1/core/management` na API unificada. O servidor exige
um super administrador ativo. As rotas do operador Core continuam
válidas para clientes existentes. A auditoria distingue o ID da
Gestão do ID em `core_users`.

Em **Sistema → Super administradores**, o super administrador
pode consultar e cadastrar contas internas. A API grava o nível
super em `users` e usa o fluxo existente para autenticar a nova conta.
A Gestão usa `NUXT_PUBLIC_API_BASE` e a API exige o módulo Core ativo.

Passaram 402 testes da API, 73 testes do SDK e 40 testes da Gestão.
O SDK e a Gestão passaram em build e verificação de tipos. O cache
de rotas preservou os 311 contratos anteriores. No Chromium com
MySQL descartável, um administrador de loja foi bloqueado, um
super administrador entrou no Core com o login da Gestão e resolveu
um chamado na tabela padrão. Uma nova conta foi cadastrada pelo
menu Sistema e entrou na Gestão e no Core com as próprias credenciais.

### Identidade do Hub na tabela users

As credenciais do Hub passaram a usar `users`. A migração preserva
os IDs de acesso em `core_identity_profiles` e conserva empresas,
membros, auditoria, provisionamento, vínculos e sessões. Contas
de loja permanecem no fluxo do E-commerce. A ativação de uma nova
loja pode associar o perfil do Hub diretamente à conta confirmada.

Passaram 403 testes da API. No MySQL 8.4 descartável, registros e
credenciais de lojas permaneceram intactos, inclusive quando o ID ou
o e-mail coincidia com um registro do Core. O ensaio verificou sessão
antiga, novos logins, referências de provisionamento, chaves
estrangeiras e a reaplicação da migration. A retirada da tabela antiga
foi exercitada primeiro no ambiente descartável.

A migração também foi aplicada ao banco local após restaurar e
conferir o backup em outra instância. A comparação preservou os
usuários existentes, as empresas, os vínculos e as sessões. Os
logins do Hub, da loja e da Gestão passaram com contas temporárias
em transações revertidas ao final. As demais migrations pendentes
ficaram fora desta operação.

### Fase 11 — Site institucional

A home apresenta as duas soluções e vincula a Área do cliente quando
o Hub está configurado. A apresentação, os planos e a contratação
de lojas passaram para `/e-commerce`. O Nginx local confirmou os
301 do inventário e preservou os parâmetros. A confirmação do
checkout lê o pedido após a restauração da rota estática.

Passaram 24 testes do Site, oito de infraestrutura, a verificação de
tipos e a geração estática. O Chromium confirmou a navegação e os
fluxos de checkout com APIs simuladas. O
[relatório da Fase 11](phase-11-site.md) também registra o aceite
em homologação. Os 24 redirecionamentos preservaram as queries e o
sitemap apresentou as 18 URLs esperadas. Um pagamento no Stripe
Sandbox voltou por HTTPS com a referência da solicitação. O Site
recebeu o estado `provisioned` da API e exibiu a confirmação da loja.

### Fase 12 — Publicação independente do Hub e da SPA da AI

O workflow manual publica um painel por vez. Cada painel tem sua
imagem estática, projeto Compose, host e referência de rollback.
Passaram os builds Docker, os testes e os typechecks dos painéis,
a execução local do Compose, o Chromium com respostas simuladas e
os checks da API unificada para CORS e login único. O procedimento
registra DNS, TLS, filas, backups, rollback e o que falta validar em
homologação. [Relatório da Fase 12](phase-12-infra.md).

O Hub foi aceito na VPS de homologação. A conta de teste autenticou
no Core e abriu o E-commerce pelo Hub. O Admin recebeu e exibiu o
identificador da mesma loja. A publicação e o aceite da SPA da AI
ficaram para a ativação do produto.

### Ensaio do Deploy de AI e Billing

O `elinea-deploy` configura AI e Billing por ambiente e aplica as
migrations dos módulos ativos. Testamos a importação do PostgreSQL da AI
para MySQL, a reutilização do Billing em PostgreSQL, os proxies legados,
o webhook assinado e a ponte privada do Paperclip com dados fictícios.
Passaram 30 verificações HTTP, 403 testes da API e nove de infraestrutura.
O build do Site recebeu as bases do Core e do Billing. Falta repetir o
ensaio com a configuração e os dados autorizados de homologação.
[Roteiro da transição](unified-api-deploy.md).

### Fase 13 — Validação local

Passaram as suítes das quatro APIs, os builds e testes dos frontends,
os checks de SEO e os fluxos de autenticação e Support no Chromium
com dados fictícios. O SDK recebeu um ajuste de tipagem que restabeleceu
o build SSR do Storefront. A auditoria de dependências registrou avisos
críticos e altos a tratar antes do aceite. [Matriz da Fase 13](phase-13-validation.md).

Na primeira rodada de correções, a API unificada recebeu nove
atualizações no lockfile. O Composer passou sem avisos e os 403 testes
da API passaram com o Laravel 12.75.0. A revisão das dependências dos
frontends continua em andamento.

O Storefront eliminou os alertas críticos dos lockfiles npm e Yarn.
Passaram a instalação imutável, o build Docker, 72 testes e 28
comparações visuais com zero pixels diferentes. Os avisos de
dependências de outras severidades seguem registrados na
[matriz da Fase 13](phase-13-validation.md).

O Admin e a Gestão zeraram os alertas críticos dos lockfiles npm e
Yarn. Passaram as instalações limpas, os builds, os typechecks e
os 60 testes dos dois painéis. O tema do UI preservou as alturas
de linha de referência. As 12 comparações no Chromium passaram, com
dez capturas idênticas e duas dentro da tolerância. A
[matriz da Fase 13](phase-13-validation.md#correção-dos-alertas-críticos-do-admin-e-da-gestão)
registra o escopo visual e os alertas restantes.

O Site zerou os alertas críticos dos lockfiles npm e Yarn. Passaram
as instalações limpas, os builds em Node 22, a verificação de tipos
e os 24 testes. O Nginx local confirmou 24 redirecionamentos e
18 endereços canônicos. Os checkouts passaram no Chromium com APIs
simuladas. A comparação visual identificou uma oscilação no título
do E-commerce. O ajuste foi validado nos dois builds, que renderizaram
as mesmas 12 capturas. [Validação do Site na Fase 13](phase-13-validation.md#correção-dos-alertas-críticos-do-site).

Os previews locais ainda usam as APIs independentes. O preview de
contratação do Site aponta para Core e Billing e o preview da AI com
Paperclip usa o backend antigo da AI. A retirada das pastas depende
da transição desses consumidores. [Roteiro da transição](unified-api-deploy.md).

### Transição local para o backend único

Os endereços locais antigos do Core e da AI passaram a encaminhar
para o `elinea-api`. Foram validados o acesso autenticado nesses
endereços, a consulta aos dados importados da AI e o callback privado
do Paperclip. Os clones antigos de Core e AI foram arquivados.

O Billing passou para o `elinea-api` após recuperar do Stripe a
assinatura ativa da Empresa Teste Login Único. Os dois pedidos
expirados ficaram no inventário. Um checkout real no sandbox foi aberto,
reutilizado e expirado sem pagamento. O webhook unificado deduplicou
o evento reapresentado localmente. A API independente foi desligada
e arquivada, com a porta 8194 mantida pelo proxy.
[Roteiro da transição](unified-api-deploy.md#recuperação-do-histórico-do-billing).
