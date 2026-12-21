# Preparação de produção em 21/12/2026

Consulta ao GitHub antes das alterações locais no Deploy. As duas últimas
colunas contam commits exclusivos de cada branch. Nenhuma remota tinha
`main`. As branches locais legadas foram preservadas.

| Projeto | master | develop | Só master | Só develop |
|---|---|---|---:|---:|
| elinea-api | 507afc3 | 7f5f7e6 | 1 | 30 |
| elinea-deploy | df795ae | 28d1f61 | 0 | 40 |
| elinea-ecommerce-admin | e7b20c5 | 36ca86b | 2 | 10 |
| elinea-ecommerce-storefront | 3a7cb47 | 7c52e3e | 0 | 16 |
| elinea-gestao | c7a5131 | 0cd32a0 | 0 | 19 |
| elinea-hub-spa | ausente | 76a084d | — | — |
| elinea-sdk | 1356b06 | dcb2685 | 0 | 19 |
| elinea-site | 68c2406 | 954c03b | 0 | 91 |
| elinea-ui | cc68bf5 | 37bad1a | 0 | 4 |

## Antes da promoção

1. Validar o Deploy atualizado em homologação. Conferir as referências
   novamente. Os oito merges simulados com `git merge-tree --write-tree`
   foram limpos. Na API, o pin PHP 8.4.27 já consta em develop. No Admin,
   os dois commits de produção são merges. Preservar os históricos.
2. Após aprovação, criar a master remota do Hub a partir do commit
   homologado. Promover SDK, UI, API, painéis, Storefront e Site antes
   do Deploy. Não usar develop como fallback de produção.
3. Conferir DNS de hub.elinea.com.br, TLS, espaço para imagens e dumps,
   token Cloudflare, SMTP, Stripe de produção e webhook. Preservar a
   APP_KEY e senhas existentes. Comparar o arquivo real com .env.example.
   Para incluir o Hub, habilitar HUB_ENABLED e CORE_MODULE_ENABLED.
   Conferir CORE_HUB_URL, CORS e a origem do Admin. SSO é opcional.
   Manter AI_MODULE_ENABLED e BILLING_MODULE_ENABLED desativados neste corte.
4. Restaurar um backup externo em ambiente isolado e ensaiar as migrations.
   A normalização de CPF é irreversível e falha com duplicatas. Em banco
   existente, verificar os grupos antes da janela. A consulta retorna
   apenas IDs e deve retornar zero linhas.

```sql
SELECT GROUP_CONCAT(id ORDER BY id) AS ids
FROM (
    SELECT id, REGEXP_REPLACE(cpf, '[.[:space:]-]', '') AS normalized
    FROM users WHERE cpf IS NOT NULL
) AS account_cpfs
WHERE normalized NOT IN ('', '0')
GROUP BY normalized
HAVING COUNT(*) > 1;
```

## Corte e recuperação

Reservar uma janela para o corte de identidades. Suspender escritores
externos. Quando encontra core_users com o Core ligado, o script para
api-web, scheduler, horizon e api antes do dump. Em caso de erro, esses
serviços podem permanecer parados. Conferir o estado das migrations antes
de reiniciar. Não repetir a mesma versão se já houver backup.

Registrar a tag anterior de cada projeto. O banco principal recebe
`migrate` antes de `core:migrate`. Com contas globais já gravadas, a
reversão de users pode falhar. Se o schema for incompatível com a versão
anterior, manter as escritas suspensas e recuperar o backup validado com
as imagens correspondentes, incluindo o projeto separado do Hub.

Validar HTTPS, loja por domínio, login do Hub e Admin, Gestão, cadastro,
checkout, recebimento do webhook, e-mail e filas. Só então liberar tráfego.

## Evidências locais

MySQL 8.4.7 descartável, API develop com dependências locais, caches de
configuração, rotas e views, migrations do E-commerce e Core e segunda
execução sem migrations pendentes. Adminer alcançou a porta do MySQL na
rede de teste. O teste de deploy usa Docker simulado. Faltam o ensaio
com dados existentes, o build completo na VPS e os testes externos.
