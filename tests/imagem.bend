import Base
import ./checagem.bend as C
import ../nucleo/mundo.bend as M
import ../nucleo/imagem.bend as I

def misturar(h: U32, v: U32) -> U32:
  U32.mul(U32.xor(h, v), 16777619)

def assinatura(img: Image, h: U32) -> U32:
  match img:
    case Pix{cor}:
      misturar(misturar(h, 1), cor)
    case Qua{tl, tr, bl, br}:
      +h1 = misturar(h, 2)
      +h2 = assinatura(tl, h1)
      +h3 = assinatura(tr, h2)
      +h4 = assinatura(bl, h3)
      assinatura(br, h4)

def temCor(img: Image, +alvo: U32) -> Bool:
  match img:
    case Pix{cor}:
      U32.is_eq(cor, alvo)
    case Qua{tl, tr, bl, br}:
      Bool.or(Bool.or(temCor(tl, alvo), temCor(tr, alvo)),
        Bool.or(temCor(bl, alvo), temCor(br, alvo)))

def ehPix(img: Image) -> Bool:
  match img:
    case Pix{cor}:
      True{}
    case Qua{tl, tr, bl, br}:
      False{}

def um(foco: U32) -> M.Mundo:
  M.Mundo{M.Bolha{0, 3, 5, 2, 2, 1193046} <> Nil{}, foco, True{}}

def testeDourada() -> IO(Unit):
  do IO<Unit>:
    # Imagem dourada: mundo de 100 bolhas, foco 0, células de 32 px. A
    # referência visual é docs/imagens/nativo.png.
    +s : M.Mundo = M.iniciar(100n)
    +fina : Image = I.imagemFina(s)
    +grossa : Image = I.imagemGrossa(s)
    C.confereNat("imagem dourada fina: nós", I.nos(fina), 561n)
    C.confereU32("imagem dourada fina: assinatura",
      assinatura(fina, 2166136261), 2460906087)
    C.confereNat("imagem dourada grossa: nós", I.nos(grossa), 561n)
    C.confereU32("imagem dourada grossa: assinatura",
      assinatura(grossa, 2166136261), 2460906087)
    +ps : List<&2, M.Pintura> = M.pinturas(s)
    +genFina : Image = I.imagemFinaDePinturas(ps)
    +genGrossa : Image = I.imagemGrossaDePinturas(ps)
    C.confereU32("imagem fina por pinturas: assinatura",
      assinatura(genFina, 2166136261), 2460906087)
    C.confereU32("imagem grossa por pinturas: assinatura",
      assinatura(genGrossa, 2166136261), 2460906087)

def testeVazia() -> IO(Unit):
  do IO<Unit>:
    +vazio : M.Mundo = M.Mundo{Nil{}, 0, True{}}
    C.confereBool("mundo vazio cabe num único Pix (fina)",
      ehPix(I.imagemFina(vazio)), True{})
    C.confereBool("mundo vazio cabe num único Pix (grossa)",
      ehPix(I.imagemGrossa(vazio)), True{})
    C.confereBool("lista vazia de pinturas cabe num único Pix",
      ehPix(I.imagemGrossaDePinturas(Nil{})), True{})

def testeCores() -> IO(Unit):
  do IO<Unit>:
    +normal : Image = I.imagem(um(1))
    C.confereBool("a bolha aparece com a cor original",
      temCor(normal, 1193046), True{})
    C.confereBool("o foco não aparece quando não há bolha focada",
      temCor(normal, M.COR_FOCO()), False{})
    +focada : Image = I.imagem(um(0))
    C.confereBool("a bolha focada fica branca",
      temCor(focada, M.COR_FOCO()), True{})
    C.confereBool("a cor original some quando a bolha é focada",
      temCor(focada, 1193046), False{})
    C.confereBool("a imagem grossa mantém a cor original",
      temCor(I.imagemGrossa(um(1)), 1193046), True{})
    C.confereBool("a imagem grossa mantém o foco",
      temCor(I.imagemGrossa(um(0)), M.COR_FOCO()), True{})

def main() -> IO(Unit):
  do IO<Unit>:
    testeDourada()
    testeVazia()
    testeCores()
