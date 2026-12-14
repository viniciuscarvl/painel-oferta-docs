#!/usr/bin/env bash
# Gera as imagens dos diagramas (PlantUML) e os PDFs dos documentos.
# Requisitos: Java 17+, PlantUML (PLANTUML_JAR), Graphviz, Pandoc e WeasyPrint.
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
PLANTUML_JAR="${PLANTUML_JAR:-/opt/tools/plantuml.jar}"
JAVA="${JAVA:-java}"
cd "$RAIZ/diagramas"
for pasta in requisitos arquitetura; do
  compgen -G "$pasta/*.puml" >/dev/null || continue
  "$JAVA" -jar "$PLANTUML_JAR" -charset UTF-8 -tpng -o "../../img/$pasta" "$pasta"/*.puml
done
cd "$RAIZ/docs"
for doc in 01-documento-de-requisitos 02-documento-de-arquitetura; do
  [ -s "$doc.md" ] || continue
  pandoc "$doc.md" -f markdown -t html5 --standalone --toc --toc-depth=2 \
    --template "$RAIZ/scripts/template.html" --css "$RAIZ/scripts/estilo.css" --metadata lang=pt-BR -o "/tmp/$doc.html"
  python3 -m weasyprint --base-url "$RAIZ/docs/" "/tmp/$doc.html" "$RAIZ/pdf/$doc.pdf"
  echo "Gerado: pdf/$doc.pdf"
done
