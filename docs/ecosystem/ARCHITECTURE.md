# Arquitetura do ecossistema Elínea

Referência do workspace em 21/12/2026. Este documento descreve decisões técnicas e separa a implementação atual da arquitetura de destino. O escopo funcional está em [PROJECT_SPEC.md](PROJECT_SPEC.md); evidências, ADRs e progresso versionados ficam em [elinea-deploy/docs/ecosystem](README.md).

## 1. Organização e princípios

```text
Gênios Mídia — empresa desenvolvedora
└── Elínea — ecossistema
    ├── Elínea E-commerce
    ├── Elínea AI
    └── Futuras soluções independentes
```

**Produtos independentes. Fundação tecnológica compartilhada. Experiência unificada.**

Cada produto mantém seu domínio, seus dados operacionais e seus contratos de API dentro do backend modular. Uma empresa pode contratar AI sem E-commerce. Compartilhar identidade, componentes e contratos não autoriza consultas a bancos de outros produtos nem torna um produto requisito comercial de outro.

- **UI First:** componentes visuais genéricos pertencem ao `@elinea/ui`.
- **SDK First:** transporte, serviços e contratos reutilizáveis de API pertencem ao `@elinea/sdk`.
- **Design Consistency:** o E-commerce Admin é a referência visual e comportamental dos painéis.
- **Domain Isolation / API First:** negócio e persistência permanecem na API proprietária.
- **Multi-tenant First:** backend valida vínculo, contexto e permissões em cada operação.
- **Publicação independente:** os frontends, bibliotecas e runtimes externos
  têm seus próprios releases. Os módulos migrados compartilham o release do
  backend `elinea-api`.
- **Single Source of Truth:** transferência de autoridade exige contrato e ponto de corte explícitos.
- **Backward Compatibility:** preservar contratos ou fornecer migração versionada e validada.

## 2. Repositórios atuais

| Diretório | Responsabilidade atual | Base tecnológica |
| --- | --- | --- |
| `elinea-api` | Backend modular com E-commerce, Core, AI, Billing e Support | Laravel 12, Vanilo 5, MySQL, Redis, Horizon |
| `elinea-ecommerce-admin` | Administração das lojas; referência dos painéis | Nuxt 4, Vue 3, TypeScript, Tailwind 4, DaisyUI 5 |
| `elinea-ecommerce-storefront` | Lojas, temas e experiência de compra | Nuxt 4, Vue 3, Nitro/SSR, UI e SDK |
| `elinea-ai-spa` | Painel da conta, membros e preferências do workspace AI | Nuxt 4 SPA, Vue 3, Elínea UI e SDK AI |
| `elinea-gestao` | Administração interna existente do E-commerce | Nuxt 4, Vue 3, migração parcial para UI/SDK |
| `elinea-hub-spa` | Portal de empresas, membros e contas vinculadas | Nuxt 4 SPA, Vue 3, Elínea UI e SDK Core |
| `elinea-site` | Website comercial atual do E-commerce | Nuxt 4, Vue 3, geração estática, UI Marketing e SDK |
| `elinea-ui` | Design System segmentado | Vue 3, TypeScript, Vite, Vitest |
| `elinea-sdk` | Comunicação HTTP e contratos tipados | TypeScript, fetch, Vitest; independente de framework |
| `elinea-deploy` | Infraestrutura, publicação e documentação coordenada | Docker Compose, Traefik, Nginx, GHCR, GitHub Actions |

Os projetos do ecossistema usam repositórios Git independentes. Os remotos do E-commerce são `elinea-api`, `elinea-ecommerce-admin` e `elinea-ecommerce-storefront`. Admin e Storefront usam os mesmos nomes nos checkouts locais e no GitHub.

Os repositórios das antigas APIs de Core, Billing e AI foram arquivados. O `elinea-api` é o backend único do ecossistema. Ele atende E-commerce, Core, AI, Billing e Support. No MySQL local, Core, AI e Billing têm tabelas e históricos de migrations com prefixos próprios. Os aliases legados encaminham para o backend unificado. Identificadores Docker legados podem continuar associados a volumes preservados.

## 3. Arquitetura de destino

Agrupamentos abaixo são lógicos, sem repositório agregador ou orquestrador obrigatório de releases.

```text
Ecossistema    elinea-site, elinea-gestao, elinea-hub-spa
Shared         elinea-ui, elinea-sdk
Infrastructure elinea-deploy
Backend        elinea-api
E-commerce     elinea-ecommerce-admin,
               elinea-ecommerce-storefront
AI             elinea-ai-spa
```

O módulo visual `marketing` do UI é parte do design system. Nenhum produto
Marketing foi criado nesta reorganização.

O Core mantém empresas, membros, sessões e vínculos com contas locais dos
produtos. O Hub consome o Core pelo SDK e conserva o contexto selecionado por
aba. Os destinos de produto vêm da configuração pública do Hub e usam suas
sessões próprias. O serviço de assinaturas começa pela contratação da AI.
O E-commerce mantém a autoridade sobre sua cobrança até uma migração
explícita. Cada produto continua responsável pelo acesso operacional.

## 4. Fronteiras de responsabilidade

O backend adota a estrutura de monólito modular. Os subdomínios das
lojas ficam em `app/Modules/Ecommerce`. `Ecommerce/Tenant/Context`
resolve o contexto de site e `Ecommerce/Finance` cuida da cobrança
dos pedidos. A AI reside em `app/Modules/Ai` e usa `/api/v1/ai`.
`app/Modules/Core` concentra empresas, membros e vínculos. As
assinaturas do ecossistema ficam em `app/Modules/Billing/Subscriptions`,
em `/api/v1/billing`. `app/Modules/Support` é a base comum para
chamados e atendimento em todos os produtos.

`app/Shared` reúne utilitários e infraestrutura comum independentes
dos domínios. Cada módulo transversal possui um contrato e uma
responsabilidade de negócio próprios. Para consultas que cruzam
produtos, cada módulo expõe os dados de que é proprietário. Os
testes de arquitetura verificam as dependências permitidas.

O agrupamento do E-commerce mantém caminhos, métodos e middlewares.
Os aliases polimórficos preservam os registros existentes. O
bootstrap resolve nomes anteriores de classes usados por payloads
de fila, incluindo notificações com propriedades privadas.

Os novos endpoints seguem `/api/v1/{modulo}/{recurso}`, com middleware
de autenticação do módulo. O Core usa `/api/v1/core/session` e valida
sessões na conexão `core` sem alterar a autenticação do E-commerce.
O token mantém o formato e a referência de identidade aceitos pela API
Core independente. No MySQL, o prefixo `core_` também protege o
histórico de migrations. O comando `core:migrate` seleciona a conexão e
o caminho de migrations do módulo.

Hub, Gestão e Site usam a API unificada em `/api/v1/core`. Onde ainda
há consumidores legados, o proxy encaminha as chamadas ao mesmo módulo.
Cada ambiente mantém uma única origem de escrita por domínio.

Na consolidação de identidades, `users` passa a armazenar também os
dados e as credenciais do Hub. Contas exclusivas do Hub têm `site_id`
vazio. `core_identity_profiles` preserva os IDs legados, o papel de
operador e a situação do acesso ao Core. O ID do perfil continua
sendo a referência das sessões, das associações a empresas, da
auditoria e dos vínculos de login com os produtos. Novas ativações de
loja podem usar a conta confirmada em `users`. Os endereços antigos dependem do proxy de compatibilidade.

A AI usa a conexão `ai` no mesmo servidor MySQL, com tabelas e
histórico `ai_`. O endereço legado da AI pode encaminhar as rotas
`/api/v1/*` para o módulo no ponto de corte. Isso permite que sessões,
permissões, filas e atualizações dos dois endereços usem a mesma base.
Core mantém os vínculos pelos IDs dos workspaces preservados na cópia.

```mermaid
flowchart TD
    APP[Aplicação frontend] --> UI[Elínea UI: apresentação]
    APP --> SDK[Elínea SDK: comunicação]
    SDK --> API[API proprietária do domínio]
    API --> DB[(Persistência do domínio)]
    API -. contrato explícito e integração opcional .-> OTHER[Outra API]
```

| Camada | Responsabilidades | Não deve assumir |
| --- | --- | --- |
| UI | Componentes, layouts, estilos, interações e tipos de apresentação | HTTP de negócio, autenticação, stores ou rotas específicas |
| SDK | HTTP, serviços, contratos, erros, paginação e configuração por instância | Regras de negócio, autoridade de permissão, estado visual ou armazenamento de sessão |
| Frontend | Páginas, rotas, estado, composição e experiência do produto | Segurança baseada apenas no navegador ou cópias das bibliotecas oficiais |
| API | Negócio, autorização, tenancy, validação e persistência | Acesso direto a bancos alheios |
| Core | Empresas, membros e vínculos transversais | Domínios operacionais dos produtos |

## 5. Elínea UI

Preservar os pontos de entrada `core`, `painel`, `storefront` e `marketing`, além da raiz e contratos legados. `commerce.ts` oferece composição por adapter; não é um cliente HTTP.

O módulo Painel contém 32 componentes extraídos ou generalizados a partir dos painéis administrativos: estrutura, navegação, cards, campos, tabelas, paginação, feedback e gráficos. Rotas, permissões e dados entram por props, slots, eventos ou dependências explícitas. Uma tabela compartilhada não conhece produtos, pedidos ou agentes.

O tema administrativo é opt-in em `@elinea/ui/painel/styles.css`, processado pelo pipeline Tailwind/DaisyUI do consumidor. Não impor esse tema ao Storefront ou Site. Componentes Storefront preservam personalização das lojas; Marketing preserva a identidade institucional.

O UI não depende do SDK no código distribuído. Tipos estruturais de apresentação mantêm compatibilidade com os dados do SDK; uma dependência de desenvolvimento permite verificar essa compatibilidade.

O Admin já utiliza shell, tema, componentes e serviços compartilhados. A Gestão já compõe o Shell, tema e widgets do UI, preservando duas regras de compatibilidade de tipografia/espaçamento. O aceite visual desta rodada ainda está pendente; paridade estrutural SSR/CSS não comprova layout no navegador. Seu repositório financeiro já delega ao serviço platformFinance do SDK, sobre as rotas existentes da API E-commerce. Equivalência visual foi verificada em telas específicas, não em toda a superfície das aplicações.

## 6. Elínea SDK

Os pacotes mantêm os nomes públicos `@elinea/ui` e `@elinea/sdk`; ambos estão na versão 0.2.0 no código. Os consumidores locais usam dependências `file:` e aliases Nuxt para fontes irmãs. Código enviado ao GitHub não equivale a publicação de pacote em registry.

| Entrada do SDK | Recursos disponíveis |
| --- | --- |
| Raiz | `createElineaClient` e contratos Storefront compatíveis |
| `@elinea/sdk/ecommerce` | `createEcommerceClient`, `createEcommerceAdminClient`, `createEcommercePublicClient` e serviços extraídos |
| `@elinea/sdk/ai` | `createAIClient`: autenticação, tenant, configurações e membros existentes |
| `@elinea/sdk/core` | `createCoreClient`: sessão, empresas, membros, vínculos e operações administrativas, além de `request` |

Clientes possuem base URL, headers e credenciais independentes. O transporte suporta getters de token/contexto, JSON, FormData, downloads, timeout, cancelamento e normalização dos envelopes reais de erro. Não renova sessão nem repete mutações automaticamente. `401` pode acionar limpeza da sessão; `403` não encerra sessão por definição do transporte.

Credenciais privadas de loja ficam server-side. No Storefront, Nitro resolve o hostname e utiliza o SDK; o navegador recebe apenas rotas controladas, sem `storeSecret`. Headers de tenant são contexto, nunca prova de autorização.

O Site compõe o cliente público do E-commerce para planos, termos publicados e
contratação existente. Esse cliente aceita somente base/fetch/timeout, omite
cookies e não recebe sessão administrativa ou credenciais de loja. Apresentação,
validação, aceite e polling continuam no Site. O Storefront usa o SDK no Nitro
também para recuperação de senha; o navegador mantém chamadas BFF locais e o
visual/personalização das lojas permanece independente do tema administrativo.

### Frete no checkout da loja

O Storefront apresenta a estimativa da API e envia a modalidade escolhida,
o CEP e o preço exibido pelo SDK. Na confirmação, `Ecommerce/Sales` usa o
contrato `ShippingQuoter` para consultar a integração da loja com os itens
persistidos do carrinho. Apenas a tarifa retornada pelo backend entra no
pedido e no ajuste Vanilo. Se o valor mudar, o comprador precisa revisar
a entrega. Consulte o [contrato do checkout](https://github.com/xploter13/elinea-api/blob/develop/docs/context.md#frete-no-checkout).

## 7. APIs modulares e dados

As APIs seguem módulos por domínio. Criar Application, Domain, Infrastructure, Presentation, Providers, Database, Routes e Tests conforme responsabilidades concretas, sem diretórios e abstrações vazios.

O E-commerce mantém Auth, Tenant, Catalog, Inventory, Sales,
Payments, Promotions, Platform, Finance, Customer, Configuration,
Integration, CRM, Messaging, Automation, Blog, Marketing,
Notifications e Reports dentro de `Ecommerce`. Reports calcula
indicadores operacionais das lojas. Preservar Actions, Form Requests, DTOs, Resources e
contratos Vanilo conforme as instruções do repositório.

Na AI, Tenancy, Identity e Commercial estão implementados dentro do
módulo `Ai`. O contexto HTTP da AI fica no próprio módulo; as empresas
e os vínculos pertencem ao Core. Paperclip orquestra pesquisas com
revisão humana. Faturamento por consumo continua planejado.

| Entidade/capacidade | Autoridade atual | Destino condicionado à migração |
| --- | --- | --- |
| Sites, catálogo, clientes das lojas, pedidos e pagamentos operacionais | E-commerce API | E-commerce API |
| Empresas, membros, sessões Core e vínculos externos | Core | Core |
| Identidade administrativa legada, planos e assinaturas SaaS existentes | E-commerce API | E-commerce API |
| Contratação da AI e estado comercial inicial | Billing | Módulo Billing na API unificada após o ponto de corte |
| Tenants, memberships e tokens da AI | Módulo AI após o ponto de corte | Identidade global integrada por contrato; dados operacionais continuam na AI |
| Componentes visuais e contratos HTTP compartilhados | UI e SDK, respectivamente | Mantidos nos respectivos pacotes |

Não copiar tabelas para criar duas fontes oficiais. Migrações de autoridade exigem mapeamento de identificadores, provisionamento idempotente, revogação, verificação, compatibilidade e estratégia de retorno. O Core e o E-commerce compartilham o MySQL. O prefixo `core_` separa as tabelas e o histórico de migrations do Core.

### 7.1. Contratação e assinaturas

O Site usa o cliente Billing do SDK. O catálogo público do Billing
consulta o preço recorrente configurado no provedor. Para abrir um
checkout ou consultar um pedido, o Site autentica com a API Core. O Core
verifica se o usuário é proprietário da empresa. No monólito, chama
diretamente a ação do Billing. O Billing consulta
pedidos somente dentro da empresa autorizada pelo Core.

Billing persiste suas próprias referências de empresa, checkout e
assinatura. A conexão `billing` usa o MySQL da plataforma com o prefixo
`billing_` no ambiente local. SQLite e PostgreSQL podem atender
ambientes que ainda usam o banco dedicado. O Billing mantém um
histórico próprio de migrations e verifica a assinatura do webhook
antes de processar um evento.
Uma chave de idempotência por pedido protege a abertura do checkout
e a API concilia eventos à sessão e à assinatura conhecidas. O retorno
do navegador serve para consultar a situação do pagamento.

O provisionamento automatizado terá confirmação própria e vínculo
registrado no Core. O estado comercial alimentará as APIs dos produtos,
que mantêm o controle de acesso operacional. Para o E-commerce, a fonte
existente continua a gerir cada assinatura até a transferência
validada, com os identificadores e os períodos de cobrança preservados.

O Cashier 16.6 continua responsável pelo E-commerce e pelo webhook
`/stripe/webhook`. O Billing usa o mesmo pacote `stripe-php` 17.6 via
`StripeClient` e fixa `2026-11-18.endive` no seu cliente, seguindo o
contrato atual do checkout da AI. Usa suas próprias credenciais e
webhook em `/api/v1/billing/webhooks/stripe`. A URL antiga do Billing
pode encaminhar para o novo módulo preservando método e corpo.

## 8. Autenticação e multitenancy

**Implementação atual:** E-commerce usa tokens próprios e isolamento por `site_id`, contexto de site e validação na autenticação. Superusuários possuem tratamento explícito. Admin/Gestão mantêm sessão no frontend; consumidores finais das lojas pertencem a um fluxo distinto.

AI usa tokens bearer compatíveis com o formato legado do Sanctum. Cada token está associado à membership e tem validade limitada. Usuário, tenant e vínculo precisam estar ativos. As permissões efetivas são a interseção do papel atual e das abilities do token. Escopos Eloquent e constraints preservam o isolamento por workspace.

A SPA AI usa `@elinea/sdk/ai` diretamente. O login seleciona o workspace
pelo identificador, a aba guarda a sessão e `/auth/me` revalida identidade
e permissões. Para mudar de workspace, o usuário abre outra sessão na API AI.
O Hub pode apontar para o painel AI por URL de configuração.

Na integração da Fase 10, o Hub revalida cada vínculo no Core antes
de navegar para um destino configurado. A URL transmite apenas o
identificador da conta e, no E-commerce, pode indicar o faturamento.
As APIs proprietárias autenticam as credenciais no contexto solicitado.
O E-commerce preserva o segundo fator, e a AI verifica a associação
ativa ao workspace. Revogar um vínculo no Core encerra a descoberta pelo
Hub. A revogação de uma sessão de produto ocorre na própria API.

Core usa Sanctum com bearer tokens próprios. Cada rota de empresa verifica
o vínculo e o estado da empresa. Proprietários administram membros.
O papel global de operador é concedido por CLI para as rotas
`/api/v1/core/admin`. A Gestão usa a sessão existente da plataforma
em `/api/v1/core/management`. A API valida o token e o nível super
em cada requisição. A auditoria registra o ID da plataforma em
`context.platform_user_id` para distinguir as identidades de `core_users`.
O cadastro de super administradores usa `/api/v1/platform/administrators`,
com nível atribuído pelo servidor e senha armazenada em hash em `users`.

**Login único pelo Hub:** o Core registra uma associação entre o usuário
global e a identidade local no vínculo da empresa. A associação exige
prova de controle por sessão direta de cada produto. O Core emite um
código de uso único, válido por um minuto, vinculado à sessão que o
emitiu e ao produto de destino. A troca revalida usuário, empresa, vínculo
e sessão. O código chega ao painel por mensagem entre origens
configuradas. Cada painel recebe sua própria sessão. A loja aplica
seu segundo fator quando configurado, e a AI aplica o papel do workspace.
Sessões já emitidas seguem as regras de revogação dos produtos.

O Hub é a entrada do primeiro incremento. Os formulários diretos
continuam disponíveis. A conta Core é a base para login unificado
em futuras entradas. A assinatura habilita o produto para a empresa
e cada produto autoriza as operações de seus membros.

O piloto é opcional. A API aplica `php artisan core:migrate` no banco
compartilhado antes de ativar `CORE_SINGLE_SIGN_ON_ENABLED` e configurar
`CORE_SINGLE_SIGN_ON_ECOMMERCE_ORIGIN` e `CORE_SINGLE_SIGN_ON_AI_ORIGIN`
com as origens dos dois painéis. O Hub habilita
`NUXT_PUBLIC_CORE_SIGN_ON_ENABLED`. Os dois painéis recebem a URL base
`NUXT_PUBLIC_CORE_API_BASE`, terminada em `/api/v1/core`, e a origem
do Hub em `NUXT_PUBLIC_CORE_SIGN_ON_HUB_ORIGIN`.

Para cada vínculo, o titular chama
`PUT /api/v1/core/companies/{company}/links/{link}/identity` com o
bearer do Core e o token direto do produto em `product_token`.
O mesmo caminho aceita `DELETE` para remover essa associação.
O Hub emite o código em `POST …/links/{link}/sign-on` e o painel
troca o código em `POST /api/v1/core/sign-on/{product}/exchange`.

O provisionamento de lojas pagas mantém o e-mail de ativação do Admin
e, com `CORE_HUB_URL` configurada no Core integrado, acrescenta os
detalhes de acesso ao Hub. Na compra direta, a redefinição da senha
com o token do e-mail confirma o titular da loja. O Core revalida o
administrador e a contratação paga pelo contrato interno do E-commerce.
Ele associa o produto à identidade Core existente ou cria uma identidade
com o hash da senha inicial, preservando as credenciais das contas
existentes. Um registro por pedido impede repetir a operação. Os convites
emitidos por versões anteriores continuam válidos até o prazo original.

Compras iniciadas pelo Hub com uma autorização de empresa usam as
ações locais do Core. A confirmação do provisionamento aplica o
vínculo da empresa e, quando os e-mails coincidem, o vínculo
individual. A entrega pendente continua disponível para reprocessamento.
O Core também associa a identidade do proprietário da AI quando o
provisionamento autorizado entrega o workspace. Cada produto aplica
suas permissões. O Admin usa o fluxo direto de senha e segundo fator.

O webhook assinado do Stripe confirma os pagamentos no E-commerce.
Em desenvolvimento local, um checkout de sandbox também agenda
tentativas limitadas de confirmação na fila já atendida pelo Horizon.
A consulta valida sessão, contratação e assinatura no Stripe antes de
provisionar e enfileirar o e-mail. A reconciliação agendada continua
disponível nos ambientes que executam o scheduler.

O módulo único `Support` é dono dos chamados e evoluirá para compartilhar
mensagens, anexos e operação de atendimento. Pontos de entrada por
produto usam a mesma base. As permissões são verificadas na API no
contexto da loja, da empresa ou do workspace, conforme o chamado.
O suporte operacional é atendido pela loja. O atendimento aos
assinantes pelo Hub e pela Gestão usa empresa e produto.

Nesta etapa, o provider de Support mantém `/api/support/health` e as
rotas `/api/v1/tickets` com resolução de site, token, perfil
administrativo e permissão do módulo de chamados. O modelo continua na
tabela `tickets` e os caminhos de anexos são preservados. O bootstrap
resolve os identificadores do namespace anterior.

A tabela `tickets` registra o produto e o contexto de atendimento.
Chamados antigos recebem o produto `ecommerce` por padrão e mantêm
a chave da loja. Os da AI usam `company_id` e `workspace_id` com
`site_id` vazio. O Core resolve a empresa pelo vínculo ativo do
workspace. A AI usa o workspace do token e exige permissão de
administração do workspace para listar e criar em
`/api/v1/ai/support/tickets`. A consulta filtra simultaneamente
produto, empresa e workspace.

O painel da AI usa essas rotas pelo SDK. A Gestão lista, responde e
resolve chamados da AI em `/api/v1/core/management/support/tickets`
com a sessão de super administrador. O contrato legado para operadores
do Core continua em `/api/v1/core/admin/support/tickets`. A fila é
restrita ao produto AI e pode filtrar empresa e situação. Cada chamado
registra a resposta mais recente e, quando resolvido, a data de
resolução. Atualizações concorrentes são verificadas antes da escrita.
O Hub consulta `GET /api/v1/core/companies/{company}/support/tickets`
pelo SDK, com paginação e filtro opcional `product`. A autenticação
usa a sessão Core. A API exige que a empresa esteja ativa e que o
usuário seja seu proprietário ativo. A consulta combina o
`company_id` gravado no chamado com os vínculos atuais da empresa.
Para a AI, confere também o `workspace_id`. A transferência de um
workspace retira o chamado antigo da consulta no Hub sem transferir
seu conteúdo para a nova empresa. O contrato do Hub retorna assunto,
mensagem, situação, resposta e datas. A consulta exclui registros
com `site_id`, que continuam no atendimento operacional do E-commerce.
O Hub é um ponto de acompanhamento. A abertura segue na AI e o
atendimento segue na Gestão.

## 9. Elínea AI e Paperclip

O Paperclip orquestra a pesquisa na base CSV para workspaces com vínculo
ativo. O runtime e o armazenamento ficam na infraestrutura do Paperclip,
que usa uma versão oficial fixada. A Elínea AI controla campanhas, dados
de empresas, qualificação, rascunhos e decisões de revisão.

O contrato `ProspectingOrchestrator` tipa a criação, a consulta e a
conclusão da tarefa. O adapter usa uma chave de agente criptografada
por workspace e envia uma referência opaca ao Paperclip. O callback
autenticado confirma empresa, agente, tarefa e execução antes de
processar a referência local. Uma ponte Nginx tem duas rotas de tráfego
restritas, com o callback em uma porta interna e a API do Paperclip em
outra. A ponte privada encaminha o callback para o módulo da API
unificada. Consulte o [roteiro de operação](unified-api-deploy.md).

Regras de negócio também não dependem diretamente da OpenAI. Ferramentas futuras terão schemas de entrada/saída, permissões, limites e auditoria. Tenant vem do contexto confiável da execução. Conteúdo externo é dado não confiável; navegação exige proteção SSRF. Orçamento, idempotência e aprovação humana são pré-requisitos para operações que os necessitem.

O primeiro agente é comercial B2B, configurado por produto, oferta, ICP,
segmentos e localidades. O incremento inicial pertence ao módulo `Commercial`
da API AI. A SPA usa o SDK para cadastrar campanhas, importar um CSV do
workspace, iniciar uma pesquisa e revisar os textos. Cada workspace usa
o Paperclip quando vinculado ou a fila Laravel quando opera sem vínculo.
A ação recebe a referência confiável do workspace, reconfirma o vínculo
ativo do solicitante e registra os leads deduplicados por referência de
origem. O módulo avalia critérios explícitos do ICP com dados próprios do
workspace. Os sinais são comparados por igualdade após normalizar acentos,
caixa e espaços. A avaliação armazena os sinais encontrados, faltantes e
de exclusão. O rascunho é construído no servidor a partir da oferta e do
cadastro próprio da empresa.

Os leads são avaliados durante a pesquisa. A reavaliação explícita usa os
dados atuais do CSV e da campanha, com lock por lead, e só pode atualizar
leads pendentes. O painel envia a revisão do rascunho exibido para detectar
alterações concorrentes. A aprovação registra a decisão e o autor. Contatos
comerciais dependem de ação fora desse fluxo.

O Google Places atende a busca ao vivo por ação do operador, dentro da
campanha. A API valida a membership, o papel, o token e os termos da
campanha. O PostgreSQL guarda a credencial criptografada e a cota diária do
workspace. Cada chamada reserva cota em transação e usa um field mask
explícito. A resposta usa `Cache-Control: private, no-store`; nomes e
endereços ficam na consulta ativa do painel. Os logs registram a tentativa
por workspace, campanha, usuário e request ID. O app local tem saída HTTPS
por uma rede de integrações do Compose.

O contrato `DraftGenerator` isola a Responses API do domínio comercial.
A geração parte de uma ação explícita em um lead pendente. A credencial
criptografada e a cota diária pertencem ao workspace. A API reserva uma
tentativa por chave idempotente e libera a transação antes da chamada.
O provedor recebe somente a oferta, o remetente e os dados próprios do
lead selecionado. A resposta estruturada é validada e salva apenas quando
a revisão do lead continua atual. O histórico registra solicitação,
resultado e tokens informados pelo provedor.

O gerenciamento de credenciais requer a membership ativa com papel
`owner` e a ability `tenant.update` do token. A API resolve o workspace
pela sessão e persiste as chaves nos cadastros criptografados de cada
provedor. As respostas expõem apenas metadados. Os testes usam
solicitações padrão, limites próprios e endpoints fixos. O resultado do
teste é associado somente à versão da chave utilizada. Os logs registram
ação, provedor, usuário e workspace.

O MVP completo ainda prevê estágios comerciais posteriores à
qualificação, um catálogo de ferramentas autorizadas e orçamento financeiro.

## 10. Infraestrutura e ambientes

O Deploy existente usa Compose, Traefik, imagens GHCR, MySQL e Redis; mantém os serviços E-commerce e a publicação estática de Site/Admin/Gestão incorporada das correções remotas. Após a migração da AI, o MySQL recebe as tabelas `ai_` ao lado das tabelas do E-commerce e do Core. O PostgreSQL legado permanece como origem preservada durante a transição.

API, Horizon e scheduler usam a mesma imagem do backend. A ativação de cada
módulo depende da configuração do ambiente. O Hub usa o Core. A contratação
e a cobrança do E-commerce continuam disponíveis com AI e Billing desativados.

Domínios atuais como `elinea.com.br`, `api.elinea.com.br`, `admin.elinea.com.br`, `gestao.elinea.com.br` e os mecanismos de domínio personalizado das lojas devem ser preservados. Domínios novos de Core/Hub/AI exigem procedimento explícito de DNS, TLS, CORS, cookies e proxy; exemplos arquiteturais não autorizam mudanças externas.

O Site é gerado estaticamente com a home do ecossistema em `/` e
as páginas comerciais de loja sob `/e-commerce`. O manifesto de
rotas do Site fornece a lista do sitemap e dos redirecionamentos.
A imagem estática do Site instala as regras HTTP 301 no Nginx,
preservando a query e o protocolo recebido pelo navegador.
`/compra-concluida` preserva o endereço de retorno e aguarda o Nuxt
restaurar a rota antes de consultar o pedido no navegador.

O Hub e a SPA da AI são entregues como imagens estáticas independentes.
Um workflow manual gera a imagem do painel selecionado com o SDK e o
UI. As URLs públicas entram no build por ambiente. Cada painel tem
projeto Compose, host Traefik e rollback por digest próprios. Os painéis
autenticam com bearer tokens nas APIs e as rotinas de fila seguem nos
backends que as executam. Consulte o [procedimento da Fase 12](phase-12-infra.md).

| Branch | Papel |
| --- | --- |
| `develop` | Desenvolvimento integrado e homologação |
| `master` | Referência de produção; promoção deliberada após validação |

As duas branches foram verificadas nos nove remotos do escopo de produção, incluindo o Hub, em 21/12/2026. Branches legadas foram preservadas. Os workflows `Publicar imagens` e `Publicar Hub ou painel da AI` são manuais e selecionam fontes pelo ambiente. Push, publicação de pacote, publicação de imagem e deploy são operações distintas.

## 11. Segurança e evolução

Não registrar credenciais ou dados pessoais desnecessários. Segredos reais ficam fora do Git e dos bundles. APIs precisam preservar validação, autorização, isolamento, limites, auditoria e minimização de dados. Controles de agentes ainda planejados não devem ser anunciados como entregues pela fundação.

Testar contratos, tenants, permissões, indisponibilidade e migrações com ambientes separados. Não executar migrations destrutivas, remover volumes ou promover alterações incompletas. Preservar alterações locais preexistentes e registrar limitações de ambiente e falhas anteriores.

As Fases 5 e 6 foram concluídas. A Fase 7 integrou a Gestão aos contratos
administrativos do Core. A Fase 8 entregou e validou localmente o Hub.
A Fase 9 entregou a AI SPA. A Fase 10 validou a navegação contextual entre
Hub e produtos, com logins e acessos diretos independentes. A Fase 11
validou localmente a migração do Site. A Fase 12 preparou e validou
localmente a entrega independente do Hub e da AI SPA. O Hub passou pelo aceite na VPS de homologação, incluindo login e abertura da loja vinculada. A publicação da SPA da AI foi adiada.
A Fase 13 registrou a matriz local e os avisos de dependências que
precisam ser tratados antes do aceite.
[Matriz da Fase 13](phase-13-validation.md).
Consulte o [plano incremental](migration-plan.md)
e o [progresso](progress.md).

O Deploy configura AI e Billing no mesmo backend da plataforma. API,
Horizon e scheduler compartilham a configuração dos módulos. Os proxies
opcionais preservam os contratos legados em `/api/v1` e encaminham pelo
backend do próprio ambiente. Uma ponte privada mantém o Paperclip ligado
ao runtime existente. A preparação dos dados e o rollback seguem o
[roteiro da transição](unified-api-deploy.md).
O aceite em homologação precede a troca em produção, com uma única
origem de escrita por módulo. O fechamento das Fases 11 a 13 inclui
Site e SEO, publicação de Hub e SPA da AI e a matriz final de validação.
