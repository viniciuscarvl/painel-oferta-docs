# Painel de Gestão de Oferta Ambulatorial — Documentação

Documentação do MVP do painel de gestão de oferta ambulatorial para a secretaria de saúde. Os documentos são o guia da implementação do backend e do frontend.

## Documentos

| Documento | PDF | Fonte |
|---|---|---|
| Documento de Requisitos e Análise (casos de uso, regras de negócio, diagramas de classes de análise e de sequência por caso de uso) | [pdf/01-documento-de-requisitos.pdf](pdf/01-documento-de-requisitos.pdf) | [docs/01-documento-de-requisitos.md](docs/01-documento-de-requisitos.md) |
| Documento de Arquitetura (Clean Architecture, mapeamento análise → projeto, diagramas de classes da arquitetura e de sequência atualizados por caso de uso) | [pdf/02-documento-de-arquitetura.pdf](pdf/02-documento-de-arquitetura.pdf) | [docs/02-documento-de-arquitetura.md](docs/02-documento-de-arquitetura.md) |

## Repositórios relacionados

- [painel-oferta-api](https://github.com/viniciuscarvl/painel-oferta-api): backend Java 25 + Spring Boot.
- [painel-oferta-web](https://github.com/viniciuscarvl/painel-oferta-web): frontend Angular 22 + Tailwind + Spartan.

## Estrutura

```
diagramas/        fontes PlantUML (requisitos/ e arquitetura/) e estilo comum
img/              imagens PNG geradas a partir das fontes
docs/             textos dos documentos em Markdown
pdf/              PDFs gerados
scripts/          build.sh e folha de estilo do PDF
```

## Como gerar os PDFs

Requisitos: Java 17+, [PlantUML](https://plantuml.com) (jar), Graphviz, pandoc e WeasyPrint.

```bash
PLANTUML_JAR=/caminho/plantuml.jar scripts/build.sh
```

O script gera as imagens de `diagramas/` em `img/` e converte cada documento de `docs/` em PDF dentro de `pdf/`.
