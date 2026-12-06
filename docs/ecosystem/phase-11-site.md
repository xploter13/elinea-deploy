# Fase 11 — Site institucional

A home apresenta o ecossistema Elínea e as soluções da Gênios Mídia.
O E-commerce preserva sua apresentação e sua contratação no contexto
`/e-commerce`. A página da AI continua em `/elinea-ai` com a oferta
de teste habilitada somente quando a configuração e a API a disponibilizam.
O acesso ao Hub depende da URL pública configurada para o ambiente.

| Endereço anterior | Destino |
|---|---|
| `/plataforma` | `/e-commerce/plataforma` |
| `/precos` | `/e-commerce/precos` |
| `/recursos` | `/e-commerce/recursos` |
| `/contratar-loja` | `/e-commerce/contratar-loja` |
| Páginas publicadas em `/operacao/*` e `/ecossistema/*` | As mesmas páginas sob `/e-commerce` |

Os 301 preservam os parâmetros, inclusive plano, período e empresa.
A home encaminha as âncoras antigas para as seções da página de
E-commerce no navegador. Políticas, documentação e
`/compra-concluida` mantêm seus endereços. A apresentação continua
disponível para uso local. A confirmação e o formulário de contratação
continuam com `noindex`.

## Configuração e hospedagem

- `NUXT_PUBLIC_SITE_URL` define a origem de canonicals, Open Graph,
  sitemap e robots. O padrão é `https://elinea.com.br`.
- `NUXT_PUBLIC_HUB_URL` habilita a Área do cliente na navegação
  institucional. O painel da loja mantém seu acesso direto.
- O build estático usa o manifesto de rotas do Site para gerar as
  regras de Nginx. Apenas a imagem do Site recebe essas regras.
- A promoção deve conferir os 301 e os destinos no domínio de
  homologação, incluindo a query de cancelamento e a página de
  confirmação. A validação no Nginx local cobre a configuração
  empacotada. DNS, TLS e tráfego do domínio são verificados na publicação.

## Validação local

- Passaram 24 testes do Site e oito testes de infraestrutura.
- O Site passou na verificação de tipos e na geração estática.
- O Nginx local confirmou 24 respostas 301, 18 endereços canônicos,
  sitemap e robots. Os 301 conservaram parâmetros codificados.
- No Chromium, a home foi conferida em 1440, 1280, 1024, 768 e
  390 pixels. Foram testados o acesso configurado ao Hub, a âncora
  antiga de planos, os preços, o aceite dos termos e os checkouts
  de E-commerce e AI com respostas simuladas. A confirmação da
  loja consultou o pedido usando o identificador da URL.

## Revalidação em homologação

- A origem HTTPS da VPS respondeu 200 em `/precos` e redirecionou
  `/compra-concluida` para uma URL HTTP com barra final. As mesmas
  respostas ocorreram no domínio público.
- O build estático passou a buscar a configuração Nginx no checkout
  do Deploy que executa o build. A nova imagem foi construída em um
  contexto sem outro checkout do Deploy. Os 24 redirecionamentos
  retornaram 301 preservando a query, e as páginas de contratação e
  confirmação responderam 200 direto com `noindex`. O script de
  homologação passou a verificar o 301 de preços durante o deploy.
- A API pública respondeu 200 para planos e termos, com CORS para o
  Site. A consulta com uma referência inexistente retornou 404. Os
  pedidos de teste para os planos E-commerce e Catálogo receberam 422
  porque o preço recorrente do Stripe diverge do cadastro dos planos.
  A API não gerou uma sessão para retornar do Checkout.

O aceite depende de publicar a imagem corrigida do Site e alinhar os
preços do sandbox com os planos de homologação para testar o retorno
com um pedido válido. A ativação da AI fica fora deste teste.
