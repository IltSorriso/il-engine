import Base
import ../../nucleo/mundo.bend as M
import ../../nucleo/imagem.bend as I

# ===========================================================================
# janela.bend — N quadros completos no alvo nativo (X11).
#
# Cada quadro: passo puro com quatro eventos, Image pura, Window.frame.
# O laço termina sozinho depois de N quadros; o medidor externo lê o tempo
# de CPU e o pico de RSS do processo. A janela paceia no refresh do display,
# então o tempo de parede inclui a espera do vsync; o de CPU não.
# ===========================================================================

def eventos() -> List<&2, Event>:
  [Key{63235, True{}}, Key{63234, True{}}, Key{63233, True{}},
    Key{63232, True{}}]

def laco(
  n: Nat, window: Window, +s: M.Mundo, +ev: List<&2, Event>
) -> IO(Unit):
  match n:
    case 0n:
      Window.close(window)
    case 1n+p:
      do IO<Unit>:
        +s2 : M.Mundo = M.passo(s, ev)
        +img : Image = I.imagem(s2)
        q : Window & Image & List<Event> <- Window.frame(window, img)
        laco(p, Pair.fst(Window, Image & List<Event>, q), s2, ev)

def main() -> IO(Unit):
  do IO<Unit>:
    window : Window <- IO.try(Window, Window.open("Il Engine bench", 1024,
      768))
    IO.print("bench janela_n 300")
    laco(300n, window, M.iniciar(100n), eventos())
    IO.print("bench janela_fim")
