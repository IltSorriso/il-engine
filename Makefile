# ---------------------------------------------------------------------------
# Makefile — Il Engine.
#
# Tudo que é regra roda em Bend. O portão é o núcleo: testes + leis + kernel.
# Ver agentes.md §4.
# ---------------------------------------------------------------------------

export PATH := $(HOME)/.elan/bin:$(PATH)

BEND ?= bend
export BEND

.DEFAULT_GOAL := tudo
.PHONY: help testar provar verificar mutantes bench nativo web tudo limpar

help: ## mostra esta ajuda
	@echo "Il Engine — alvos:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

testar: ## testes puros e integrados, em Bend
	$(BEND) tests/mundo.bend
	@echo
	$(BEND) tests/imagem.bend
	@echo
	$(BEND) tests/descricao.bend
	@echo
	$(BEND) tests/integracao.bend

provar: ## portão de provas (LAWS -> PROOF)
	$(BEND) PROOF.bend

verificar: provar ## provas + kernel provado em Lean
	$(BEND) PROOF.bend --verdict

mutantes: ## quebra a implementação de propósito: toda lei tem de matar
	@tools/mutantes.sh

bench: ## mede nativo e WebView (Xvfb, Firefox e o módulo web)
	@python3 tools/bench/medir.py

nativo: ## compila a janela nativa em out/nativo/il-engine
	@mkdir -p out/nativo
	$(BEND) alvos/nativo.bend -o out/nativo/il-engine

web: ## monta o alvo WebView em out/web
	@tools/web/gerar.sh

tudo: testar verificar mutantes ## o portão completo (use antes de commitar)

limpar: ## remove artefatos gerados
	rm -rf build out
	find . -name '*.olean' -delete
