#!/bin/sh
# ---------------------------------------------------------------------------
# gerar.sh — monta o alvo WebView.
#
# O Bend não gera página com `-o x.js` (isso é programa Node/Bun). O módulo
# de navegador é `-o x.mjs`; aqui ele é compilado e copiado para
# `web/engine.js`, que o `web/index.html` importa. `out/web/` recebe a cópia
# pronta para servir.
# ---------------------------------------------------------------------------
set -eu
cd "$(dirname "$0")/../.."
export PATH="$HOME/.elan/bin:$PATH"
BEND=${BEND:-bend}

mkdir -p build/web out/web
"$BEND" alvos/web.bend -o build/web/engine.mjs
{
  printf '%s\n' "/* Il Engine — módulo gerado por Bend 2.0.40; NÃO edite à mão. */"
  printf '%s\n' "/* O runtime do Bend neste arquivo é Apache-2.0; ver TERCEIROS.md e LICENSES/Bend-Apache-2.0.txt. */"
  cat build/web/engine.mjs
} > web/engine.js
cp web/engine.js out/web/engine.js
cp web/index.html out/web/index.html
if [ -f web/bench.html ]; then
  cp web/bench.html out/web/bench.html
fi
chmod 644 web/engine.js web/index.html web/bench.html out/web/* 2>/dev/null || true

echo "web: out/web/index.html + out/web/engine.js"
