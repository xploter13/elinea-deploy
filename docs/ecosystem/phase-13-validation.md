# Fase 13 — Validação local do ecossistema

A matriz usou cópias temporárias dos repositórios, dependências dos
lockfiles, dados fictícios e serviços isolados. A execução usou PHP 8.4,
Node 24, Yarn Classic para UI e SDK, npm para as aplicações Nuxt e
Chromium via Playwright 1.64.1.

## Builds e testes

| Projeto | Resultado local |
| --- | --- |
| API unificada | 403 testes. Cobertura de login único, permissões, empresas, workspaces, Support e separação entre Billing e Cashier. |
| APIs independentes de AI, Core e Billing | 54, 8 e 5 testes, respectivamente. Billing validado a partir da cópia local disponível. |
| SDK e UI | 73 e 32 testes, builds, typechecks e lint aprovados. O UI registrou 20 avisos de lint. |
| Admin e Gestão | 20 e 40 testes, geração estática e typechecks aprovados. O typecheck usa o `vue-tsc` do UI, conforme o procedimento registrado na Fase 5. |
| Storefront | Builds Nitro e Docker com Node 22, typecheck e 51 testes aprovados. A suíte SSR cobre temas, catálogo por hostname, isolamento de contatos e checkout. |
| Site | 6 testes, geração estática e typecheck aprovados. |
| Hub e AI SPA | 3 testes por projeto, geração estática e typechecks aprovados. |
| Deploy | 9 testes de infraestrutura, dry runs e ensaio Compose com 30 verificações HTTP. |

O build SSR do Storefront revelou que o entry point do SDK carregava
tipos de navegador em código compilado sem a biblioteca DOM. O módulo de
login único passou a tipar apenas a interface de mensagens que usa. O
build SSR e a comunicação entre o Hub e a SPA da AI passaram após o ajuste.

A validação estrita do Composer aprovou os manifests das três APIs
independentes. Na API unificada, o manifesto é válido e o modo estrito
retornou aviso pela versão exata do SDK do Mercado Pago.

## Navegador e compatibilidade

- Admin e Gestão foram exercitados com seus builds estáticos no Nginx,
  em desktop claro e escuro e em celular. Os testes conferiram ausência
  de overflow e erros JavaScript, abertura do menu mobile e Escape.
  O Admin também passou pela confirmação nativa com foco contido e
  cancelamento. As capturas registram a aparência atual das telas.
- A comparação estrutural da Gestão com o commit histórico
  `e05c7c7` divergiu no shell. As rotas acrescentadas à navegação são
  `/ecossistema` e `/sistema/super-administradores`. As rotas presentes
  na referência continuam no resultado atual. O teste de paridade
  integral permanece com essa diferença registrada.
- O Site passou por 24 redirecionamentos HTTP 301 com preservação da
  query e 18 URLs canônicas, além de sitemap e robots. No Chromium,
  a home passou por cinco larguras e os checkouts de loja e AI foram
  exercitados com respostas simuladas.
- O Chromium conferiu login direto da AI, recarga de campanhas e abertura
  da AI pelo Hub. A AI abriu um chamado, a Gestão respondeu e resolveu,
  e o Hub exibiu a resposta com filtro por empresa e produto. As APIs
  foram simuladas no navegador. A suíte PHP verificou o fluxo persistido,
  incluindo permissões e isolamento entre empresas.
- O ensaio Compose repetiu a importação da AI para MySQL, a reutilização
  do banco do Billing, a compatibilidade dos endereços, CORS, o webhook
  assinado e o callback autenticado com Paperclip simulado.
- A busca por padrões de chaves Stripe, AWS e chaves privadas nos
  diretórios públicos gerados terminou sem correspondências.

## Auditoria inicial de dependências

| Projeto | Fonte | Críticos | Altos |
| --- | --- | ---: | ---: |
| API unificada | Composer | 1 | 4 |
| APIs independentes de AI, Core e Billing | Composer | 0 | 0 |
| Admin e Gestão | npm, por projeto | 7 | 14 |
| Storefront | npm | 4 | 13 |
| Site | npm | 4 | 11 |
| Hub e AI SPA | npm, por projeto | 0 | 1 |
| SDK | Yarn | 3 | 16 |
| UI | Yarn | 3 | 20 |

As contagens refletem a classificação emitida por cada ferramenta para
o respectivo lockfile. Elas incluem ferramentas de build e dependências
transitivas. O alerta crítico do `laravel/framework` se refere a uma
dependência de execução da API. No Storefront, a revisão precisa conferir
também as dependências empacotadas no servidor Nitro. Para Hub e AI SPA,
o alerta alto identificado é do `tar` usado durante o build.

## Primeira rodada de correções

A API unificada atualizou nove pacotes no `composer.lock`, incluindo
Laravel de 12.62.0 para 12.75.0, cinco componentes Symfony de execução,
Symfony YAML, CommonMark e Flysystem. As restrições de
`composer.json` foram preservadas. O Composer retornou zero avisos
com e sem as dependências de desenvolvimento. Passaram os 403 testes
da API, com 3.540 verificações, e o check de requisitos da plataforma.
As imagens atualizadas passaram pelo ensaio Compose com 30 checks HTTP,
incluindo o webhook de teste e o callback privado do Paperclip simulado.

No Storefront, a atualização direcionada de `cross-spawn` e
`shell-quote` baixou de quatro para dois os alertas críticos do npm.
As versões seguras de `simple-git` e `@simple-git/argv-parser` exigem
revisar a cadeia do Nuxt DevTools. Um segundo lockfile, com Nuxt
4.7.1, zerou os alertas críticos do npm em cópia de teste. Essa cópia
passou pelo typecheck, pelo build da imagem com Node 22 e pelos 85
testes que o executor do Node 22 contabilizou, incluindo SSR.
Restaram um alerta alto no `tar` e nove moderados nessa auditoria.

## Correção dos alertas críticos do Storefront

O Storefront passou a exigir Nuxt 4.7.1 como versão mínima. Os lockfiles
npm e Yarn resolvem Nuxt 4.7.1, Nitro 2.14.0, Vue 3.5.47 e DaisyUI 5.7.22.
As auditorias dos dois lockfiles retornaram zero alertas críticos. O npm
listou um alerta alto no `tar` e nove moderados. O Yarn listou 37 avisos
altos, 20 moderados e 11 baixos em sua contagem por aviso.

Passaram a instalação imutável com Yarn 4.17.0, o typecheck, os builds
Nitro e SSR e 72 testes. A imagem de publicação passou pelo Dockerfile
com `npm ci` e Node 22. O Yarn ainda emitiu avisos de dependências pares
de Vite e Rolldown. O Nuxt sinalizou a referência a `/privacidade` no
componente de consentimento.

A primeira comparação detectou que a ordem do CSS alterava a tipografia
da home, dos cabeçalhos e dos cards. O ajuste de especificidade preservou
os valores da referência. O DaisyUI do Yarn foi alinhado à versão da
imagem npm para preservar também o visual da navegação do catálogo.

No Chromium, as 28 comparações pixel a pixel dos dois builds com
a imagem de referência da revisão `827ce83` passaram com zero
pixels diferentes. A matriz usou duas lojas fictícias, viewport de
1440 × 1000 e 390 × 844 e sete cenários de home, listagem, produto,
carrinho e checkout, incluindo o modo catálogo. Os redirecionamentos
do carrinho e do checkout do catálogo para a listagem também passaram.

## Correção dos alertas críticos do Admin e da Gestão

Os dois painéis foram atualizados para Nuxt 4.7.1, Vue 3.5.47 e Vue
Router 5.6.1. A atualização do Router acompanha a versão usada pelo
Nuxt e permite carregar o plugin de tipos para as rotas. Os
lockfiles npm e Yarn resolvem `tar` 7.5.24 e `node-forge` 1.4.4.
As versões de Lucide, Tailwind e DaisyUI foram fixadas nas usadas
pelas imagens npm de referência para alinhar os dois gerenciadores.

| Auditoria por painel | Críticos | Altos | Moderados | Baixos |
| --- | ---: | ---: | ---: | ---: |
| npm | 0 | 1 | 9 | 1 |
| Yarn Classic | 0 | 44 | 9 | 1 |

O alerta alto do npm é do `tar`. O Yarn Classic conta ocorrências
por caminho de dependência. Sua auditoria também lista alertas altos
em outras dependências transitivas. Os avisos aplicáveis seguem
abertos para o aceite da Fase 13.

Passaram `npm ci` com Node 22 no Dockerfile de publicação e
`yarn install --frozen-lockfile` a partir de instalações limpas.
Os builds de produção, a geração estática e a verificação de tipos
com o `vue-tsc` do UI passaram com ambos os lockfiles. Passaram os
20 testes do Admin, 40 da Gestão e 32 do UI. O UI também passou
pelo build e pela verificação de tipos. Os builds emitiram avisos
de sourcemaps e o Yarn reportou avisos de dependências pares do Nuxt.

O novo compilador preservava expressões de altura de linha que antes
eram arredondadas no CSS. O tema compartilhado do painel passou a
declarar esses valores explicitamente para preservar as medidas da
referência.

No Chromium com APIs simuladas, passaram as 12 comparações pixel a
pixel. Dez ficaram idênticas. Nas duas capturas da Gestão em desktop
escuro, quatro pixels na borda do avatar variaram até sete níveis
por canal de cor em uma repetição. A tolerância local era de até
16 pixels e oito níveis por canal. As capturas confrontaram os builds
npm e Yarn com as revisões de referência `3e5a556` do Admin em
`/customers` e `0675ce1` da Gestão em `/platform/users`.
Passaram desktop claro e escuro a 1440 × 1000 e celular claro a
390 × 844. O navegador verificou erros de execução, overflow, menu
móvel e, no Admin, foco e cancelamento do diálogo de exclusão.

## Correção dos alertas críticos do Site

O Site passou a exigir Nuxt 4.7.1, Vue 3.5.47 e Vue Router 5.6.1.
Os dois lockfiles resolvem `tar` 7.5.24 e `node-forge` 1.4.4 e
preservam as versões de Lucide, Tailwind, DaisyUI e GSAP da referência.

| Auditoria | Críticos antes | Críticos depois | Altos depois | Moderados depois | Baixos depois |
| --- | ---: | ---: | ---: | ---: | ---: |
| npm | 4 | 0 | 2 | 10 | 0 |
| Yarn Classic | 7 | 0 | 30 | 9 | 3 |

O npm manteve avisos altos em `dompurify` e `tar`. O Yarn Classic
conta ocorrências por caminho de dependência. A revisão dos avisos
aplicáveis segue aberta.

Passaram `npm ci` no Dockerfile de publicação e
`yarn install --frozen-lockfile` em uma cópia temporária do mesmo
Dockerfile. Os dois builds em Node 22 passaram na geração estática,
no build de produção, na verificação de tipos e nos 24 testes.
O build emitiu aviso de configuração de sourcemaps. O Yarn Classic
registrou avisos de dependências pares do Nuxt.

Os dois builds servidos por Nginx passaram nos 24 redirecionamentos
301 com query, nos 18 endereços canônicos, no sitemap e no robots.
O Chromium conferiu o menu móvel, o link do Hub, o formulário da
loja com aceite dos termos, a consulta da confirmação e o login e
checkout da AI com respostas simuladas.

No Chromium, os builds npm e Yarn produziram 12 capturas idênticas
entre si. Cada build foi comparado com a revisão `4f1fcdd` em
1440 × 1000 e 390 × 844 nas páginas inicial, E-commerce, preços,
contratação da loja, AI e confirmação da compra. Vinte das 24
comparações com a referência ficaram idênticas. As outras quatro
diferenças ficaram na primeira seção do E-commerce. O observador
de tamanho respondia às variações de altura causadas pelo próprio
ajuste do título. Com a correção, ele mede o título quando a largura
muda. A verificação confirmou o texto sem cortes e o layout sem
overflow nas larguras de 360, 390, 768, 1024, 1280 e 1440 pixels.

## Aceite em homologação

A matriz funcional local passou nos cenários registrados. O aceite de
segurança ainda exige tratar os avisos aplicáveis às dependências de
execução e aos pipelines que geram as imagens. Após a revisão e a
revalidação, a homologação deve conferir os domínios e certificados
reais, GHCR, CORS, as integrações do ambiente e o ensaio de restauração
dos backups autorizados. A publicação em homologação permanece pendente.
