import Base
import ../nucleo/mundo.bend as M
import ../nucleo/descricao.bend as D

# ===========================================================================
# web.bend — a fronteira do WebView.
#
# Compila para um módulo ES (`-o engine.mjs`). A casca HTML/JS importa as
# funções abaixo, traduz teclado/ponteiro e pinta a descrição que o Bend
# devolve. Nenhuma regra do mundo é reimplementada em JavaScript.
# ===========================================================================

def iniciar() -> M.Mundo:
  M.iniciar(100n)

def teclar(m: M.Mundo, code: U32, down: Bool) -> M.Mundo:
  M.tecla(m, code, down)

def clicar(m: M.Mundo, x: U32, y: U32, botao: U32, down: Bool) -> M.Mundo:
  M.clique(m, x, y, botao, down)

def descrever(m: M.Mundo) -> D.Descricao:
  D.descrever(m)
