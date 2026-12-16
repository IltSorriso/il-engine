#!/bin/sh
# ---------------------------------------------------------------------------
# mutantes.sh — prova que as leis pegam.
#
# Uma lei que não pode falhar não é lei: é comentário. Este script quebra a
# IMPLEMENTAÇÃO de propósito (sem tocar em LAWS.bend nem PROOF.bend) e exige
# que o portão feche. Se um mutante sobreviver, há uma lei fraca — e o script
# falha. Também confere que o mutante escolhido ainda compila como módulo,
# para a morte não ser um erro de digitação.
#
# Mutantes:
#   M1  moverLista esquece a cabeça            → mata mover_conserva
#   M2  Close devolve mundo vazio              → mata passo_conserva
#       (a prova falha no lema passoEvento_conserva, do qual a lei depende)
#   M3  iniciar(100) gera 99                   → mata vetor_iniciar_cem
# ---------------------------------------------------------------------------
set -eu
cd "$(dirname "$0")/.."
export PATH="$HOME/.elan/bin:$PATH"
BEND=${BEND:-bend}

S=$(mktemp -d)
trap 'rm -rf "$S"' EXIT
mkdir -p "$S/nucleo"
cp LAWS.bend PROOF.bend "$S/"
cp nucleo/*.bend "$S/nucleo/"

falhas=0

# Controle: sem mutação, o portão tem de passar.
if ! ( cd "$S" && "$BEND" PROOF.bend 2>&1 | grep -q "ALL PROOFS CHECK" ); then
  echo "CONTROLE FALHOU — o portão não passa antes de mutar." >&2
  exit 1
fi

gerar() {
  cat > "$S/mutar_$1.py"
}

gerar M1 <<'PY'
import pathlib
p = pathlib.Path("nucleo/mundo.bend"); t = p.read_text()
antigo = "      Bolha.moverSe(foco, cmd, h) <> moverLista(cmd, foco, t)"
novo = "      moverLista(cmd, foco, t)"
assert antigo in t, "ancora do M1 nao encontrada"
p.write_text(t.replace(antigo, novo, 1))
PY

gerar M2 <<'PY'
import pathlib
p = pathlib.Path("nucleo/mundo.bend"); t = p.read_text()
antigo = "    case Close{}:\n      aplicar(m, Sair{})"
novo = "    case Close{}:\n      Mundo{Nil{}, 0, False{}}"
assert antigo in t, "ancora do M2 nao encontrada"
p.write_text(t.replace(antigo, novo, 1))
PY

gerar M3 <<'PY'
import pathlib
p = pathlib.Path("nucleo/mundo.bend"); t = p.read_text()
antigo = "def iniciar(n: Nat) -> Mundo:\n  Mundo{gerar(n, 0), 0, True{}}"
novo = "def iniciar(n: Nat) -> Mundo:\n  Mundo{gerar(99n, 0), 0, True{}}"
assert antigo in t, "ancora do M3 nao encontrada"
p.write_text(t.replace(antigo, novo, 1))
PY

for M in M1 M2 M3; do
  cp "$(pwd)/nucleo/mundo.bend" "$S/nucleo/mundo.bend"
  ( cd "$S" && python3 "mutar_$M.py" )

  if ! ( cd "$S" && "$BEND" nucleo/mundo.bend --check-only 2>&1 | grep -q "ALL PROOFS CHECK" ); then
    echo "  $M: mutante inválido — o núcleo mutado não compila" >&2
    falhas=$((falhas + 1))
    continue
  fi

  if ( cd "$S" && "$BEND" PROOF.bend 2>&1 | grep -q "ALL PROOFS CHECK" ); then
    echo "  $M: SOBREVIVEU — lei fraca" >&2
    falhas=$((falhas + 1))
  else
    case "$M" in
      M1) alvo="Laws.mover_conserva" ;;
      M2) alvo="passoEvento_conserva" ;;
      M3) alvo="Laws.vetor_iniciar_cem" ;;
    esac
    saida=$( cd "$S" && "$BEND" PROOF.bend 2>&1 || true )
    if ! printf '%s\n' "$saida" | grep -q "Location: $alvo"; then
      echo "  $M: morto, mas fora da lei esperada ($alvo)" >&2
      printf '%s\n' "$saida" | sed -n '1,12p' >&2
      falhas=$((falhas + 1))
    else
      echo "  $M: morto — $alvo"
    fi
  fi
done

if [ "$falhas" -ne 0 ]; then
  echo "MUTAÇÃO FALHOU — $falhas lei(s) não pegaram o erro." >&2
  exit 1
fi
echo "MUTAÇÃO OK — 3 de 3 mortos: as leis são falsificáveis."
