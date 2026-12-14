---
title: "Documento de Requisitos e Análise"
subtitle: "Painel de Gestão de Oferta Ambulatorial — MVP"
disciplina: "Análise e Projeto de Software"
author: "Marcos Vinícius de Lima Carvalho Alves"
version: "1.0"
date: "14/12/2026"
---

# Controle do documento

| Versão | Data | Descrição |
|---|---|---|
| 1.0 | 14/12/2026 | Versão inicial: requisitos, regras de negócio, casos de uso e análise (classes de análise e sequência) |

# 1. Introdução {.quebra}

## 1.1 Propósito

Este documento especifica os requisitos do MVP do **Painel de Gestão de Oferta Ambulatorial**, um sistema web para a secretaria de saúde acompanhar, de forma integrada, a **demanda** (filas de espera), a **oferta** (vagas das unidades executantes distribuídas em cotas para as Geres), a **ocupação** e as **perdas** de consultas e exames ambulatoriais. Para cada caso de uso são apresentados a especificação textual, o **diagrama de classes de análise** (padrão *boundary–control–entity*) e o **diagrama de sequência de análise**.

Este documento, junto com o Documento de Arquitetura, é o guia da implementação do frontend e do backend.

## 1.2 Escopo do MVP

O MVP cobre:

- cadastros básicos (itens de agendamento, Geres e unidades executantes);
- registro mensal da oferta de vagas por unidade executante, distribuída em cotas por Geres;
- registro da ocupação das vagas, dos atendimentos realizados e das faltas;
- registro mensal do movimento da fila por item e Geres (fila atual, entradas e saídas);
- remanejamento de cotas entre Geres, com histórico;
- o painel de gestão de oferta, com 17 indicadores calculados, *score* de risco, classificação por cor e diagnóstico assistencial;
- o detalhamento de cada item (lista por Geres, oferta por unidade e por Geres, entradas × saídas);
- a configuração dos limiares do painel;
- autenticação com três perfis de acesso.

## 1.3 Fontes (documentos de referência)

| Id | Documento | Conteúdo aproveitado |
|---|---|---|
| F1 | Levantamento de Desafios — GRAMB 7 (PDF) | Fluxo da regulação ambulatorial de consultas e exames em três raias (Unidade Solicitante, Central de Regulação, Unidade Executante) e as fragilidades do fluxo |
| F2 | Painel de Gestão de Oferta Ambulatorial (XLSX) | Lista de indicadores do painel, descrição, objetivo de cada um, perguntas que o painel responde e exemplos de lista total por especialidade |
| F3 | Painel de Gestão de Oferta (PPTX) | Painel de abril/2026 com fórmulas dos indicadores, faixas de *score*, limiares configuráveis, 7 diagnósticos e 10 itens de exemplo |

## 1.4 Definições, siglas e abreviações

| Termo | Definição |
|---|---|
| APS | Atenção Primária à Saúde, origem dos encaminhamentos |
| SMS | Secretaria Municipal de Saúde (unidade solicitante) |
| CMCE | Sistema informatizado de regulação estadual, onde ficam solicitações, filas e agendas |
| GRAMB | Gerência da Regulação Ambulatorial, nível central da regulação, que libera cotas para as Geres |
| Geres | Gerência Regional de Saúde, nível regional que distribui cotas aos municípios |
| Unidade Executante (UE) | Estabelecimento que realiza a consulta ou o exame e envia a agenda mensal |
| Item de agendamento | Especialidade, consulta ou exame pelo qual oferta e demanda são organizadas |
| Competência | Mês de referência dos dados (formato AAAA-MM) |
| Cota | Parte da oferta de uma UE, para um item e competência, destinada a uma Geres |
| Perda primária | Vaga ofertada que não foi agendada |
| Perda secundária | Vaga agendada em que o paciente faltou |
| TFD | Tratamento Fora do Domicílio |

# 2. Contexto do negócio {.quebra}

## 2.1 Fluxo da regulação ambulatorial (F1)

1. **Unidade Solicitante**: o encaminhamento nasce no atendimento médico da APS. Sem oferta municipal, a regulação da SMS insere a solicitação no CMCE. Solicitações retornadas são ajustadas conforme orientação do regulador.
2. **Central de Regulação**: as agendas das UEs são recebidas, conferidas e inseridas no CMCE. A **GRAMB** libera cotas para as **Geres**, que as distribuem aos municípios. Médicos reguladores avaliam cada solicitação com base em protocolos e a classificam como **retornada**, **rejeitada** ou **autorizada**. A solicitação autorizada entra na **fila de espera** do item. Ao ser marcado, o paciente sai da fila e volta em caso de desmarcação.
3. **Unidade Solicitante**: os municípios agendam os pacientes conforme vaga, cota, prioridade e tempo de espera e informam o paciente.
4. **Unidade Executante**: envia mensalmente as agendas e sinaliza alterações. O paciente comparece (atendimento realizado) ou não (falta registrada).

## 2.2 Fragilidades e como o MVP responde

| Fragilidade levantada (F1) | Resposta do MVP |
|---|---|
| Agendamento fora do tempo oportuno, perda de vagas, falta de acompanhamento das vagas disponíveis | Indicadores de % de ocupação, perda primária e vagas livres por item, Geres e UE |
| Ausência de solicitação de remanejamento de cotas; necessidade de remanejamento estratégico e ágil | UC08 Remanejar cotas entre Geres, com histórico e justificativa |
| Visualização dinâmica das vagas disponíveis | UC09 Painel e UC10 Detalhamento, com vagas livres e oferta por Geres/UE |
| Acompanhamento, gestão e higienização das filas de espera | Registro mensal de fila, entradas e saídas (UC07); pressão da fila e meses para zerar |
| Perda secundária (faltas) e UEs que não registram o comparecimento | Registro de realizados e faltas por cota (UC06) e % de perda secundária |
| Alterações de agenda afetam a quantidade de vagas | Oferta registrada por competência e UE; remanejamento rastreável |
| Encaminhamentos incipientes, protocolos desatualizados, cadastros de pacientes desatualizados, transporte sanitário | **Fora do escopo** do MVP (dependem do CMCE e dos municípios) |

## 2.3 Perguntas que o painel deve responder (F2)

| Pergunta | Indicadores |
|---|---|
| Quanto temos de demanda? | Lista Total, Lista por Geres |
| Quanto estamos ofertando? | Oferta por UE, Oferta por Geres |
| Estamos aproveitando a oferta? | % Ocupação, % Perda Primária, % Perda Secundária |
| A oferta é suficiente para a demanda? | Cobertura de Ofertas, Pressão da Fila |
| Precisamos intervir onde? | Diagnóstico Assistencial, Entradas × Saídas, Score de Risco |

# 3. Atores e perfis de acesso {.quebra}

| Ator | Perfil no sistema | Responsabilidade |
|---|---|---|
| Usuário | qualquer perfil autenticado | Consulta o painel e o detalhamento |
| Administrador | `ADMINISTRADOR` | Mantém cadastros e parâmetros; pode executar todas as funções |
| Gestor Central (GRAMB) | `GESTOR_CENTRAL` | Registra oferta, ocupação e comparecimento, movimento da fila de qualquer Geres e remaneja cotas |
| Gestor Regional (Geres) | `GESTOR_REGIONAL` | Registra o movimento da fila da sua própria Geres e consulta o painel |

## 3.1 Matriz de permissões

| Caso de uso | Administrador | Gestor Central | Gestor Regional |
|---|:-:|:-:|:-:|
| UC01 Autenticar usuário | ✔ | ✔ | ✔ |
| UC02–UC04 Cadastros (consulta) | ✔ | ✔ | ✔ |
| UC02–UC04 Cadastros (inclusão, alteração, inativação) | ✔ | – | – |
| UC05 Registrar oferta de vagas | ✔ | ✔ | – |
| UC06 Registrar ocupação e comparecimento | ✔ | ✔ | – |
| UC07 Registrar movimento da fila | ✔ | ✔ | ✔ (só a própria Geres) |
| UC08 Remanejar cotas entre Geres | ✔ | ✔ | – |
| UC09 Consultar painel | ✔ | ✔ | ✔ |
| UC10 Consultar detalhamento do item | ✔ | ✔ | ✔ |
| UC11 Configurar parâmetros (consulta) | ✔ | ✔ | ✔ |
| UC11 Configurar parâmetros (alteração) | ✔ | – | – |

# 4. Requisitos funcionais {.quebra}

| Id | Requisito | Caso de uso |
|---|---|---|
| RF01 | O sistema deve autenticar usuários por e-mail e senha e emitir um token de acesso com validade limitada. | UC01 |
| RF02 | O sistema deve restringir cada funcionalidade conforme o perfil do usuário (seção 3.1). | todos |
| RF03 | O sistema deve permitir listar, incluir, alterar e inativar itens de agendamento (código, nome, tipo consulta/exame). | UC02 |
| RF04 | O sistema deve permitir listar, incluir, alterar e inativar Geres (número, nome, município sede). | UC03 |
| RF05 | O sistema deve permitir listar, incluir, alterar e inativar unidades executantes (CNES, nome, município, nível central/regional, Geres de localização). | UC04 |
| RF06 | O sistema deve permitir registrar a oferta mensal de vagas de uma UE para um item, distribuída em cotas por Geres. | UC05 |
| RF07 | O sistema deve permitir listar ofertas por competência, item e UE e excluir uma oferta sem ocupação registrada. | UC05 |
| RF08 | O sistema deve permitir registrar, por cota, as vagas ocupadas (agendadas), os atendimentos realizados e as faltas. | UC06 |
| RF09 | O sistema deve permitir registrar, por competência, item e Geres, a fila atual, as entradas (solicitações autorizadas) e as saídas (marcadas, realizadas, faltou ou chegada confirmada); um novo registro para a mesma chave substitui o anterior. | UC07 |
| RF10 | O sistema deve permitir remanejar vagas livres de uma cota para outra Geres na mesma oferta, com justificativa, registrando usuário, data e hora. | UC08 |
| RF11 | O sistema deve listar o histórico de remanejamentos por competência. | UC08 |
| RF12 | O sistema deve exibir o painel de gestão de oferta para um período (competência inicial e final), com filtro opcional por Geres, classificação e diagnóstico. | UC09 |
| RF13 | Para cada item, o painel deve exibir: oferta, ocupação, demanda mensal, fila atual, % ocupação, % perda primária, % perda secundária, cobertura, pressão da fila, oferta vs fila, score de risco, classificação, vagas livres, meses para zerar a fila, diagnóstico assistencial, crescimento mensal da fila, prazo realista para zerar a fila, média mensal de entradas e de saídas. | UC09 |
| RF14 | O painel deve exibir a legenda das faixas de score, os limiares vigentes e um resumo da quantidade de itens por classificação, ordenando os itens por score decrescente. | UC09 |
| RF15 | O sistema deve exibir o detalhamento de um item: indicadores, lista por Geres, oferta por UE, oferta por Geres e série mensal de oferta, ocupação, entradas e saídas. | UC10 |
| RF16 | O sistema deve permitir consultar e alterar os parâmetros do painel (seção 5.4). | UC11 |
| RF17 | O sistema deve informar as competências que possuem dados, para servir de padrão ao painel. | UC09 |

# 5. Regras de negócio {.quebra}

## 5.1 Cadastros

| Id | Regra |
|---|---|
| RN01 | O código do item de agendamento é obrigatório, único e tem até 20 caracteres; o nome é obrigatório (até 150 caracteres). |
| RN02 | O número da Geres é único e vai de 1 a 99; nome e município sede são obrigatórios. |
| RN03 | O CNES da unidade executante é obrigatório, único e tem exatamente 7 dígitos; a Geres de localização deve existir e estar ativa. |
| RN04 | Registros não são excluídos fisicamente: são inativados. Registros inativos não podem ser usados em novas ofertas, cotas ou movimentos, mas continuam nos dados históricos. |

## 5.2 Oferta, ocupação, fila e remanejamento

| Id | Regra |
|---|---|
| RN05 | Existe no máximo uma oferta por (competência, item, unidade executante). |
| RN06 | Uma oferta tem ao menos uma cota; cada cota é de uma Geres diferente e tem vagas ofertadas > 0. |
| RN07 | Em cada cota: 0 ≤ vagas ocupadas ≤ vagas ofertadas e realizados + faltas ≤ vagas ocupadas (todos ≥ 0). |
| RN08 | Uma oferta só pode ser excluída se nenhuma cota tiver vagas ocupadas. |
| RN09 | Existe no máximo um movimento de fila por (competência, item, Geres); fila atual, entradas e saídas são inteiros ≥ 0. |
| RN10 | O Gestor Regional só registra movimento de fila da Geres à qual está vinculado. |
| RN11 | No remanejamento, Geres de origem e destino devem ser diferentes; a quantidade deve ser > 0 e ≤ vagas livres da cota de origem (ofertadas − ocupadas); a justificativa é obrigatória (até 500 caracteres). |
| RN12 | O remanejamento reduz as vagas ofertadas da cota de origem e aumenta as da cota de destino (criando-a, se não existir). O total ofertado da oferta não muda. Cada remanejamento é registrado com usuário, data e hora e não pode ser desfeito (um novo remanejamento no sentido inverso corrige). |

## 5.3 Consolidação e cálculo dos indicadores

Para um item, um período de *n* meses (competência inicial a final, inclusive) e um filtro opcional de Geres (que considera apenas as cotas destinadas e os movimentos daquela Geres):

| Id | Indicador | Fórmula |
|---|---|---|
| RN13 | Oferta | soma das vagas ofertadas das cotas no período ÷ *n* |
| RN13 | Ocupação | soma das vagas ocupadas no período ÷ *n* |
| RN13 | Demanda mensal (média/mês de entradas) | soma das entradas no período ÷ *n* |
| RN13 | Média/mês de saídas | soma das saídas no período ÷ *n* |
| RN13 | Fila atual (lista total) | soma da fila atual na competência final do período |
| RN14 | % Ocupação | Ocupação ÷ Oferta (0 quando Oferta = 0) |
| RN14 | % Perda primária | (Oferta − Ocupação) ÷ Oferta (0 quando Oferta = 0) |
| RN14 | % Perda secundária | Faltas ÷ Ocupação (0 quando Ocupação = 0) |
| RN15 | Cobertura da oferta | Oferta ÷ Demanda |
| RN15 | Pressão da fila | Fila ÷ Demanda |
| RN15 | Oferta vs fila | Oferta ÷ Fila (indefinido quando Fila = 0) |
| RN16 | Vagas livres | Oferta − Ocupação |
| RN16 | Meses para zerar a fila | Fila ÷ Vagas livres (∞ quando Vagas livres = 0 e Fila > 0; 0 quando Fila = 0) |
| RN16 | Crescimento mensal da fila | Demanda − Oferta (positivo: a fila cresce) |
| RN16 | Prazo realista para zerar a fila (meses) | Fila ÷ (Oferta − Demanda) quando Oferta > Demanda; ∞ ("oferta insuficiente") caso contrário |
| RN17 | Denominador de demanda | Quando a demanda mensal é 0, Cobertura e Pressão usam 1 como denominador, para evitar divisão por zero |

## 5.4 Score de risco, classificação e diagnóstico

Parâmetros configuráveis (UC11), com os valores padrão vindos de F3:

| Parâmetro | Padrão | Uso |
|---|---|---|
| Ocupação mínima saudável | 0,70 (70%) | Abaixo disso a ocupação é considerada baixa |
| Cobertura máxima para equilíbrio | 1,30 | Acima disso há sobreoferta |
| Cobertura mínima para risco de vazio | 0,90 | Abaixo disso há vazio assistencial |
| Peso da insuficiência de oferta no score | 0,70 | Fórmula do score |
| Limite da faixa Verde | 1,5 | Score ≤ 1,5 |
| Limite da faixa Amarela | 3,0 | 1,5 < Score ≤ 3 |
| Limite da faixa Laranja | 5,0 | 3 < Score ≤ 5; acima é Vermelho |

| Id | Regra |
|---|---|
| RN18 | **Score de risco** = Pressão da fila × (1 + Peso × min(1, 1 ÷ Cobertura)). Com Cobertura = 0, min(1, 1 ÷ Cobertura) = 1. |
| RN19 | **Classificação**: VERDE se Score ≤ limite Verde; AMARELO se ≤ limite Amarelo; LARANJA se ≤ limite Laranja; VERMELHO acima. |
| RN20 | **Diagnóstico assistencial**, avaliado nesta ordem: (1) Cobertura < cobertura mínima de risco de vazio → **Vazio Assistencial**; (2) Cobertura < 1 → **Risco de Vazio**; (3) Pressão > 1 e % Ocupação ≥ ocupação mínima → **Paradoxo Operacional** (a oferta cobre a demanda do mês, mas a fila acumulada não cai); (4) Pressão > 1 e % Ocupação < ocupação mínima → **Ineficiência Crítica** (fila alta com vagas ociosas); (5) Cobertura ≤ cobertura máxima de equilíbrio → **Equilíbrio Assistencial**; (6) % Ocupação ≥ ocupação mínima → **Sobreoferta Gerenciada**; (7) caso contrário → **Sobreoferta com Ociosidade**. |
| RN21 | Interpretação das faixas (F3): VERDE — situação saudável; AMARELO — desequilíbrio incipiente, monitorar; LARANJA — risco moderado-alto; VERMELHO — risco crítico. |

> **Premissa sobre o score (RN18).** As fontes trazem as faixas do score e os nomes dos diagnósticos, mas não a fórmula do score nem as regras do diagnóstico; o próprio F3 indica que o painel está "em ajustes". As regras RN18 e RN20 foram definidas para este MVP e reproduzem as classificações e os diagnósticos dos 10 itens de abril/2026 de F3 (Apêndice A). Os valores numéricos do score diferem dos do slide. Como os pesos e limiares são parâmetros (UC11), a regra pode ser calibrada sem alterar o código.

# 6. Requisitos não funcionais {.quebra}

| Id | Categoria | Requisito |
|---|---|---|
| RNF01 | Usabilidade | Interface web responsiva, em português do Brasil, com as cores de classificação do painel (verde, amarelo, laranja, vermelho) e legenda sempre visível. |
| RNF02 | Segurança | Senhas armazenadas com BCrypt; API stateless protegida por token JWT com validade de 8 horas; autorização por perfil em cada endpoint. |
| RNF03 | Segurança | Comunicação do frontend com a API somente pelo prefixo `/api`; CORS restrito à origem do frontend. |
| RNF04 | Desempenho | O painel de uma competência com até 500 itens deve responder em até 2 segundos, com a consolidação feita no banco de dados. |
| RNF05 | Manutenibilidade | Backend e frontend seguem Clean Architecture (domínio sem dependência de framework) e Clean Code; regras de cálculo cobertas por testes unitários. |
| RNF06 | Portabilidade | Frontend, backend e banco executam em contêineres Docker; o backend sobe com o PostgreSQL por Docker Compose. |
| RNF07 | Banco de dados | PostgreSQL com versionamento de esquema por Flyway. |
| RNF08 | Tecnologia | Backend em Java 25, Spring Boot e Maven; frontend em Angular 22, Tailwind CSS e Spartan UI. |
| RNF09 | Rastreabilidade | Remanejamentos registram usuário, data e hora; erros da API seguem o formato *Problem Details* (RFC 9457) com mensagens em português. |

# 7. Diagrama de casos de uso {.quebra}

![Diagrama de casos de uso](../img/requisitos/casos-de-uso.png)

# 8. Modelo de domínio (análise) {.quebra}

O modelo abaixo reúne as entidades de análise usadas pelos casos de uso. `IndicadoresItem` não é persistida: é calculada a cada consulta pela `CalculadoraIndicadores`.

![Modelo de domínio](../img/requisitos/modelo-dominio.png)

# 9. Especificação e análise dos casos de uso {.quebra}

Convenção dos diagramas de classes de análise: **«boundary»** são telas e formulários, **«control»** coordena o caso de uso e aplica regras, **«entity»** são as informações persistentes do domínio.

## UC01 — Autenticar usuário {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Usuário (qualquer perfil) |
| Objetivo | Acessar o sistema com e-mail e senha |
| Pré-condições | Usuário cadastrado e ativo |
| Pós-condições | Token de acesso emitido; o usuário vê o painel e o menu do seu perfil |
| Requisitos e regras | RF01, RF02, RNF02 |

**Fluxo principal**

1. O usuário informa e-mail e senha na tela de login.
2. O sistema localiza o usuário pelo e-mail e confere a senha.
3. O sistema emite o token de acesso com nome, e-mail, perfil e Geres do usuário.
4. O sistema abre o painel (UC09).

**Fluxos de exceção**

- E1 (passo 2): e-mail inexistente, senha incorreta ou usuário inativo → o sistema exibe "E-mail ou senha inválidos" sem indicar qual campo está errado.
- E2: token expirado em qualquer tela → o sistema volta para o login.

![UC01 classes de análise](../img/requisitos/uc01-classes.png)

![UC01 sequência](../img/requisitos/uc01-sequencia.png)

## UC02 — Manter itens de agendamento {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Administrador (inclusão, alteração e inativação); demais perfis só consultam |
| Objetivo | Manter a lista de especialidades, consultas e exames usados para organizar oferta e demanda |
| Pré-condições | Usuário autenticado |
| Pós-condições | Item incluído, alterado ou inativado |
| Requisitos e regras | RF03, RN01, RN04 |

**Fluxo principal**

1. O usuário acessa "Itens de agendamento"; o sistema lista os itens, com filtro por nome/código e situação.
2. O administrador escolhe "Novo item" e informa código, nome e tipo (consulta ou exame).
3. O sistema valida os campos e a unicidade do código (RN01) e salva o item como ativo.

**Fluxos alternativos**

- A1 Alterar: o administrador edita um item; o sistema valida e salva.
- A2 Inativar: o administrador inativa um item (RN04); o item deixa de aparecer nas listas de seleção de novas ofertas e movimentos.
- A3 Reativar: o administrador altera a situação do item para ativo.

**Fluxos de exceção**

- E1: código já existente → "Já existe um item com o código informado".
- E2: campos obrigatórios ausentes → mensagens por campo.

![UC02 classes de análise](../img/requisitos/uc02-classes.png)

![UC02 sequência](../img/requisitos/uc02-sequencia.png)

## UC03 — Manter Geres {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Administrador (inclusão, alteração e inativação); demais perfis só consultam |
| Objetivo | Manter as Gerências Regionais de Saúde que recebem cotas e possuem demanda |
| Pré-condições | Usuário autenticado |
| Pós-condições | Geres incluída, alterada ou inativada |
| Requisitos e regras | RF04, RN02, RN04 |

**Fluxo principal**

1. O usuário acessa "Geres"; o sistema lista as Geres ordenadas por número.
2. O administrador escolhe "Nova Geres" e informa número, nome e município sede.
3. O sistema valida os dados e a unicidade do número (RN02) e salva.

**Fluxos alternativos e de exceção**: iguais aos do UC02 (alterar, inativar, reativar; número duplicado → "Já existe uma Geres com o número informado").

![UC03 classes de análise](../img/requisitos/uc03-classes.png)

![UC03 sequência](../img/requisitos/uc03-sequencia.png)

## UC04 — Manter unidades executantes {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Administrador (inclusão, alteração e inativação); demais perfis só consultam |
| Objetivo | Manter os estabelecimentos que ofertam vagas |
| Pré-condições | Ao menos uma Geres ativa |
| Pós-condições | Unidade incluída, alterada ou inativada |
| Requisitos e regras | RF05, RN03, RN04 |

**Fluxo principal**

1. O usuário acessa "Unidades executantes"; o sistema lista as unidades com filtro por nome, Geres e situação.
2. O administrador informa CNES, nome, município, nível (central ou regional) e Geres de localização.
3. O sistema valida o CNES (7 dígitos, único) e a Geres (existente e ativa) e salva.

**Fluxos alternativos e de exceção**: alterar, inativar e reativar como no UC02; CNES inválido ou duplicado e Geres inativa geram mensagens específicas.

![UC04 classes de análise](../img/requisitos/uc04-classes.png)

![UC04 sequência](../img/requisitos/uc04-sequencia.png)

## UC05 — Registrar oferta de vagas {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Gestor Central, Administrador |
| Objetivo | Registrar as vagas que uma UE oferta num mês para um item e como essas vagas são distribuídas em cotas entre as Geres |
| Pré-condições | Item, unidade e Geres ativos |
| Pós-condições | Oferta registrada com suas cotas; o painel passa a considerá-la |
| Requisitos e regras | RF06, RF07, RN04–RN06, RN08 |

**Fluxo principal**

1. O gestor acessa "Ofertas de vagas" e escolhe a competência; o sistema lista as ofertas da competência (item, unidade, total ofertado, total ocupado).
2. O gestor escolhe "Nova oferta" e informa competência, item e unidade executante.
3. O gestor adiciona uma ou mais cotas, cada uma com Geres e quantidade de vagas.
4. O sistema valida RN05 e RN06 e registra a oferta com vagas ocupadas, realizados e faltas zerados.

**Fluxos alternativos**

- A1 Excluir: o gestor exclui uma oferta registrada por engano; o sistema verifica RN08.
- A2 Consultar: o gestor abre uma oferta e vê as cotas, a produção (UC06) e o histórico de remanejamentos (UC08).

**Fluxos de exceção**

- E1: oferta já existente para a mesma competência, item e unidade → "Já existe oferta desta unidade para o item na competência".
- E2: cota com Geres repetida ou vagas ≤ 0 → mensagem na cota.
- E3: exclusão com ocupação registrada → "A oferta possui vagas ocupadas e não pode ser excluída".

![UC05 classes de análise](../img/requisitos/uc05-classes.png)

![UC05 sequência](../img/requisitos/uc05-sequencia.png)

## UC06 — Registrar ocupação e comparecimento {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Gestor Central, Administrador |
| Objetivo | Registrar quantas vagas de cada cota foram agendadas e quantos pacientes compareceram ou faltaram, base das perdas primária e secundária |
| Pré-condições | Oferta registrada (UC05) |
| Pós-condições | Produção das cotas atualizada |
| Requisitos e regras | RF08, RN07 |

**Fluxo principal**

1. O gestor abre uma oferta e escolhe "Registrar ocupação".
2. Para cada cota, o sistema mostra as vagas ofertadas e o gestor informa vagas ocupadas, atendimentos realizados e faltas.
3. O sistema valida RN07 em todas as cotas e salva todas de uma vez.
4. O sistema mostra a % de ocupação e as perdas da oferta atualizadas.

**Fluxo de exceção**

- E1: alguma cota viola RN07 → nada é salvo e o sistema indica a cota e a regra violada.

![UC06 classes de análise](../img/requisitos/uc06-classes.png)

![UC06 sequência](../img/requisitos/uc06-sequencia.png)

## UC07 — Registrar movimento da fila {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Gestor Central, Gestor Regional (só a própria Geres), Administrador |
| Objetivo | Registrar mensalmente, por item e Geres, o tamanho da fila e o fluxo de entradas e saídas |
| Pré-condições | Item e Geres ativos |
| Pós-condições | Movimento criado ou substituído |
| Requisitos e regras | RF09, RN09, RN10 |

**Fluxo principal**

1. O gestor acessa "Movimento da fila", escolhe a competência e, opcionalmente, a Geres; o sistema lista os movimentos.
2. O gestor informa item, Geres, fila atual, entradas (solicitações autorizadas no mês) e saídas (marcadas, realizadas, faltou ou chegada confirmada).
3. O sistema verifica a permissão sobre a Geres (RN10) e os valores (RN09).
4. Se já existe movimento para a competência, item e Geres, o sistema o atualiza; senão, cria um novo.

**Fluxos de exceção**

- E1: Gestor Regional informa outra Geres → "Você só pode registrar movimentos da sua Geres".
- E2: valor negativo → mensagem no campo.

![UC07 classes de análise](../img/requisitos/uc07-classes.png)

![UC07 sequência](../img/requisitos/uc07-sequencia.png)

## UC08 — Remanejar cotas entre Geres {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Gestor Central, Administrador |
| Objetivo | Transferir vagas não agendadas de uma Geres para outra com maior pressão de fila, reduzindo a perda primária |
| Pré-condições | Oferta com cota de origem com vagas livres |
| Pós-condições | Cotas atualizadas e remanejamento registrado no histórico |
| Requisitos e regras | RF10, RF11, RN11, RN12 |

**Fluxo principal**

1. O gestor abre uma oferta e escolhe "Remanejar".
2. O sistema mostra as cotas com vagas livres.
3. O gestor escolhe Geres de origem, Geres de destino, quantidade e justificativa.
4. O sistema valida RN11, atualiza as cotas (RN12) e registra o remanejamento com usuário, data e hora.

**Fluxo alternativo**

- A1 Histórico: o gestor acessa "Remanejamentos", escolhe a competência e vê item, unidade, origem, destino, quantidade, justificativa, responsável e data/hora.

**Fluxos de exceção**

- E1: origem igual ao destino → "Origem e destino devem ser diferentes".
- E2: quantidade maior que as vagas livres → "A Geres de origem tem apenas N vagas livres".

![UC08 classes de análise](../img/requisitos/uc08-classes.png)

![UC08 sequência](../img/requisitos/uc08-sequencia.png)

## UC09 — Consultar painel de gestão de oferta {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Usuário (qualquer perfil) |
| Objetivo | Ver, por item, demanda, oferta, aproveitamento, suficiência e o diagnóstico, para decidir onde intervir |
| Pré-condições | Usuário autenticado |
| Pós-condições | Nenhuma (consulta) |
| Requisitos e regras | RF12–RF14, RF17, RN13–RN21 |

**Fluxo principal**

1. O usuário acessa o painel; o sistema sugere como período a competência mais recente com dados.
2. O usuário ajusta, se quiser, competência inicial e final, Geres, classificação e diagnóstico.
3. O sistema consolida oferta, ocupação, faltas, entradas, saídas e fila por item (RN13).
4. O sistema calcula os indicadores, o score, a classificação e o diagnóstico de cada item (RN14–RN20) com os parâmetros vigentes.
5. O sistema exibe a tabela ordenada por score decrescente, com cores por classificação, a legenda, os limiares e o resumo por classificação.
6. O usuário pode abrir o detalhamento de um item (UC10).

**Fluxos alternativos**

- A1: sem dados no período → o sistema informa "Não há dados para o período" e mantém os filtros.
- A2: competência final anterior à inicial → o sistema troca as datas.

![UC09 classes de análise](../img/requisitos/uc09-classes.png)

![UC09 sequência](../img/requisitos/uc09-sequencia.png)

## UC10 — Consultar detalhamento do item {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Usuário (qualquer perfil) |
| Objetivo | Entender onde está a demanda e quem oferta um item |
| Pré-condições | Item existente |
| Pós-condições | Nenhuma (consulta) |
| Requisitos e regras | RF15, RN13–RN20 |

**Fluxo principal**

1. O usuário seleciona um item no painel (com o período e a Geres do painel).
2. O sistema mostra os indicadores do item (como no UC09).
3. O sistema mostra a **lista por Geres** (fila atual, média de entradas e de saídas), a **oferta por unidade executante** (ofertadas, ocupadas, % ocupação), a **oferta por Geres** (ofertadas, ocupadas, vagas livres) e a **série mensal** do período (oferta, ocupação, entradas e saídas), com gráfico de entradas × saídas.

**Fluxo de exceção**

- E1: item inexistente → "Item de agendamento não encontrado".

![UC10 classes de análise](../img/requisitos/uc10-classes.png)

![UC10 sequência](../img/requisitos/uc10-sequencia.png)

## UC11 — Configurar parâmetros do painel {.quebra}

| Campo | Descrição |
|---|---|
| Atores | Administrador (alteração); demais perfis só consultam |
| Objetivo | Ajustar os limiares de ocupação, cobertura, peso do score e faixas de classificação |
| Pré-condições | Usuário autenticado |
| Pós-condições | Novos parâmetros vigentes para todas as consultas |
| Requisitos e regras | RF16, RN18–RN20, seção 5.4 |

**Fluxo principal**

1. O administrador acessa "Parâmetros"; o sistema mostra os valores vigentes.
2. O administrador altera os valores e salva.
3. O sistema valida: 0 < ocupação mínima ≤ 1; 0 < cobertura mínima de risco de vazio < 1 ≤ cobertura máxima de equilíbrio; 0 ≤ peso ≤ 5; 0 < limite verde < limite amarelo < limite laranja.
4. O sistema salva; as próximas consultas ao painel usam os novos valores.

**Fluxo de exceção**

- E1: valores fora das regras → mensagens por campo e nada é salvo.

![UC11 classes de análise](../img/requisitos/uc11-classes.png)

![UC11 sequência](../img/requisitos/uc11-sequencia.png)

# 10. Fora do escopo do MVP {.quebra}

- Integração automática com o CMCE (os dados são registrados manualmente no MVP; a importação fica como evolução).
- Gestão de solicitações individuais, pacientes, agendamentos e regulação médica.
- Transporte sanitário (TFD), overbooking e contato com pacientes.
- Cadastro de usuários pela interface (os usuários iniciais são criados pela migração do banco).
- Exportação do painel para planilha ou PDF.

# 11. Premissas e pendências {.quebra}

| Id | Premissa ou pendência |
|---|---|
| P1 | A fórmula do score de risco e as regras do diagnóstico (RN18 e RN20) foram definidas pelo MVP por não constarem das fontes; devem ser validadas com a GRAMB. |
| P2 | "Demanda mensal" é a média mensal de solicitações autorizadas (entradas), como indica F2. |
| P3 | "Saídas" considera as situações "Marcadas", "Realizadas", "Faltou" e "Chegada Confirmada" (F2), informadas já somadas. |
| P4 | Os dados iniciais do banco reproduzem os totais de abril/2026 de F3 e os itens de F2; a distribuição por Geres e unidades é ilustrativa. |
| P5 | Fila e oferta são informadas por competência mensal, que é a granularidade de F2 e F3. |

# Apêndice A — Validação das regras com os dados de F3 (abril/2026) {.quebra}

Os valores de oferta, ocupação, demanda e fila abaixo são os de F3. As colunas "MVP" mostram o resultado de RN18–RN20 com os parâmetros padrão.

| Item | Cobertura | Pressão | % Ocup. | Score F3 | Score MVP | Classificação F3 / MVP | Diagnóstico F3 / MVP |
|---|--:|--:|--:|--:|--:|---|---|
| Alergologia adulto | 0,75 | 6,78 | 94,7% | 11,56 | 11,53 | Vermelho / Vermelho | Vazio Assistencial / Vazio Assistencial |
| Colonoscopia adulto | 1,19 | 2,95 | 89,2% | 4,99 | 4,70 | Laranja / Laranja | Paradoxo Operacional / Paradoxo Operacional |
| Dermatologia adulto | 1,17 | 5,46 | 97,2% | 9,37 | 8,74 | Vermelho / Vermelho | Paradoxo Operacional / Paradoxo Operacional |
| Audiometria / logoaudiometria / imitanciometria | 1,94 | 8,30 | 85,9% | 8,54 | 11,29 | Vermelho / Vermelho | Paradoxo Operacional / Paradoxo Operacional |
| Avaliação urodinâmica completa adulto | 0,01 | 56,55 | 100,0% | 167,71 | 96,14 | Vermelho / Vermelho | Vazio Assistencial / Vazio Assistencial |
| Angiologia adulto / cirurgia vascular | 0,84 | 18,54 | 99,0% | 37,08 | 31,52 | Vermelho / Vermelho | Vazio Assistencial / Vazio Assistencial |
| Citologia do sistema respiratório | 1,00 | 0,06 | 81,3% | 0,13 | 0,11 | Verde / Verde | Equilíbrio / Equilíbrio |
| Mamografia | 2,10 | 0,25 | 81,6% | 1,20 | 0,33 | Verde / Verde | Sobreoferta Gerenciada / Sobreoferta Gerenciada |
| US articulação / partes moles / parede abdominal | 0,30 | 12,61 | 95,8% | 26,45 | 21,44 | Vermelho / Vermelho | Vazio Assistencial / Vazio Assistencial |
| Ambulatório de transexualidade adulto | 1,15 | 9,04 | 98,1% | 15,74 | 14,55 | Vermelho / Vermelho | Paradoxo Operacional / Paradoxo Operacional |

As 10 classificações e os 10 diagnósticos coincidem. Os demais indicadores (vagas livres, meses para zerar a fila, crescimento mensal e prazo realista) reproduzem exatamente os valores de F3.
