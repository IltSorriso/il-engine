import Base
import ../../nucleo/mundo.bend as M
import ../../nucleo/imagem.bend as I

# ===========================================================================
# puro.bend — quanto custa PRODUZIR um quadro, sem janela e sem navegador.
#
# Mede, com IO.now (ms monotônicos):
#   - passo: N quadros de 4 eventos sobre o mundo de 100 bolhas;
#   - imagem: N construções da Image de 1024 x 768, com a contagem de nós;
#   - nos: N travessias da Image já pronta (para separar o custo da medição).
#
# O `IO.pure` entre os dois relógios obriga a avaliação estrita: o valor
# atravessa o efeito, então não há como o compilador omiti-lo.
# ===========================================================================

def eventos() -> List<&2, Event>:
  [Key{63235, True{}}, Key{63234, True{}}, Key{63233, True{}},
    Key{63232, True{}}]

def passoVezes(
  n: Nat, +ev: List<&2, Event>, +s: M.Mundo
) -> M.Mundo:
  match n:
    case 0n:
      s
    case 1n+p:
      passoVezes(p, ev, M.passo(s, ev))

def imagemVezes(n: Nat, +s: M.Mundo, acc: Nat) -> Nat:
  match n:
    case 0n:
      acc
    case 1n+p:
      +img = I.imagem(s)
      imagemVezes(p, s, Nat.add(acc, I.nos(img)))

def nosVezes(n: Nat, +img: Image, acc: Nat) -> Nat:
  match n:
    case 0n:
      acc
    case 1n+p:
      nosVezes(p, img, Nat.add(acc, I.nos(img)))

def relogio(rotulo: String, ms: Nat) -> IO(Unit):
  IO.print("bench " ++ rotulo ++ " " ++ Nat.show(ms))

def main() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.iniciar(100n)
    +ev : List<&2, Event> = eventos()
    +quadro : Image = I.imagem(s)

    IO.print("bench passo_n 3000")
    t0 : Nat <- IO.now()
    r : M.Mundo <- IO.pure(M.Mundo, passoVezes(3000n, ev, s))
    t1 : Nat <- IO.now()
    relogio("passo_ms", Nat.sub(t1, t0))
    IO.print("bench passo_total " ++ Nat.show(M.total(r)))

    IO.print("bench imagem_n 1000")
    t2 : Nat <- IO.now()
    +soma : Nat <- IO.pure(Nat, imagemVezes(1000n, s, 0n))
    t3 : Nat <- IO.now()
    relogio("imagem_ms", Nat.sub(t3, t2))
    IO.print("bench imagem_nos " ++ Nat.show(soma))

    IO.print("bench nos_n 1000")
    t4 : Nat <- IO.now()
    +soma2 : Nat <- IO.pure(Nat, nosVezes(1000n, quadro, 0n))
    t5 : Nat <- IO.now()
    relogio("nos_ms", Nat.sub(t5, t4))
    IO.print("bench nos_quadro " ++ Nat.show(I.nos(quadro)))
