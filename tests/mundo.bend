import Base
import ./checagem.bend as C
import ../nucleo/mundo.bend as M

def dois() -> M.Mundo:
  M.Mundo{
    M.Bolha{0, 0, 0, 2, 2, 100} <> M.Bolha{1, 1, 1, 2, 2, 200} <> Nil{},
    0, True{}}

def noCanto() -> M.Mundo:
  M.Mundo{M.Bolha{0, 30, 22, 2, 2, 100} <> Nil{}, 0, True{}}

# Leitura de um Mundo que veio de uma função: o valor entra como parâmetro,
# que é o único lugar onde o Bend deixa o match inspecionar campos.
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

def testeInicial() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.iniciar(100n)
    C.confereNat("iniciar(100) tem 100 bolhas", totalDe(s), 100n)
    C.confereU32("foco inicial", focoDe(s), 0)
    C.confereBool("ativo inicial", ativoDe(s), True{})

def testeMovimento() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.passo(dois(), [Key{63235, True{}},
      Key{63235, True{}}, Key{63233, True{}}])
    C.confereNat("mover conserva o total", totalDe(s), 2n)
    C.confereU32("direita duas vezes", xPrimeira(s), 2)
    C.confereU32("baixo uma vez", yPrimeira(s), 1)
    C.confereU32("foco não muda ao mover", focoDe(s), 0)
    C.confereBool("segue ativo", ativoDe(s), True{})

def testeSoltaIgnorada() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.passo(dois(), [Key{63235, False{}}])
    C.confereU32("soltar tecla não move", xPrimeira(s), 0)
    C.confereBool("soltar tecla não sai", ativoDe(s), True{})

def testeClique() -> IO(Unit):
  do IO<Unit>:
    # (1,1) em células é (32,32) em pixels; a bolha 1 está por cima.
    +s : M.Mundo = M.passo(dois(),
      [Press{0, Tool.Mouse{}, 32.0, 32.0, 0, 0, True{}}])
    C.confereU32("clique pega a bolha de cima", focoDe(s), 1)
    C.confereNat("clique não muda bolhas", totalDe(s), 2n)
    C.confereBool("clique segue ativo", ativoDe(s), True{})

def testeCliqueVazioPreservaFoco() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.passo(dois(),
      [Press{0, Tool.Mouse{}, 32.0, 32.0, 0, 0, True{}}])
    +t : M.Mundo = M.passo(s,
      [Press{0, Tool.Mouse{}, 160.0, 160.0, 0, 0, True{}}])
    C.confereU32("clique no vazio preserva o foco", focoDe(t), 1)

def testeFoco() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.passo(dois(), [Key{32, True{}}])
    C.confereU32("espaço avança o foco", focoDe(s), 1)
    +t : M.Mundo = M.passo(M.passo(dois(), [Key{32, True{}}]),
      [Key{32, True{}}])
    C.confereU32("espaço volta ao início", focoDe(t), 0)
    C.confereNat("próxima conserva bolhas", totalDe(t), 2n)

def testeCanto() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.passo(noCanto(),
      [Key{63235, True{}}, Key{63233, True{}}])
    C.confereU32("direita não passa da largura", xPrimeira(s), 30)
    C.confereU32("baixo não passa da altura", yPrimeira(s), 22)
    +t : M.Mundo = M.passo(noCanto(),
      [Key{63234, True{}}, Key{63232, True{}}])
    C.confereU32("esquerda sai do canto", xPrimeira(t), 29)
    C.confereU32("cima sai do canto", yPrimeira(t), 21)

def testeSair() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.passo(dois(), [Key{27, True{}}])
    C.confereBool("Esc encerra", ativoDe(s), False{})
    +t : M.Mundo = M.passo(dois(), [Close{}])
    C.confereBool("Close encerra", ativoDe(t), False{})

def eventosDet() -> List<&2, Event>:
  [Key{63235, True{}}, Key{32, True{}}, Key{63233, True{}}]

def testeDeterminismo() -> IO(Unit):
  do IO<Unit>:
    +a : M.Mundo = M.passo(dois(), eventosDet())
    +b : M.Mundo = M.passo(dois(), eventosDet())
    C.confereNat("mesmos eventos, mesmo total", totalDe(a), totalDe(b))
    C.confereU32("mesmos eventos, mesmo foco", focoDe(a), focoDe(b))
    C.confereBool("mesmos eventos, mesma vida", ativoDe(a), ativoDe(b))

def main() -> IO(Unit):
  do IO<Unit>:
    testeInicial()
    testeMovimento()
    testeSoltaIgnorada()
    testeClique()
    testeCliqueVazioPreservaFoco()
    testeFoco()
    testeCanto()
    testeSair()
    testeDeterminismo()
