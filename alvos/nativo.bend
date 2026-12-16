import Base
import ../nucleo/mundo.bend as M
import ../nucleo/imagem.bend as I

# ===========================================================================
# nativo.bend — a janela X11 da Il Engine.
#
# Só aqui há impureza: App.run abre a janela, o frame recebe a Image pura e
# o tick entrega os eventos ao passo puro. O estado é o mesmo do WebView.
# ===========================================================================

def view(m: M.Mundo) -> M.Mundo & Image:
  +m2 = m
  (m2, I.imagem(m2))

def tickCom(p: M.Mundo) -> IO(Maybe<M.Mundo>):
  match p:
    case M.Mundo{bolhas, foco, True{}}:
      IO.pure(Maybe<M.Mundo>, Some{M.Mundo{bolhas, foco, True{}}})
    case M.Mundo{bolhas, foco, False{}}:
      IO.pure(Maybe<M.Mundo>, None{})

def tick(events: List<Event>, m: M.Mundo) -> IO(Maybe<M.Mundo>):
  tickCom(M.passo(m, M.eventosDados(events)))

def main() -> IO(Unit):
  App.run(~M.Mundo, ~App{view, tick}, "Il Engine — 100 bolhas", 1024, 768,
    M.iniciar(100n))
