import Base
import ./checagem.bend as C
import ../nucleo/mundo.bend as M
import ../nucleo/descricao.bend as D

def larguraDe(d: D.Descricao) -> U32:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  largura

def alturaDe(d: D.Descricao) -> U32:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  altura

def fundoDe(d: D.Descricao) -> U32:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  fundo

def totalDe(d: D.Descricao) -> Nat:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  total

def focoDe(d: D.Descricao) -> U32:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  foco

def ativoDe(d: D.Descricao) -> Bool:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  ativo

def tamRet(rs: List<&2, D.Retangulo>) -> Nat:
  match rs:
    case Nil{}:
      0n
    case Con{h, t}:
      Nat.add(1n, tamRet(t))

def nRetangulos(d: D.Descricao) -> Nat:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  tamRet(retangulos)

def primeiraX(d: D.Descricao) -> U32:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  match retangulos:
    case Nil{}:
      0
    case Con{h, t}:
      match h:
        case D.Retangulo{x, y, l, a, cor}:
          x

def primeiraCor(d: D.Descricao) -> U32:
  D.Descricao{largura, altura, fundo, retangulos, total, foco, ativo} = d
  match retangulos:
    case Nil{}:
      0
    case Con{h, t}:
      match h:
        case D.Retangulo{x, y, l, a, cor}:
          cor

def testePinturas() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.iniciar(100n)
    +ps : List<&2, M.Pintura> = M.pinturas(s)
    +d : D.Descricao = D.descreverDePinturas(ps, 100n, 0, True{})
    C.confereNat("descrição direta de pinturas: total", totalDe(d), 100n)
    C.confereNat("descrição direta de pinturas: retângulos", nRetangulos(d),
      100n)
    C.confereU32("descrição direta de pinturas: primeiro x", primeiraX(d), 192)
    C.confereU32("descrição direta de pinturas: foco branco",
      primeiraCor(d), 16777215)

def main() -> IO(Unit):
  do IO<Unit>:
    +s : M.Mundo = M.iniciar(100n)
    +d : D.Descricao = D.descrever(s)
    C.confereU32("largura da descrição", larguraDe(d), 1024)
    C.confereU32("altura da descrição", alturaDe(d), 768)
    C.confereU32("fundo da descrição", fundoDe(d), 922651)
    C.confereNat("total da descrição", totalDe(d), 100n)
    C.confereNat("uma bolha, um retângulo", nRetangulos(d), 100n)
    C.confereU32("primeira bolha em x de pixel", primeiraX(d), 192)
    C.confereU32("primeira bolha focada é branca", primeiraCor(d),
      16777215)

    +s2 : M.Mundo = M.passo(s, [Key{63235, True{}}])
    +d2 : D.Descricao = D.descrever(s2)
    C.confereU32("mover move o retângulo da descrição", primeiraX(d2), 224)
    C.confereNat("mover não cria retângulos", nRetangulos(d2), 100n)

    +s3 : M.Mundo = M.passo(s, [Key{32, True{}}])
    +d3 : D.Descricao = D.descrever(s3)
    C.confereU32("o foco vai para a bolha seguinte", focoDe(d3), 1)
    C.confereU32("a primeira bolha volta à cor original", primeiraCor(d3),
      5263440)

    +s4 : M.Mundo = M.passo(s, [Key{27, True{}}])
    +d4 : D.Descricao = D.descrever(s4)
    C.confereBool("a descrição carrega o sinal de vida", ativoDe(d4), False{})
    testePinturas()
