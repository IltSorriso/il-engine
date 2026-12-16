import Base
import ./checagem.bend as C
import ../nucleo/mundo.bend as M

def dois() -> M.Mundo:
  M.Mundo{
    M.Bolha{0, 0, 0, 2, 2, 100} <> M.Bolha{1, 1, 1, 2, 2, 200} <> Nil{},
    0, True{}}

def totalDe(m: M.Mundo) -> Nat:
  M.Mundo{bolhas, foco, ativo} = m
  M.tam(bolhas)

def focoDe(m: M.Mundo) -> U32:
  M.Mundo{bolhas, foco, ativo} = m
  foco

def ativoDe(m: M.Mundo) -> Bool:
  M.Mundo{bolhas, foco, ativo} = m
  ativo

def xPrimeira(m: M.Mundo) -> U32:
  M.Mundo{bolhas, foco, ativo} = m
  match bolhas:
    case Nil{}:
      0
    case Con{h, t}:
      match h:
        case M.Bolha{id, x, y, l, a, cor}:
          x

def yPrimeira(m: M.Mundo) -> U32:
  M.Mundo{bolhas, foco, ativo} = m
  match bolhas:
    case Nil{}:
      0
    case Con{h, t}:
      match h:
        case M.Bolha{id, x, y, l, a, cor}:
          y

def eventosIntegrados() -> List<&2, Event>:
  [
    Press{0, Tool.Mouse{}, 320.0, 576.0, 0, 0, True{}},
    Key{63235, True{}},
    Key{63235, True{}},
    Key{63233, True{}},
    Key{32, True{}},
    Press{0, Tool.Mouse{}, 192.0, 128.0, 0, 0, True{}},
    Key{63235, True{}}
  ]

def eventosWeb() -> List<&2, Event>:
  [
    Key{63235, True{}},
    Press{0, Tool.Mouse{}, 32.0, 32.0, 0, 0, True{}},
    Key{63233, True{}}
  ]

def main() -> IO(Unit):
  do IO<Unit>:
    # Sessão inteira no mundo de 100: clica na 42, move, passa para a 43,
    # volta clicando na 0 (6,4) e move a 0 para a direita.
    +s : M.Mundo = M.passo(M.iniciar(100n), eventosIntegrados())
    C.confereNat("integrado: total conservado", totalDe(s), 100n)
    C.confereU32("integrado: foco final", focoDe(s), 0)
    C.confereBool("integrado: segue ativo", ativoDe(s), True{})
    C.confereU32("integrado: bolha 0 andou em x", xPrimeira(s), 7)
    C.confereU32("integrado: bolha 0 manteve y", yPrimeira(s), 4)

    # O caminho do WebView (tecla/clique) tem de dar o mesmo mundo que o
    # caminho nativo (lista de eventos).
    +web : M.Mundo = M.tecla(M.clique(M.tecla(dois(), 63235, True{}),
      32, 32, 0, True{}), 63233, True{})
    +nativo : M.Mundo = M.passo(dois(), eventosWeb())
    C.confereU32("web e nativo: mesmo foco", focoDe(web), focoDe(nativo))
    C.confereU32("web e nativo: mesma bolha 0", xPrimeira(web),
      xPrimeira(nativo))
    C.confereNat("web e nativo: mesmo total", totalDe(web), totalDe(nativo))

    +fim : M.Mundo = M.passo(dois(), [Close{}])
    C.confereBool("integrado: Close encerra a sessão", ativoDe(fim), False{})
