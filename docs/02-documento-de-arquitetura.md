---
title: "Documento de Arquitetura"
subtitle: "Painel de Gestão de Oferta Ambulatorial — MVP"
disciplina: "Análise e Projeto de Software"
author: "Marcos Vinícius de Lima Carvalho Alves"
date: "14/12/2026"
---

# Controle do documento

| Versão | Data | Descrição |
|---|---|---|
| 1.0 | 14/12/2026 | Versão inicial: arquitetura, mapeamento análise → projeto, diagramas de classes e de sequência de projeto |

# 1. Introdução {.quebra}

## 1.1 Propósito

Este documento descreve a arquitetura do MVP do Painel de Gestão de Oferta Ambulatorial e transforma o modelo de análise do *Documento de Requisitos e Análise* em um modelo de projeto: as classes de análise (*boundary*, *control* e *entity*) são mapeadas para as classes concretas do frontend e do backend, e cada caso de uso recebe um diagrama de sequência atualizado com essas classes.

## 1.2 Repositórios

| Repositório | Conteúdo |
|---|---|
| `painel-oferta-docs` | Este documento, o documento de requisitos, fontes PlantUML, imagens e PDFs |
| `painel-oferta-api` | Backend Java 25 + Spring Boot, Dockerfile e Docker Compose (API + PostgreSQL) |
| `painel-oferta-web` | Frontend Angular 22 + Tailwind CSS + Spartan UI, Dockerfile (nginx) |

## 1.3 Tecnologias e versões

| Camada | Tecnologia | Versão |
|---|---|---|
| Backend | Java (Eclipse Temurin) | 25 (LTS) |
| Backend | Spring Boot (Web MVC, Security, OAuth2 Resource Server, Data JPA, Validation, Flyway, DevTools) | 4.2.0 |
| Backend | Maven | 3.9 |
| Backend | Lombok | 1.18 (gerenciado pelo Spring Boot) |
| Banco | PostgreSQL | 17 |
| Migrações | Flyway | 12 (gerenciado pelo Spring Boot) |
| Frontend | Angular (componentes *standalone*, *signals*, *zoneless*) | 22.3 |
| Frontend | Tailwind CSS | 4.1 |
| Frontend | Spartan UI (`@spartan-ng/brain` + componentes *helm*) | 1.11 |
| Frontend | Ícones `@ng-icons/lucide` | 33 |
| Testes | JUnit 5, AssertJ, Mockito (backend); Vitest (frontend) | — |
| Contêineres | Docker / Docker Compose; nginx (frontend) | — |

# 2. Visão geral da arquitetura {.quebra}

O sistema é uma aplicação web em três camadas físicas: uma SPA Angular servida por nginx, uma API REST *stateless* em Spring Boot e um banco PostgreSQL. O nginx do frontend também atua como proxy reverso de `/api`, de modo que o navegador fala com uma única origem.

![Visão de implantação](../img/arquitetura/visao-implantacao.png)

## 2.1 Princípios

1. **Clean Architecture**: o domínio e os casos de uso não conhecem frameworks; frameworks ficam nas bordas (adaptadores) e as dependências apontam para dentro.
2. **Portas e adaptadores**: os casos de uso dependem de interfaces (repositórios do domínio e portas da aplicação); a infraestrutura as implementa.
3. **Cálculo no domínio, agregação no banco**: somas e agrupamentos são feitos em SQL (RNF04); as fórmulas dos indicadores ficam em uma classe de domínio pura (`CalculadoraIndicadores`), coberta por testes unitários.
4. **API como contrato**: o frontend só conhece DTOs JSON; os erros seguem *Problem Details* (RFC 9457).
5. **Clean Code**: nomes do domínio em português (linguagem ubíqua), métodos curtos, uma responsabilidade por classe, imutabilidade com `record`, sem números mágicos (parâmetros no banco), testes legíveis.

# 3. Arquitetura do backend {.quebra}

## 3.1 Camadas e pacotes

![Camadas do backend](../img/arquitetura/camadas-backend.png)

```
br.com.painelofertas
├── PainelOfertasApplication.java
├── domain                      Java puro: entidades, regras, repositórios (interfaces)
│   ├── comum                   Periodo, exceções de domínio
│   ├── item | geres | unidade  cadastros
│   ├── oferta                  OfertaVagas, CotaGeres, Remanejamento
│   ├── fila                    MovimentoFila
│   ├── usuario                 Usuario, Perfil
│   └── painel                  ParametrosPainel, CalculadoraIndicadores, IndicadoresItem...
├── application
│   ├── port                    Transacao, CodificadorSenha, GeradorToken, ContextoUsuario,
│   │                           ConsultaConsolidadaPort (+ records de leitura)
│   └── usecase                 um pacote por funcionalidade, um caso de uso por classe
└── infrastructure
    ├── config                  UseCaseConfig (beans), TransacaoSpring
    ├── persistence             entity, jpa (Spring Data), mapper, adapter
    ├── security                SecurityConfig, JwtGeradorToken, BCryptCodificadorSenha...
    └── web                     controller, dto, handler
```

**Regra de dependência.** `domain` não importa nada de `application` nem de `infrastructure`; `application` importa apenas `domain`; `infrastructure` importa ambos. Os casos de uso são classes simples (sem anotações do Spring) instanciadas em `UseCaseConfig`. A demarcação de transação é uma porta (`Transacao`) implementada com `TransactionTemplate`. Lombok é usado apenas na infraestrutura (entidades JPA e injeção por construtor).

## 3.2 Camada de domínio

![Domínio — cadastros](../img/arquitetura/dominio-cadastros.png)

![Domínio — oferta e fila](../img/arquitetura/dominio-oferta-fila.png)

![Domínio — painel](../img/arquitetura/dominio-painel.png)

- As entidades protegem suas invariantes: construtores de fábrica (`novo`, `nova`) validam os dados e lançam `RegraNegocioException`.
- `OfertaVagas` é a raiz do agregado de oferta; as `CotaGeres` só mudam por métodos da oferta (`registrarProducao`, `remanejar`).
- Os agregados se referenciam por identificador (`itemId`, `geresId`), não por objeto.
- `CalculadoraIndicadores` implementa RN13–RN20 sem estado; valores infinitos ou indefinidos são `null`.

## 3.3 Camada de aplicação

![Casos de uso e portas](../img/arquitetura/aplicacao.png)

Cada caso de uso recebe por construtor os repositórios do domínio e as portas de que precisa. Os dados de entrada são `record`s (*commands*) definidos no pacote do caso de uso, como `DadosItemAgendamento`, `NovaOferta`, `ProducaoCota`, `DadosRemanejamento`, `DadosMovimentoFila` e `FiltroPainel`.

## 3.4 Adaptadores web

![Adaptadores web](../img/arquitetura/web.png)

Os controllers apenas convertem DTO ↔ *command*/domínio, validam a entrada com Bean Validation e delegam ao caso de uso. `GlobalExceptionHandler` converte exceções em `ProblemDetail`:

| Exceção | Status HTTP |
|---|---|
| `MethodArgumentNotValidException` (Bean Validation) | 400, com `erros` por campo |
| `CredenciaisInvalidasException` | 401 |
| `OperacaoNaoPermitidaException`, `AccessDeniedException` | 403 |
| `RecursoNaoEncontradoException` | 404 |
| `RegraNegocioException` | 422 |

## 3.5 Adaptadores de persistência

![Persistência](../img/arquitetura/persistencia.png)

- Entidades JPA (`*Entity`) separadas das entidades de domínio; os *mappers* convertem nos dois sentidos.
- `ConsultaConsolidadaJdbcAdapter` usa `NamedParameterJdbcTemplate` com SQL de agregação (lado de leitura, estilo CQRS simples).
- O esquema é criado e versionado só pelo Flyway (`spring.jpa.hibernate.ddl-auto=validate`).

## 3.6 Segurança

![Segurança](../img/arquitetura/seguranca.png)

- Login em `POST /api/auth/login` (público); demais rotas exigem `Authorization: Bearer <jwt>`.
- JWT HS256 assinado com segredo configurável (`APP_JWT_SEGREDO`), validade de 8 horas, claims `sub` (id), `nome`, `email`, `perfil` e `geresId`.
- Senhas com BCrypt. Sessão *stateless*, CSRF desabilitado (API sem cookies), CORS restrito a `APP_CORS_ORIGENS`.

Autorização por rota (implementa a matriz da seção 3.1 dos requisitos):

| Rota | Método | Perfis |
|---|---|---|
| `/api/auth/login` | POST | público |
| `/api/itens-agendamento/**`, `/api/geres/**`, `/api/unidades-executantes/**` | GET | todos autenticados |
| idem | POST, PUT, PATCH | ADMINISTRADOR |
| `/api/ofertas/**` | GET | todos autenticados |
| `/api/ofertas/**` | POST, PUT, DELETE | ADMINISTRADOR, GESTOR_CENTRAL |
| `/api/remanejamentos` | GET | todos autenticados |
| `/api/movimentos-fila` | GET, PUT | todos autenticados (RN10 checada no caso de uso) |
| `/api/painel/**` | GET | todos autenticados |
| `/api/parametros` | GET / PUT | todos autenticados / ADMINISTRADOR |

# 4. Arquitetura do frontend {.quebra}

## 4.1 Camadas e pastas

![Camadas do frontend](../img/arquitetura/camadas-frontend.png)

```
src/app
├── domain
│   ├── models            interfaces TypeScript dos dados (espelham os DTOs)
│   ├── repositories      classes abstratas usadas como tokens de injeção
│   └── rules             metadados de classificação e diagnóstico (cor, rótulo)
├── application
│   ├── state             SessaoStore, CatalogoStore (signals)
│   └── use-cases         um caso de uso por arquivo (@Injectable)
├── infrastructure
│   ├── http              *HttpRepository, interceptors, API_BASE_URL
│   ├── storage           LocalStorageSessao
│   └── providers.ts      provideInfraestrutura(): liga abstrações às implementações
└── presentation
    ├── layout            ShellLayout (menu lateral por perfil)
    ├── pages             uma pasta por página (componentes standalone)
    ├── components        badges, cabeçalho de página, campos reutilizáveis
    ├── guards            autenticadoGuard, perfilGuard
    └── pipes             IndicadorPipe (null → ∞), CompetenciaPipe
libs/ui                   componentes Spartan (helm) gerados pela CLI
```

**Regra de dependência.** `presentation` usa `application` e `domain`; `application` usa só `domain`; `infrastructure` implementa `domain`. Nenhuma página injeta `HttpClient` diretamente.

## 4.2 Classes de projeto

![Frontend](../img/arquitetura/frontend.png)

- Componentes *standalone*, *zoneless*, com `signal`, `computed` e `input()`; formulários reativos tipados.
- Spartan UI para botões, campos, tabelas, diálogos, *select*, *badge*, alertas e *toasts* (Sonner); Tailwind para layout e as cores de classificação do painel.
- `CatalogoStore` mantém itens, Geres e unidades em memória para exibir nomes a partir dos ids retornados pela API.
- Rotas com *lazy loading* (`loadComponent`) e guards por perfil.

# 5. Mapeamento das classes de análise para classes de projeto {.quebra}

## 5.1 Regra geral

| Estereótipo de análise | Frontend | Backend |
|---|---|---|
| «boundary» Tela/Formulário/Diálogo | Página Angular (`*Page`) com diálogo Spartan | Controller REST (`*Controller`) + DTOs (`*Request`/`*Response`) |
| «control» Controle* | Caso de uso do frontend (`*UseCase`) + repositório HTTP | Caso de uso (`*UseCase`) + portas; regras de cálculo em serviço de domínio |
| «entity» | Interface de modelo TypeScript | Entidade de domínio + repositório (interface) + entidade JPA + adaptador + tabela |

## 5.2 Mapeamento por classe de análise

| Classe de análise | Classes de projeto (frontend) | Classes de projeto (backend) |
|---|---|---|
| TelaLogin | `LoginPage` | `AuthController`, `LoginRequest`, `LoginResponse` |
| ControleAutenticacao | `AutenticarUsuarioUseCase`, `AuthHttpRepository`, `SessaoStore`, `LocalStorageSessao` | `AutenticarUsuarioUseCase`, `CodificadorSenha` → `BCryptCodificadorSenha`, `GeradorToken` → `JwtGeradorToken` |
| Usuario | `UsuarioSessao` | `Usuario`, `Perfil`, `UsuarioRepository` → `UsuarioRepositoryAdapter`, `UsuarioEntity`, tabela `usuario` |
| TelaItensAgendamento, FormularioItemAgendamento | `ItensAgendamentoPage` (tabela + diálogo) | `ItemAgendamentoController`, `ItemAgendamentoRequest`, `ItemAgendamentoResponse` |
| ControleItemAgendamento | `ManterItemAgendamentoUseCase`, `ItemAgendamentoHttpRepository` | `ManterItemAgendamentoUseCase`, `DadosItemAgendamento` |
| ItemAgendamento | `ItemAgendamento` | `ItemAgendamento`, `TipoItem`, `ItemAgendamentoRepository` → `ItemAgendamentoRepositoryAdapter`, `ItemAgendamentoEntity`, tabela `item_agendamento` |
| TelaGeres, FormularioGeres | `GeresPage` | `GeresController`, `GeresRequest`, `GeresResponse` |
| ControleGeres | `ManterGeresUseCase`, `GeresHttpRepository` | `ManterGeresUseCase`, `DadosGeres` |
| Geres | `Geres` | `Geres`, `GeresRepository` → `GeresRepositoryAdapter`, `GeresEntity`, tabela `geres` |
| TelaUnidadesExecutantes, FormularioUnidadeExecutante | `UnidadesExecutantesPage` | `UnidadeExecutanteController`, `UnidadeExecutanteRequest`, `UnidadeExecutanteResponse` |
| ControleUnidadeExecutante | `ManterUnidadeExecutanteUseCase`, `UnidadeExecutanteHttpRepository` | `ManterUnidadeExecutanteUseCase`, `DadosUnidadeExecutante` |
| UnidadeExecutante | `UnidadeExecutante` | `UnidadeExecutante`, `NivelUnidade`, `UnidadeExecutanteRepository` → adaptador, `UnidadeExecutanteEntity`, tabela `unidade_executante` |
| TelaOfertas, FormularioOferta | `OfertasPage` (lista + diálogo de nova oferta) | `OfertaVagasController`, `NovaOfertaRequest`, `OfertaResponse` |
| ControleOferta | `RegistrarOfertaUseCase`, `OfertaHttpRepository` | `RegistrarOfertaVagasUseCase`, `NovaOferta`, `NovaCota`, `Transacao` |
| OfertaVagas, CotaGeres | `OfertaVagas`, `CotaGeres` | `OfertaVagas`, `CotaGeres`, `OfertaVagasRepository` → `OfertaVagasRepositoryAdapter`, `OfertaVagasEntity`, `CotaGeresEntity`, tabelas `oferta_vagas`, `cota_geres` |
| FormularioProducao | `OfertaDetalhePage` (formulário de produção) | `OfertaVagasController` (`PUT /{id}/producao`), `ProducaoRequest` |
| ControleProducaoOferta | `RegistrarProducaoUseCase` | `RegistrarProducaoOfertaUseCase`, `ProducaoCota` |
| TelaMovimentosFila, FormularioMovimentoFila | `MovimentosFilaPage` | `MovimentoFilaController`, `MovimentoFilaRequest`, `MovimentoFilaResponse` |
| ControleMovimentoFila | `RegistrarMovimentoFilaUseCase`, `MovimentoFilaHttpRepository` | `RegistrarMovimentoFilaUseCase`, `DadosMovimentoFila`, `ContextoUsuario` → `SpringContextoUsuario` |
| MovimentoFila | `MovimentoFila` | `MovimentoFila`, `MovimentoFilaRepository` → adaptador, `MovimentoFilaEntity`, tabela `movimento_fila` |
| DialogoRemanejamento | `OfertaDetalhePage` (diálogo Spartan) | `OfertaVagasController` (`POST /{id}/remanejamentos`), `RemanejamentoRequest` |
| TelaHistoricoRemanejamentos | `RemanejamentosPage` | `RemanejamentoController`, `RemanejamentoResponse` |
| ControleRemanejamento | `RemanejarCotaUseCase` | `RemanejarCotaUseCase`, `DadosRemanejamento`, `Transacao`, `ContextoUsuario`, `Clock` |
| Remanejamento | `Remanejamento` | `Remanejamento`, `RemanejamentoRepository` → adaptador, `RemanejamentoEntity`, tabela `remanejamento` |
| TelaPainel | `PainelPage`, `ClassificacaoBadge`, `DiagnosticoBadge`, `IndicadorPipe` | `PainelController`, `PainelResponse`, `LinhaPainelResponse` |
| ControlePainel | `ConsultarPainelUseCase`, `PainelHttpRepository` | `ConsultarPainelUseCase`, `FiltroPainel`, `PainelResultado`, `ConsultaConsolidadaPort` → `ConsultaConsolidadaJdbcAdapter` |
| CalculadoraIndicadores | — (cálculo só no backend) | `CalculadoraIndicadores` (serviço de domínio) |
| IndicadoresItem | `Indicadores` | `IndicadoresItem`, `Classificacao`, `DiagnosticoAssistencial`, `DadosConsolidados` |
| TelaDetalheItem | `DetalheItemPage` | `PainelController` (`GET /itens/{id}`), `DetalhamentoItemResponse` |
| ControleDetalheItem | `ConsultarDetalhamentoItemUseCase` | `ConsultarDetalhamentoItemUseCase`, `DetalhamentoItem` |
| TelaParametros | `ParametrosPage` | `ParametrosPainelController`, `ParametrosPainelRequest/Response` |
| ControleParametros | `ConfigurarParametrosUseCase`, `ParametrosHttpRepository` | `ConfigurarParametrosPainelUseCase` |
| ParametrosPainel | `ParametrosPainel` | `ParametrosPainel`, `ParametrosPainelRepository` → adaptador, `ParametrosPainelEntity`, tabela `parametros_painel` |

# 6. Modelo de dados e migrações {.quebra}

![Modelo de dados](../img/arquitetura/modelo-dados.png)

| Migração Flyway | Conteúdo |
|---|---|
| `V1__esquema_inicial.sql` | Tabelas, chaves, restrições de unicidade e *checks* (valores ≥ 0, ocupadas ≤ ofertadas) |
| `V2__parametros_e_usuarios.sql` | Parâmetros padrão, as 12 Geres e três usuários iniciais (um por perfil) |
| `V3__dados_exemplo.sql` | Itens de agendamento, seis unidades executantes fictícias, ofertas, cotas e movimentos de março e abril/2026 que reproduzem os totais de abril/2026 da fonte F3 |

`competencia` é gravada como `date` no primeiro dia do mês e exposta na API como `AAAA-MM`.

# 7. API REST {.quebra}

| Método e rota | Caso de uso | Descrição |
|---|---|---|
| `POST /api/auth/login` | UC01 | Autentica e devolve token e dados do usuário |
| `GET /api/itens-agendamento?busca=&ativo=` | UC02 | Lista itens |
| `GET /api/itens-agendamento/{id}` | UC02 | Busca item |
| `POST /api/itens-agendamento` | UC02 | Inclui item |
| `PUT /api/itens-agendamento/{id}` | UC02 | Altera item |
| `PATCH /api/itens-agendamento/{id}/inativar` e `/ativar` | UC02 | Altera situação |
| `/api/geres` (mesmas operações) | UC03 | Geres |
| `/api/unidades-executantes` (mesmas operações; filtro `geresId`) | UC04 | Unidades executantes |
| `GET /api/ofertas?competencia=&itemId=&unidadeId=` | UC05 | Lista ofertas com cotas |
| `GET /api/ofertas/{id}` | UC05 | Oferta com cotas |
| `POST /api/ofertas` | UC05 | Registra oferta e cotas |
| `DELETE /api/ofertas/{id}` | UC05 | Exclui oferta sem ocupação |
| `PUT /api/ofertas/{id}/producao` | UC06 | Registra ocupação, realizados e faltas por cota |
| `POST /api/ofertas/{id}/remanejamentos` | UC08 | Remaneja vagas entre cotas |
| `GET /api/remanejamentos?competencia=&ofertaId=` | UC08 | Histórico |
| `GET /api/movimentos-fila?competencia=&geresId=&itemId=` | UC07 | Lista movimentos |
| `PUT /api/movimentos-fila` | UC07 | Cria ou substitui o movimento (competência, item, Geres) |
| `GET /api/painel?inicio=&fim=&geresId=&classificacao=&diagnostico=` | UC09 | Painel |
| `GET /api/painel/competencias` | UC09 | Competências com dados |
| `GET /api/painel/itens/{itemId}?inicio=&fim=&geresId=` | UC10 | Detalhamento do item |
| `GET /api/parametros` / `PUT /api/parametros` | UC11 | Parâmetros do painel |

Exemplo ilustrativo de linha do painel (`GET /api/painel?inicio=2026-04&fim=2026-04`):

```json
{
  "itemId": 1, "codigo": "0701", "nome": "CONSULTA EM ALERGOLOGIA ADULTO",
  "indicadores": {
    "oferta": 76.0, "ocupacao": 72.0, "demandaMensal": 101.0, "filaAtual": 685,
    "percentualOcupacao": 0.947, "perdaPrimaria": 0.053, "perdaSecundaria": 0.125,
    "cobertura": 0.752, "pressaoFila": 6.782, "ofertaVsFila": 0.111,
    "scoreRisco": 11.53, "classificacao": "VERMELHO",
    "vagasLivres": 4.0, "mesesParaZerarFila": 171.25,
    "diagnostico": "VAZIO_ASSISTENCIAL", "crescimentoMensal": 25.0,
    "prazoRealista": null, "mediaEntradas": 101.0, "mediaSaidas": 70.0
  }
}
```

# 8. Diagramas de sequência de projeto por caso de uso {.quebra}

Os diagramas substituem as classes de análise pelas classes de projeto da seção 5 e mostram o caminho completo: página → caso de uso do frontend → repositório HTTP → controller → caso de uso do backend → domínio → adaptador → banco.

::: {.paisagem}

## UC01 — Autenticar usuário

![UC01](../img/arquitetura/s01-autenticar.png)

:::

::: {.paisagem}

## UC02 — Manter itens de agendamento

![UC02](../img/arquitetura/s02-manter.png)

:::

::: {.paisagem}

## UC03 — Manter Geres

![UC03](../img/arquitetura/s03-manter.png)

:::

::: {.paisagem}

## UC04 — Manter unidades executantes

![UC04](../img/arquitetura/s04-manter.png)

:::

::: {.paisagem}

## UC05 — Registrar oferta de vagas

![UC05](../img/arquitetura/s05-registrar-oferta.png)

:::

::: {.paisagem}

## UC06 — Registrar ocupação e comparecimento

![UC06](../img/arquitetura/s06-registrar-producao.png)

:::

::: {.paisagem}

## UC07 — Registrar movimento da fila

![UC07](../img/arquitetura/s07-movimento-fila.png)

:::

::: {.paisagem}

## UC08 — Remanejar cotas entre Geres

![UC08](../img/arquitetura/s08-remanejar.png)

:::

::: {.paisagem}

## UC09 — Consultar painel de gestão de oferta

![UC09](../img/arquitetura/s09-painel.png)

:::

::: {.paisagem}

## UC10 — Consultar detalhamento do item

![UC10](../img/arquitetura/s10-detalhe.png)

:::

::: {.paisagem}

## UC11 — Configurar parâmetros do painel

![UC11](../img/arquitetura/s11-parametros.png)

:::

# 9. Implantação {.quebra}

## 9.1 Backend (`painel-oferta-api`)

- `Dockerfile` em dois estágios: `maven:3.9-eclipse-temurin-25` compila e testa; `eclipse-temurin:25-jre` executa o JAR como usuário sem privilégios.
- `docker-compose.yml` sobe `postgres:17-alpine` (volume nomeado, *healthcheck*) e a API, que só inicia com o banco saudável; o Flyway aplica as migrações na partida.
- Variáveis: `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD`, `APP_JWT_SEGREDO`, `APP_JWT_VALIDADE_HORAS`, `APP_CORS_ORIGENS`.

## 9.2 Frontend (`painel-oferta-web`)

- `Dockerfile` em dois estágios: `node:22-alpine` executa `npm ci` e `ng build`; `nginx:alpine` serve os arquivos e faz proxy de `/api` para `API_URL` (padrão `http://host.docker.internal:8080`), com *fallback* de rotas para `index.html`.

## 9.3 Execução local completa

```bash
# backend + banco
cd painel-oferta-api && docker compose up -d --build
# frontend
cd painel-oferta-web && docker build -t painel-oferta-web . \
  && docker run -d -p 4200:80 --add-host=host.docker.internal:host-gateway painel-oferta-web
# acesse http://localhost:4200  (admin@painel.local / Admin@123)
```

# 10. Decisões arquiteturais {.quebra}

| Id | Decisão | Motivo | Consequência |
|---|---|---|---|
| D1 | Casos de uso sem anotações Spring, montados em `UseCaseConfig` | Domínio e aplicação independentes de framework e testáveis com mocks simples | Uma classe de configuração a mais |
| D2 | Porta `Transacao` com `TransactionTemplate` | Atomicidade em casos de uso com várias escritas (remanejamento) sem `@Transactional` na aplicação | Casos de uso de escrita chamam `transacao.executar(...)` |
| D3 | Agregação em SQL e fórmulas em Java | Desempenho (RNF04) e regras testáveis | `ConsultaConsolidadaPort` separa leitura de escrita |
| D4 | Agregados referenciados por id | Evita carregar grafos grandes e acoplamento entre agregados | O frontend resolve nomes pelo `CatalogoStore` |
| D5 | JWT HS256 com Spring OAuth2 Resource Server | Padrão suportado pelo Spring Security, sem estado no servidor | Segredo deve ser trocado em produção |
| D6 | Parâmetros do painel no banco | Limiares ajustáveis sem nova versão (premissa P1) | Uma linha fixa (`id = 1`) |
| D7 | Infinito representado por `null` na API | JSON não tem infinito | O `IndicadorPipe` exibe "∞" |
| D8 | Spartan UI (*brain* + *helm*) | Componentes acessíveis, copiados para o projeto e estilizados com Tailwind | Componentes ficam em `libs/ui` e podem ser ajustados |

# 11. Práticas de Clean Code adotadas {.quebra}

- **Nomes**: linguagem ubíqua do negócio (oferta, cota, Geres, fila, perda primária); sem abreviações obscuras.
- **Funções pequenas**: cada método faz uma coisa; regras compostas são quebradas em métodos privados nomeados (`calcularScore`, `diagnosticar`).
- **Sem números mágicos**: limiares em `ParametrosPainel`; constantes nomeadas para o restante.
- **Imutabilidade**: `record` para comandos, DTOs, resultados e parâmetros; entidades só mudam por métodos de negócio.
- **Tratamento de erros**: exceções de domínio específicas, mapeadas em um único `GlobalExceptionHandler`; nenhum `catch` silencioso.
- **Testes**: testes unitários do domínio (cálculo dos indicadores com os 10 itens da fonte F3, regras de oferta e remanejamento) e dos casos de uso, com nomes que descrevem o comportamento.
- **Formatação**: `.editorconfig` e Prettier no frontend; convenções padrão do Java no backend.
