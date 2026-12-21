# Especificação do ecossistema Elínea

Referência funcional e de execução atualizada em 21/12/2026. Decisões técnicas e fronteiras estão em [ARCHITECTURE.md](ARCHITECTURE.md). Este documento distingue requisitos de entregas verificadas; a existência de um requisito não significa que ele esteja implementado.

## 1. Visão do produto

Elínea é o ecossistema de soluções digitais SaaS da Gênios Mídia. Cada solução pode ser contratada e utilizada individualmente, com integração opcional às demais. A fundação compartilhada deve reduzir duplicações e unificar a experiência sem misturar dados e regras operacionais.

O E-commerce existente continua como produto independente. AI é uma solução em construção. Marketing e outros domínios são possibilidades futuras, sem implementação de novos produtos nesta reorganização.

## 2. Objetivo e escopo

Evoluir os projetos existentes, preservando suas funcionalidades, histórico Git, identidade visual e autonomia. A reorganização contempla nomenclatura, UI, SDK, consumidores, Core, Gestão, Hub, AI, site e infraestrutura, nessa sequência incremental.

O workspace reúne repositórios independentes para os frontends, as bibliotecas, o Deploy e o `elinea-api`, backend único dos produtos. As antigas APIs de Core, Billing e AI foram arquivadas. Os módulos residem no backend unificado.

## 3. Públicos e identidades

| Público | Experiência e limite de acesso |
| --- | --- |
| Superadministradores da Gênios Mídia | Gestão interna global e áreas específicas, conforme permissões |
| Administradores e membros de empresas | Hub e soluções contratadas, limitados ao vínculo e às permissões |
| Consumidores finais das lojas | Storefront e identidade de compra; não se tornam administradores do ecossistema |
| Sistemas integrados | Credenciais de serviço com contexto, escopos e validade próprios |
| Agentes de IA futuros | Ferramentas explicitamente autorizadas no contexto confiável da execução |

## 4. Matriz de produtos e aplicações

| Projeto | Resultado esperado | Estado atual |
| --- | --- | --- |
| `elinea-ui` | Fonte oficial de componentes e padrões visuais | Contextos preservados; biblioteca Painel consolidada; adoção em andamento |
| `elinea-sdk` | Fonte oficial de comunicação e contratos compartilháveis | Transporte e clientes segmentados; migração de consumidores em andamento |
| `elinea-api` | Backend modular do ecossistema, a partir do E-commerce | Core, AI e Billing integrados em `/api/v1/core`, `/api/v1/ai` e `/api/v1/billing` |
| `elinea-ecommerce-admin` | Administração das lojas e referência visual | Migração UI/SDK executada, com limitações registradas nos checks |
| `elinea-ecommerce-storefront` | Experiência de compra e personalização por loja | Existente; migração dos consumidores concluída e SSR validado |
| `elinea-gestao` | Administração interna global do ecossistema | Integração local com o Core e administração do E-commerce |
| `elinea-hub-spa` | Portal do cliente, empresas e soluções | Validado na VPS de homologação |
| `elinea-ai-spa` | Painel da solução AI | Sessão, conta, membros e preferências do workspace validados localmente |
| `elinea-site` | Portal comercial do ecossistema | Home institucional e contexto E-commerce validados localmente |
| `elinea-deploy` | Operação e publicação dos projetos | Infraestrutura existente adaptada parcialmente; expansão pendente |

A API recalcula o frete da loja ao criar o pedido. O valor informado pelo cliente serve para detectar mudanças desde a seleção da modalidade.

## 5. Fundação compartilhada

### 5.1. Design System

Manter a segmentação Core, Painel, Storefront e Marketing. Antes de criar um componente local, verificar os recursos existentes no UI. Extrair somente apresentação reutilizável, com props, slots e eventos; formulários e regras específicos ficam no produto.

O E-commerce Admin define layout, navegação, tipografia, cores, grids, filtros, feedback, acessibilidade e responsividade administrativos. Os demais painéis devem consumir esses padrões pelo UI. Site e Storefront preservam suas identidades e a personalização das lojas.

Uma extração só está concluída para um consumidor após atualizar os exports, integrar o componente, executar verificações funcionais/visuais e remover a duplicação comprovadamente equivalente. Preservar pontos de entrada e contratos existentes.

### 5.2. SDK

Centralizar HTTP, configuração, autenticação por contrato, headers, tenant, paginação, serialização, uploads/downloads, erros, timeout e cancelamento. Clientes de Core, E-commerce e AI devem funcionar sem exigir configuração dos outros produtos.

Frontends continuam responsáveis por sessão, rotas e composição. APIs continuam responsáveis por autenticação, permissões, negócio e isolamento. SDK e UI não dependem um do outro em runtime. Não implementar endpoints inexistentes para preencher uma estrutura desejada.

Pacotes devem preservar versionamento semântico, tipos, exports segmentados, testes, build, changelog e documentação. A distribuição atual usa fontes locais; uma estratégia de registry deve ser definida antes de exigir releases independentes sem diretórios irmãos.

### 5.3. Organização do backend

O `elinea-api` agrupa domínios por responsabilidade em `app/Modules`.
`Ecommerce` reúne os domínios das lojas, incluindo autenticação,
contexto de site, catálogo, vendas, pagamentos, finanças e relatórios
operacionais. `Ai` reúne os domínios dos workspaces.
`Core` mantém empresas, membros e vínculos, e `Billing` concentra
as assinaturas do ecossistema. `Support` reúne os chamados, as mensagens
e as regras de atendimento compartilhadas pelos produtos.

`app/Shared` contém utilitários e classes base independentes de
domínio. Capacidades transversais de negócio têm módulo próprio
quando atendem a um fluxo definido para vários produtos. Os relatórios
operacionais de loja pertencem ao E-commerce.
O agrupamento preserva os contratos HTTP, as chaves polimórficas
e a leitura dos jobs enfileirados antes da troca de namespace.

## 6. API Core — fundação concluída

O módulo Core do `elinea-api` usa a conexão `core` e publica sessão,
empresas, vínculos, auditoria e provisionamento em `/api/v1/core`.
O SDK configura essa base para os consumidores. Endereços antigos
podem ser mantidos por proxy para o mesmo backend.

Em MySQL 8.4 descartável, os dois endereços aceitaram sessões emitidas
um pelo outro e respeitaram a revogação compartilhada. O módulo
reutilizou o histórico das quatro migrations existentes e preservou
as tabelas sem prefixo do E-commerce.

Em homologação local, o Core integrado foi ativado e os três
consumidores foram validados no Chromium. O Hub exibiu a empresa e
seus dois vínculos. A Gestão consultou empresas e auditoria com a
sessão de operador. O Site autenticou o proprietário da empresa e
consultou um pedido de teste da AI pelo Core, com resposta simulada
do Billing.

Uma loja em MySQL 8.4 e um workspace em PostgreSQL 17 foram
provisionados pelos fluxos existentes e vinculados automaticamente
em `/api/v1/core`. O E-commerce, a AI e o Core independente
mantiveram o acesso direto pelas rotas já existentes. Depois dessa transição, o Hub foi aceito na VPS de homologação com a API unificada.

O Core mantém empresas, membros, sessões e vínculos com lojas do E-commerce
e tenants da AI. A identidade e as credenciais do Hub, do E-commerce e
da Gestão ficam em `users`. O Core guarda o ID de acesso estável, a
conta correspondente e as permissões em `core_identity_profiles`.
A migração preserva os registros existentes de `users` e os IDs do
Core usados pelos vínculos, pela auditoria e pelas sessões.

Cada produto mantém suas identidades próprias e autoriza o seu acesso.
Durante a transição, planos, assinaturas e cobrança do E-commerce continuam
sob sua API e Gestão. Um vínculo do Core indica uma conta associada a uma empresa
para navegação no Hub. Novos provisionamentos podem confirmar o vínculo por
autorização de proprietário com reprocessamento pelos produtos.

O primeiro incremento do login único usa a sessão do Core no Hub
para abrir o painel de uma loja e o workspace da AI. Cada pessoa
associa explicitamente suas contas de produto, comprovando o controle
com uma sessão local válida de cada produto. O Core usa o vínculo da
empresa para identificar o destino. Cada produto aplica o papel que já
atribuiu à pessoa, com segundo fator do E-commerce quando configurado.
Os formulários diretos de login continuam disponíveis.

Nesta entrega, o vínculo individual é configurado pela API do Core.
O fluxo foi validado localmente em Chromium e MySQL com uma conta
do Core que abriu a loja como administradora e o workspace da AI
como `viewer`, sem novos logins. A AI recusou a criação de campanha
com esse papel. Testes da API também verificaram o papel `staff`
da loja e o segundo fator. Os logins diretos abriram os dois painéis
no Chromium em uma sessão nova.

Nas novas contratações do E-commerce, o e-mail de boas-vindas
continua entregando o endereço do Admin e o link para criar a senha da
loja. O e-mail usa a marca do Site e, quando o Hub está configurado,
inclui seu endereço. A criação da senha pelo link de boas-vindas
confirma o controle do e-mail e conclui o vínculo nas compras diretas.
A conta Core nova usa a mesma senha inicial. Contas Core existentes
são reaproveitadas com suas credenciais. A loja entra em uma empresa
própria salvo quando o pedido já tem uma empresa autorizada.

Uma compra autorizada no Core vincula a loja à empresa após o
provisionamento. Quando o titular do produto corresponde ao
proprietário que iniciou o provisionamento, o vínculo individual
também é automático. A AI aplica essa regra ao concluir o
provisionamento do workspace autorizado.

O `Support` do `elinea-api` é o módulo único de atendimento para
E-commerce, AI e produtos futuros. Cada produto pode oferecer um ponto
de entrada próprio. O escopo do chamado e as permissões determinam quem
pode visualizar, responder e atender. O E-commerce mantém os chamados
operacionais restritos à loja. O atendimento da Elínea aos assinantes
usa o contexto de empresa e produto no Hub e na Gestão.

O primeiro passo da migração move o suporte existente para
`app/Modules/Support`, mantendo a tabela `tickets`, os anexos,
as rotas e as permissões atuais. A AI cria e consulta chamados na
mesma tabela. Proprietários e administradores abrem e acompanham
chamados no painel da AI, usando o workspace autenticado e o vínculo
ativo com a empresa no Core. Operadores atendem pela fila da Gestão.
O fluxo completo foi validado localmente no Chromium e no MySQL 8.4,
com abertura, resposta e resolução, e preservação de um chamado do
E-commerce na mesma tabela.
Em Suporte no Hub, o proprietário consulta os chamados de atendimento
da empresa selecionada. A lista filtra por produto e exibe situação,
mensagem e resposta mais recente. O Core exige a propriedade ativa
da empresa e um vínculo atual com o produto. Para a AI, o workspace
também deve corresponder ao vínculo. Nesta etapa, a AI é a origem
dos chamados por empresa. Os chamados de loja continuam no painel
do E-commerce, com as permissões atuais.

## 7. Gestão global

Evoluir `elinea-gestao`, sem criar outra aplicação de gestão global. Preservar funcionalidades atuais e organizar:

- Dashboard e indicadores disponíveis.
- Ecossistema: empresas, membros e vínculos com lojas do E-commerce e tenants da AI.
- Soluções: administração específica de E-commerce e, quando disponível, AI.
- Sistema: papéis, permissões, auditoria e configurações.

Funções globais consumirão Core; funções operacionais de cada produto continuarão na sua API. Utilizar UI e SDK oficiais. Métricas financeiras exigem fonte real e regras definidas, sem dados fictícios apresentados como operação.

A Fase 7 integrou indicadores, empresas, usuários, vínculos e auditoria
do Core à Gestão. A área Ecossistema usa a sessão habitual de super
administrador e a base `NUXT_PUBLIC_API_BASE` da API unificada.
**Sistema → Super administradores** lista e cadastra contas internas
na tabela `users`. O nível super é atribuído pelo servidor.
O financeiro e as áreas operacionais existentes continuam no E-commerce.

## 8. Hub — validado localmente

Criar `elinea-hub-spa` seguindo a base Nuxt/Vue e os padrões administrativos compartilhados. Navegação prevista: visão geral, minhas soluções, explorar soluções, assinaturas, financeiro, usuários, configurações e suporte.

O usuário deve selecionar uma empresa autorizada e visualizar as soluções contratadas, com descrição, plano, status e acesso quando disponíveis. Exibir apenas ofertas efetivamente disponíveis para contratação. Gerenciamento da conta, membros e permissões utilizará contratos reais do Core.

O Hub não contém funcionalidades operacionais dos produtos, não possui API exclusiva sem justificativa e não é proxy obrigatório de acesso às soluções. Novos componentes genéricos e serviços reutilizáveis devem nascer no UI/SDK.

O Hub usa a sessão Core para listar empresas e contas vinculadas. O
proprietário consulta, adiciona e remove membros cadastrados. Os endereços
de produto, contratação e contato externo de suporte são opcionais.
A consulta em Suporte usa a sessão do Core. Quando há uma loja
vinculada, o faturamento pode ser aberto no painel do E-commerce.
O Hub reapura o vínculo ao abrir uma solução e encaminha o identificador
da loja ou workspace. Cada produto autentica com sua própria sessão e
permite entrada direto pelo seu endereço. A contratação pelo Hub pode
sugerir a empresa, que o Site confere após autenticar o proprietário no
Core. Plano, estado comercial e permissões operacionais continuam sob
as APIs dos produtos.

## 9. E-commerce — preservação obrigatória

Preservar o funcionamento dos módulos efetivamente existentes: lojas, catálogo, clientes, carrinho, checkout, pedidos, pagamentos, promoções, estoque, entregas, temas, relatórios e integrações conforme o código real. A enumeração não autoriza implementar recursos novos ausentes.

Manter o Admin para lojistas e a Gestão para operações internas autorizadas. Preservar no Storefront compra, sessões de consumidores, identificação por hostname, personalizações e domínios próprios.

Integrar progressivamente empresas e vínculos ao Core, preservando os contratos legados e a autoridade de cada produto. O E-commerce continua responsável por suas assinaturas existentes e pelos pagamentos das lojas.

### 9.1. Serviço de assinaturas do ecossistema

Billing integra o `elinea-api` em `/api/v1/billing`. No ambiente local,
usa o MySQL da plataforma com tabelas `billing_` e mantém seu histórico
de migrations separado. SQLite e PostgreSQL permanecem disponíveis
para ambientes que ainda usam essas bases.
Seu destino é manter catálogo comercial, contas de cobrança por empresa, preços, assinaturas e
estado de pagamento dos produtos do ecossistema. A unidade comercial é a
assinatura de uma loja ou workspace. O Site abre a contratação nas páginas
de cada solução, o Hub mostra as assinaturas e a Gestão administra os
planos e a cobrança. Core mantém a autoridade sobre empresas e membros.

O primeiro incremento cobre a Elínea AI. Um proprietário de empresa Core
consulta a oferta no Site e abre o checkout recorrente do Stripe em
sandbox. O serviço identifica a compra, verifica a confirmação assinada do
provedor e exibe a situação no Site. A confirmação do pagamento e a
disponibilidade do workspace são estados distintos.

Os testes locais cobrem autorização por empresa, idempotência,
confirmação por webhook e atualização de assinaturas. O Cashier
continua responsável pelas assinaturas do E-commerce. O Billing
reutiliza o SDK PHP já instalado, com a versão da API Stripe fixada
no cliente da AI. A URL independente mantém compatibilidade por
encaminhamento das rotas legadas.

Na validação local, o Site consultou o preço real de R$ 99/mês,
abriu o checkout em sandbox e consultou o pedido pendente após
o retorno. SQLite e PostgreSQL reutilizaram o histórico de migrations.
As assinaturas e os eventos da prévia anterior foram representados
por dados de teste porque os arquivos SQLite originais estavam ausentes.

O provisionamento automatizado, a criação de empresas durante a compra,
a administração comercial pelo Hub e Gestão e a operação em produção
entrarão em etapas próprias. A transferência de assinaturas do E-commerce
exige reconciliação e ponto de corte aprovados, preservando os identificadores
no provedor, os ciclos e as condições vigentes dos clientes.

## 10. Elínea AI

### 10.1. Fundação existente

A AI entrou no `elinea-api` em `/api/v1/ai`. Seus 26 endpoints
preservam os contratos de identidade, workspace, configurações, membros,
campanhas, pesquisa e revisão, além dos health checks. O endereço
legado em `/api/v1` pode encaminhar para o mesmo módulo após a cópia.
Consulte o [roteiro de compatibilidade](unified-api-deploy.md).

O MySQL compartilhado guarda as tabelas `ai_` em uma conexão própria.
A cópia do PostgreSQL preserva IDs e sequências, sessões, vínculos do
Core, histórico comercial e credenciais criptografadas com a chave
original da AI. O Paperclip mantém runtime e armazenamento próprios.

A homologação local validou a cópia de PostgreSQL 17 para MySQL 8.4,
sessões aceitas e revogadas pelos dois endereços, leitura e escrita no
mesmo banco e provisionamento vinculado ao Core. A fila Redis processou
uma nova pesquisa, e os leads continuaram pendentes de revisão humana.
A SPA abriu no Chromium a campanha e os leads copiados. O ambiente
usou dados de teste e respostas simuladas dos provedores externos.

A Fase 9 entregou a SPA com login próprio por workspace, visão geral da
conta, membros paginados e preferências de idioma e fuso horário conforme
as permissões efetivas da API.

### 10.2. Primeiro agente — prospecção comercial

**Commercial Prospecting Agent:** identificar, pesquisar e qualificar empresas B2B para os produtos e serviços configurados pelo tenant. Nome, produto, ICP, segmentos, localidades, metas e instruções não podem depender de regras específicas do Elínea no código do agente.

O primeiro incremento local oferece **Campanhas** na SPA. Proprietários e
administradores podem cadastrar a oferta, o ICP, os segmentos, as localidades
e o limite de leads. A pesquisa compara segmentos e localidades com uma
base CSV importada no workspace, respeita o limite da campanha e guarda a
referência de origem. O operador configura sinais obrigatórios e de exclusão
a partir do ICP. A coluna opcional `sinais_icp` do CSV contém os sinais
verificados de cada empresa, separados por `|`. A avaliação mostra a
porcentagem de critérios obrigatórios encontrados e a evidência usada.

Uma empresa é qualificada quando atende aos critérios obrigatórios.
Sinais ausentes ficam a confirmar. A avaliação zera quando encontra um
sinal de exclusão ou quando o segmento ou a localidade estão fora da
campanha. Empresas qualificadas
ou com dados a confirmar recebem um rascunho baseado no cadastro e na
oferta. O operador pode reavaliar leads pendentes e editar, aprovar ou
rejeitar a abordagem. Membros com papel de consulta acompanham o resultado.

**Rascunhos com OpenAI.** Na revisão de um lead elegível e pendente, o
operador pode solicitar um novo rascunho a partir da oferta e dos dados
próprios da empresa. A geração usa a credencial e a cota do workspace.
O painel mantém o rascunho anterior em caso de falha. O texto gerado
aguarda edição e aprovação ou rejeição pela equipe.

**Pesquisa ao vivo no Google Places.** Proprietários e administradores
podem consultar empresas por um segmento e uma localidade da campanha.
O painel exibe o nome, o endereço, a atribuição e o link para o Google
Maps durante a consulta. Os resultados do Google não são gravados na
base de leads. O workspace tem credencial própria e cota diária. A base
CSV continua disponível para prospecção com dados próprios e revisão de
abordagens. [Políticas do Google Places](https://developers.google.com/maps/documentation/places/web-service/policies)

**Orquestração com Paperclip.** Ao iniciar a pesquisa na base CSV de um
workspace vinculado, a API cria uma tarefa para o agente HTTP da empresa
no Paperclip. A execução aciona a pesquisa, a deduplicação, a qualificação
pelo ICP e a preparação de rascunhos na Elínea AI. Cada abordagem segue
pendente de revisão no painel. Workspaces sem vínculo usam a fila Laravel.
Google Places e a geração de rascunhos com OpenAI continuam disponíveis
por ação do operador.

Fluxo previsto para o agente completo:

1. Usuário cadastra campanha, produto/base comercial e ICP.
2. Define segmentos, localidades, quantidade desejada e limites.
3. Uma tarefa é encaminhada ao Paperclip pelo adapter verificado.
4. Ferramentas autorizadas localizam empresas e obtêm detalhes.
5. Resultados são normalizados e deduplicados dentro do tenant.
6. Informações são analisadas e leads recebem qualificação/pontuação.
7. É gerada uma abordagem comercial personalizada.
8. Leads entram no pipeline, com histórico e origem rastreáveis.
9. Usuário revisa e aprova as abordagens.

**Não enviar mensagens comerciais automaticamente na primeira versão.** Aprovar um texto não implica uma integração de envio disponível ou autorizada.

### 10.3. Domínios e dados planejados

Evoluir os módulos Agents, Orchestration, Integrations, Commercial, Automation, Knowledge, Audit e Usage sobre a fundação existente. O módulo Tenancy mantém identidade própria; associação com outra solução acontece por integração opcional.

Entidades candidatas, refinadas ao implementar cada necessidade: agentes/configurações/ferramentas; referências de tarefas e execuções; integrações e credenciais criptografadas; campanhas e ICP; leads, contatos, qualificações e atividades; estágios e follow-ups; bases/documentos de conhecimento; solicitações de aprovação; auditoria e consumo. Não duplicar entidades internas do Paperclip sem necessidade de domínio.

Pipeline previsto: `prospected`, `qualifying`, `qualified`, `disqualified`, `contact_pending`, `contacted`, `follow_up`, `meeting_scheduled`, `proposal_sent`, `won`, `lost`. Movimentações devem registrar histórico; transições e permissões serão validadas pelo backend.

### 10.4. Ferramentas e integrações planejadas

Ferramentas iniciais: `search_businesses`, `get_business_details`, `analyze_business_website`, `create_lead`, `update_lead`, `qualify_lead`, `generate_sales_approach`, `get_campaign`, `get_product_knowledge`, `create_follow_up` e `request_human_approval`.

Cada ferramenta precisa de descrição, schemas de entrada/saída, validação, permissões, contexto confiável do tenant, limites, auditoria e erros controlados. O modelo não informa um tenant arbitrário. Não permitir comandos, SQL livre ou recursos não autorizados. Conteúdo de sites não altera instruções ou permissões do agente.

O adapter de Google Places usa Text Search (New) com credencial criptografada
por workspace. Cada pesquisa reserva uma consulta da cota diária e faz
uma chamada externa por clique. A geração usa a Responses API da OpenAI
com saída estruturada e uma cota independente de tentativas por workspace.
O catálogo de ferramentas, o orçamento financeiro e as integrações de
envio permanecem planejados.

Em **Configurações → Integrações**, o proprietário do workspace pode
cadastrar, testar, trocar e desativar as chaves da OpenAI e do Google
Places. O painel exibe apenas o estado da configuração, a cota e a data
e o resultado do último teste. A chave é aceita em um campo protegido
e guardada criptografada. Trocar ou desativar limpa o resultado do
teste da chave anterior e preserva o consumo diário.

Integração com E-commerce ou outros sistemas exige APIs/MCP/webhooks reais, contratos, escopos, timeouts e tratamento da indisponibilidade. Documentação oficial e revisão implantada do Paperclip devem ser consultadas antes de codificar o adapter; nenhum endpoint pode ser inventado.

### 10.5. API operacional

O módulo usa `/api/v1/commercial` para campanhas, importação de empresas,
execução de pesquisas, configuração de critérios, qualificação e revisão de
abordagens. Na campanha, `GET /places` consulta a disponibilidade da integração e
`POST /places/search` executa a consulta ao vivo.
O workspace consulta a cota de geração em `GET /draft-generation`.
Na rota de um lead, `POST /draft` gera o texto para revisão.
A configuração de chaves usa `/api/v1/tenant/integrations`.
A pesquisa em `POST /campaigns/{campaign}/runs` mantém o contrato, com
acompanhamento na tela da campanha. O vínculo do Paperclip é administrado
por comando interno. A API registra as referências da tarefa e da
execução e verifica o callback por workspace. A administração de agentes
pelo painel, novos conectores, estágios posteriores à qualificação,
consumo e orçamento permanecem no escopo futuro.

Exigir paginação, filtros/ordenação permitidos, validação, respostas documentadas, autorização, isolamento e idempotência conforme a operação. Manter OpenAPI sincronizada com as rotas reais.

### 10.6. Demonstração e aceite do MVP

**Google Places validado em 30/11/2026.** O usuário configurou uma chave
válida da Places API (New) no workspace de teste `places-demo` e confirmou
que a pesquisa pelo painel retornou empresas reais na campanha
**Farmácias no Sul Fluminense**. O teste confirmou o fluxo de consulta
ao vivo da campanha com o provedor real.

**Qualificação pelo ICP e rascunhos validados em 01/12/2026.** O usuário
testou a qualificação por sinais do ICP e os rascunhos de abordagem pelo
painel, na campanha **Farmácias do Sul Fluminense** do workspace de teste
`icp-demo`. A validação usou a base CSV fictícia preparada para a prévia.

**Tela de Integrações validada em 01/12/2026.** O usuário confirmou o
funcionamento de **Configurações → Integrações** com chaves da OpenAI e do
Google Places na prévia do workspace `integracoes-demo`, com acesso de
proprietário.

**Paperclip validado em 01/12/2026.** O usuário confirmou pelo painel
a pesquisa de leads com Paperclip e a revisão das abordagens no
workspace de teste `paperclip-demo`, preparado com uma base CSV
fictícia. A validação técnica usou a imagem oficial do Paperclip
`v2026.1117.0` em modo autenticado e PostgreSQL 17. No Chromium,
o rascunho permaneceu pendente após a conclusão da tarefa até a
aprovação explícita pelo operador.

Seeder futuro: tenant Gênios Mídia; produto Elínea E-commerce, plataforma SaaS para pequenos lojistas; público de farmácias, farmácias de manipulação e pequenos varejistas; localidades Volta Redonda, Barra Mansa, Resende e Sul Fluminense. Objetivo: identificar potenciais contratantes de e-commerce. Leads de exemplo devem ser fictícios e claramente identificados; não constituem resultado real de prospecção.

Aceite exige testes de isolamento, ferramentas, processamento assíncrono, mocks Paperclip, falhas de fornecedores, deduplicação, pipeline, aprovações, idempotência, limites e orçamento. A AI deve funcionar sem contratação ou disponibilidade do E-commerce.

## 11. Site institucional — migração validada localmente

Apresentar Elínea como ecossistema desenvolvido pela Gênios Mídia. Preservar a identidade atual e migrar conteúdo específico de E-commerce para `/e-commerce`, após mapear as rotas reais. Páginas institucionais globais permanecem fora desse contexto conforme sua finalidade.

A home apresenta as soluções e a integração opcional. A área do
cliente aponta para o Hub quando ele está disponível. A oferta da
AI continua identificada como experimental.

O conteúdo, os preços e o checkout da loja foram preservados sob
`/e-commerce`. A home apresenta a AI em desenvolvimento e oferece
acesso ao Hub quando há uma URL pública configurada. A geração
estática inclui os metadados canônicos, Open Graph, sitemap e robots.
O Nginx devolveu 301 nos endereços antigos, com os parâmetros preservados,
no build local e no domínio de homologação.

## 12. Requisitos transversais e operacionais

- Isolamento multitenant e autorização efetiva nas APIs.
- Segredos fora do Git e frontend; criptografia de credenciais externas quando introduzidas.
- Validação, rate limiting e logs com minimização de dados pessoais.
- Aprovação humana para operações sensíveis e trilha de decisão.
- Idempotência em provisionamento e efeitos externos; retries não podem duplicar ações.
- Limites de execução, uso e custos antes de workloads de agentes/LLM.
- Proteções SSRF e prompt injection antes de navegação e ferramentas externas.
- Retenção de dados, auditoria e práticas compatíveis com princípios da LGPD, sem declarar certificação ou conformidade integral pela existência de uma funcionalidade.
- Compatibilidade dos contratos, personalização de lojas, acessibilidade e responsividade.
- Independência de desenvolvimento e publicação; integrações opcionais falham de modo controlado.

Esses requisitos devem ser verificados na fase que introduz cada operação. A fundação atual não entrega todos os controles futuros de agentes.

## 13. Execução incremental

| Fase | Entrega / aceite | Situação registrada |
| --- | --- | --- |
| 1 — Diagnóstico | Nove repositórios, dependências, baseline, riscos e plano verificáveis | Concluída |
| 2 — Reorganização | Nomes locais e referências; preservar Git/remotos e comportamento | Concluída |
| 3 — UI | Biblioteca Painel, contratos e Storefront preservados, testes/build | Concluída para a biblioteca |
| 4 — SDK | Clientes independentes, transporte/contratos e compatibilidade testados | Concluída para a biblioteca |
| 5 — Consumidores | Admin primeiro; Gestão, Storefront e Site; equivalência antes de remover duplicações | Concluída |
| 6 — Core | Módulos essenciais, autoridade de dados, tenancy, acesso e SDK real | Concluída. API e SDK entregues. Suíte aprovada em PostgreSQL 17.12 |
| 7 — Gestão | Administração global, áreas específicas, UI/SDK e Core | Concluída localmente |
| 8 — Hub | Empresa, soluções, acesso e conta sobre Core/UI/SDK | Concluída localmente |
| 9 — AI | Integração progressiva e SPA conforme capacidades reais da API | Concluída localmente |
| 10 — Integração | Autenticação por produto, contratação independente, revogação de vínculos, tenants e acesso direto/Hub | Concluída localmente |
| 11 — Site | Home de ecossistema, conteúdo preservado e SEO/301 verificados | Concluída em homologação. Redirecionamentos, sitemap e retorno do checkout do E-commerce aprovados |
| 12 — Infraestrutura | Publicação independente do Hub e da SPA da AI, com configuração e retorno por painel | Hub aceito em homologação, incluindo login e abertura da loja vinculada. Publicação da AI adiada |
| 13 — Validação | Matriz final de builds, testes, segurança, visual e documentação | Matriz local executada. Pendências de segurança e homologação |

O roteiro interno da AI possui fases próprias de fundação, orquestração, comercial, integrações e validação; sua numeração não substitui a sequência global acima. Não implementar todas as fases simultaneamente.

### Levantamento para fechamento

- **API unificada.** O Deploy configura AI e Billing no `elinea-api`,
  executa as migrations dos módulos ativos e oferece proxies opcionais
  para os endereços legados e uma ponte privada do Paperclip. A importação
  da AI e a reutilização do banco do Billing seguem o
  [roteiro da transição](unified-api-deploy.md).
  O ensaio local com dados fictícios está concluído. Falta repetir com
  os dados e integrações do ambiente de homologação. O corte em produção
  exige aceite e uma única origem de escrita por módulo. Core, AI e
  Billing já atendem as portas antigas localmente por proxy. Os projetos
  independentes foram arquivados. O Paperclip entrega o callback pela
  ponte privada para o `elinea-api`. O Billing preserva a assinatura de
  teste recuperada do Stripe e foi validado com um novo checkout no sandbox.
- **Support.** O Hub consulta por empresa e produto, a AI abre e
  acompanha chamados do workspace e a Gestão responde e resolve.
  Os três fluxos usam `tickets`. A publicação e a revalidação em
  homologação seguem o roteiro da API unificada.
- **Fase 12.** O Hub foi aceito em homologação. A conta de teste
  abriu a loja vinculada e o Admin recebeu o mesmo identificador. O
  login único está desativado na configuração publicada. O aceite da
  SPA da AI fica para a ativação do produto.
  [Relatório da Fase 12](phase-12-infra.md).
- **Fase 13.** A matriz local cobriu builds, contratos, isolamento,
  navegador e SEO. A API unificada ficou sem avisos no Composer. Os
  lockfiles npm e Yarn do Storefront, do Admin, da Gestão e do Site
  ficaram sem alertas críticos. A revisão dos alertas restantes e a
  verificação com os domínios e serviços de homologação seguem abertas.
  [Matriz da Fase 13](phase-13-validation.md).

A criação do workspace da AI a partir da assinatura paga segue no
roteiro comercial da AI. O Billing registra a confirmação e o Core
vincula o workspace no provisionamento.

Cada fase registra objetivo, projetos, arquivos criados/alterados/removidos, recursos migrados, dependências, testes/builds executados, resultados, decisões, riscos, bloqueios, pendências e próxima etapa. Bloqueios de segurança suspendem somente operações afetadas. Manter evidências versionáveis no Deploy e ADRs próximos ao domínio responsável.

## 14. Validação existente e limites

Os relatórios registram UI com 26 testes e SDK com 62 testes aprovados, além de builds e checks das bibliotecas. Admin e Gestão tiveram builds aprovados e verificações de navegador em telas específicas. Na rodada mais recente, os dois typechecks retornaram código zero. A integração do plugin Vue Router/Volar ainda emite um aviso.

A baseline também registra falhas anteriores no backend E-commerce e em duas assertions SSR do Storefront. A sincronização GitHub repetiu testes de UI/SDK, nove arquivos Node do Admin, três da Gestão e oito testes Python de infraestrutura. Consultar relatórios para comandos, ambiente, extensão e resultados; esses números são históricos, não uma execução nova causada por este documento.

As branches `master` e `develop` foram verificadas nos nove remotos em 25/11/2026. `master` representa produção; `develop`, desenvolvimento/homologação. O código da reorganização foi publicado em `develop`; não houve deploy nem promoção para branches de produção existentes. Push não comprova release de pacote, imagem ou ambiente.

## 15. Critérios finais de aceite

A reorganização só será concluída quando todas as fases aplicáveis tiverem evidências de aceite: funcionalidades preservadas, UI/SDK efetivamente consumidos, duplicações removidas com segurança, Core/Gestão/Hub operacionais, AI independente conforme escopo real, tenancy preservada, site e SEO migrados, infraestrutura adequada e documentação atualizada.

Nenhuma etapa pode apagar histórico/dados, sobrescrever mudanças locais, introduzir dependência comercial obrigatória entre produtos, duplicar recursos oficiais, promover funcionalidades fictícias, executar migration destrutiva ou modificar produção sem autorização específica.

Retomada: repositório financeiro da Gestão centralizado no SDK, com 64 testes do SDK e 39 da Gestão aprovados; build aprovado e nove diagnósticos de typecheck naquela rodada. Evidência em [relatório financeiro](baseline/phase5-gestao-finance-sdk.json).

Widgets e layout/tema da Gestão foram integrados ao UI, com 32 testes do UI, 39 da Gestão, 40 do Admin e 31 checks de paridade SSR/CSS aprovados. O usuário confirmou a validação visual da Gestão em seu ambiente. Os resultados automatizados da rodada anterior constam no [relatório de UI](baseline/phase5-gestao-ui.json).

Retomada de 27/11: Site utiliza o SDK para planos, termos e contratação pública; recuperação de senha do Storefront migrada no Nitro, sem alterações no seu visual. SDK com 68 testes, Site com 22 e Storefront com 31 testes sem sockets aprovados; builds e typechecks de Site/Storefront aprovados. Evidência em [consumidores públicos](baseline/phase5-public-consumers.json).

Aceite SSR do Storefront registrado com 17 cenários aprovados no Nitro compilado, usando requisições em memória e uma API fictícia. As duas falhas de catálogo da baseline foram corrigidas na fixture de WhatsApp.

A Fase 5 foi concluída com a confirmação do usuário e as verificações registradas na [matriz de aceite](phase-05-consumers.md#aceite-final-da-fase-5). A Fase 6 foi concluída após a validação da API Core em PostgreSQL 17.12, com 7 testes e 136 verificações aprovadas. Consulte o [relatório da Fase 6](phase-06-core.md).

A Fase 7 foi implementada e validada localmente, com 40 testes da Gestão e verificação no Chromium integrado à API Core. Consulte o [relatório da Fase 7](phase-07-gestao.md).

A Fase 8 foi validada no Chromium com a API Core real e SQLite descartável.
Consulte o [relatório da Fase 8](phase-08-hub.md).
O [relatório da Fase 9](phase-09-ai-spa.md)
registra a validação da AI SPA. O
[relatório da Fase 10](phase-10-integracao.md)
registra os fluxos integrados e o acesso direto. O
[relatório da Fase 11](phase-11-site.md)
registra o aceite local do Site.

A Fase 12 validou as imagens Docker, os projetos Compose independentes,
o acesso direto à AI e o acesso pelo Hub no Chromium com APIs simuladas.
Os testes da API unificada cobriram login único e CORS. Em homologação,
o Hub foi aceito após a verificação dos domínios, da sessão autenticada
e da abertura da loja vinculada no Admin.
[Relatório da Fase 12](phase-12-infra.md).

## 16. Referências de execução

- [Diagnóstico técnico e baseline](phase-01-diagnosis.md).
- [Plano incremental e critérios de aceite](migration-plan.md).
- [Progresso e cuidados para retomada](progress.md).
- [Relatório da migração de consumidores](phase-05-consumers.md).
- [Branches e ambientes](github-branches.md).
- [README do UI](https://github.com/xploter13/elinea-ui/blob/develop/README.md) e [README do SDK](https://github.com/xploter13/elinea-sdk/blob/develop/README.md).
- [Módulos do backend e operação](https://github.com/xploter13/elinea-api/blob/develop/docs/context.md).
- [ADRs do ecossistema](adrs/0001-independent-products.md).

Estes arquivos na raiz documentam o workspace; não criam um repositório agregador. O registro versionável das fases continua no `elinea-deploy`, com documentos específicos de cada projeto mantidos em seu próprio repositório.

Antes da Fase 8, o Core passou a usar o MySQL local do E-commerce com prefixo `core_` e concentrou-se em empresas, membros e vínculos. A alteração foi validada sem mudanças nas tabelas legadas.
