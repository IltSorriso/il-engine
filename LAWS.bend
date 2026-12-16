import Base
import ./nucleo/mundo.bend as M

# ===========================================================================
# LAWS.bend — as leis do núcleo puro da Il Engine.
#
# QUEM ESCREVE É O HUMANO. A IA não edita leis: ela as PROVA em PROOF.bend.
#
# Portão:  bend PROOF.bend            → ALL PROOFS CHECK
# Kernel:  bend PROOF.bend --verdict  → recheca com o kernel provado em Lean
#
# Regra de higiene: lei que não pode falhar é comentário. Toda lei nova passa
# pelo teste de mutação antes de contar como cobertura.
# ===========================================================================

# LEI 1 (movimento) — mover a bolha focada não cria nem apaga bolhas.
law mover_conserva:
  for +cmd: M.Comando
  for +foco: U32
  for +bs: List<&2, M.Bolha>
  {M.tam(M.moverLista(cmd, foco, bs)) == M.tam(bs) : Nat}

# LEI 2 (sessão) — qualquer sequência de eventos conserva o número de bolhas.
# É a garantia de que foco, clique, tecla e Close não são atalhos para criar
# ou destruir mundo.
law passo_conserva:
  for +m: M.Mundo
  for es: List<&2, Event>
  {M.total(M.passo(m, es)) == M.total(m) : Nat}

# VETOR 3 (mundo) — o mundo de teste começa com exatamente 100 bolhas.
# Vetor é REGRESSÃO, não teorema: fixa o caso concreto da primeira sessão.
law vetor_iniciar_cem:
  {M.total(M.iniciar(100n)) == 100n : Nat}
