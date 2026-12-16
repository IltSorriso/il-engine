import Base
import ./mundo.bend as M

# ===========================================================================
# imagem.bend — o render do alvo nativo.
#
# A imagem é uma quadtree de células de 32 px: 32 × 32 células (1024 × 1024),
# recortada pela janela de 1024 × 768. A parada antecipada é segura porque
# toda pintura é alinhada à célula: uma região só é subdividida quando alguma
# borda de bolha corta o seu interior.
#
# A mesma lista de Pinturas alimenta o alvo WebView (nucleo/descricao.bend).
#
# Há dois modos de paralelismo, com a MESMA imagem de saída:
#   imagemFina   — paraleliza os quatro quadrantes em todo nó Qua;
#   imagemGrossa — paraleliza só os quatro quadrantes da raiz.
# A granularidade grossa foi medida com menos CPU por quadro no mundo de teste.
# O modo padrão de `imagem` continua sendo o fino até a medição do cenário
# maior do projeto do jogo decidir. Ver CHANGES.md e docs/DESEMPENHO.md.
# ===========================================================================

def Pintura.segura(
  +p: M.Pintura, +x0: U32, +y0: U32, +s: U32
) -> Bool:
  # A pintura não corta o quadrado? Ou o quadrado está inteiro dentro dela,
  # ou ela está inteira fora. Qualquer outro caso exige subdividir.
  M.Pintura{+px, +py, +l, +a, cor} = p
  +x1 = U32.add(x0, s)
  +y1 = U32.add(y0, s)
  +px2 = U32.add(px, l)
  +py2 = U32.add(py, a)
  +fora = Bool.or(
    Bool.or(U32.is_le(px2, x0), U32.is_le(x1, px)),
    Bool.or(U32.is_le(py2, y0), U32.is_le(y1, py)))
  +dentro = Bool.and(
    Bool.and(U32.is_le(px, x0), U32.is_le(x1, px2)),
    Bool.and(U32.is_le(py, y0), U32.is_le(y1, py2)))
  Bool.or(fora, dentro)

def plano(
  +ps: List<&2, M.Pintura>, +x0: U32, +y0: U32, +s: U32
) -> Bool:
  match ps:
    case Nil{}:
      True{}
    case Con{p, t}:
      Bool.and(Pintura.segura(p, x0, y0, s), plano(t, x0, y0, s))

def escolherCor(cond: Bool, a: U32, b: U32) -> U32:
  match cond:
    case True{}:
      a
    case False{}:
      b

def Pintura.sobre(
  p: M.Pintura, +x: U32, +y: U32, atual: U32
) -> U32:
  M.Pintura{+px, +py, +l, +a, cor} = p
  +x1 = U32.add(px, l)
  +y1 = U32.add(py, a)
  +em = Bool.and(
    Bool.and(U32.is_le(px, x), U32.is_lt(x, x1)),
    Bool.and(U32.is_le(py, y), U32.is_lt(y, y1)))
  escolherCor(em, cor, atual)

def corEm(
  ps: List<&2, M.Pintura>, +x: U32, +y: U32, atual: U32
) -> U32:
  match ps:
    case Nil{}:
      atual
    case Con{p, t}:
      corEm(t, x, y, Pintura.sobre(p, x, y, atual))

def desenhar(
  +d: Nat, planoFeito: Bool, +x0: U32, +y0: U32,
  +ps: List<&2, M.Pintura>
) -> Image:
  match d:
    case 0n:
      Pix{corEm(ps, x0, y0, M.COR_FUNDO())}
    case 1n+e:
      match planoFeito:
        case True{}:
          Pix{corEm(ps, x0, y0, M.COR_FUNDO())}
        case False{}:
          +h = U32.shln(1, e)
          +x1 = U32.add(x0, h)
          +y1 = U32.add(y0, h)
          tl tr bl br = desenhar(e, plano(ps, x0, y0, h), x0, y0, ps)
            desenhar(e, plano(ps, x1, y0, h), x1, y0, ps)
            desenhar(e, plano(ps, x0, y1, h), x0, y1, ps)
            desenhar(e, plano(ps, x1, y1, h), x1, y1, ps)
          Qua{tl, tr, bl, br}

def desenharGrosso(
  +d: Nat, planoFeito: Bool, +x0: U32, +y0: U32,
  +ps: List<&2, M.Pintura>
) -> Image:
  # A mesma descida da quadtree, mas sem chamadas paralelas nos filhos.
  match d:
    case 0n:
      Pix{corEm(ps, x0, y0, M.COR_FUNDO())}
    case 1n+e:
      match planoFeito:
        case True{}:
          Pix{corEm(ps, x0, y0, M.COR_FUNDO())}
        case False{}:
          +h = U32.shln(1, e)
          +x1 = U32.add(x0, h)
          +y1 = U32.add(y0, h)
          +tl = desenharGrosso(e, plano(ps, x0, y0, h), x0, y0, ps)
          +tr = desenharGrosso(e, plano(ps, x1, y0, h), x1, y0, ps)
          +bl = desenharGrosso(e, plano(ps, x0, y1, h), x0, y1, ps)
          +br = desenharGrosso(e, plano(ps, x1, y1, h), x1, y1, ps)
          Qua{tl, tr, bl, br}

def raizGrossa(planoFeito: Bool, +ps: List<&2, M.Pintura>) -> Image:
  match planoFeito:
    case True{}:
      Pix{corEm(ps, 0, 0, M.COR_FUNDO())}
    case False{}:
      +h = U32.shrn(M.LARGURA_CEL(), 1n)
      +x1 = U32.add(0, h)
      +y1 = U32.add(0, h)
      tl tr bl br = desenharGrosso(4n, plano(ps, 0, 0, h), 0, 0, ps)
        desenharGrosso(4n, plano(ps, x1, 0, h), x1, 0, ps)
        desenharGrosso(4n, plano(ps, 0, y1, h), 0, y1, ps)
        desenharGrosso(4n, plano(ps, x1, y1, h), x1, y1, ps)
      Qua{tl, tr, bl, br}

def imagemFinaDePinturas(+ps: List<&2, M.Pintura>) -> Image:
  desenhar(5n, plano(ps, 0, 0, M.LARGURA_CEL()), 0, 0, ps)

def imagemGrossaDePinturas(+ps: List<&2, M.Pintura>) -> Image:
  raizGrossa(plano(ps, 0, 0, M.LARGURA_CEL()), ps)

def imagemFina(m: M.Mundo) -> Image:
  imagemFinaDePinturas(M.pinturas(m))

def imagemGrossa(m: M.Mundo) -> Image:
  imagemGrossaDePinturas(M.pinturas(m))

def imagem(m: M.Mundo) -> Image:
  imagemFina(m)

def nos(img: Image) -> Nat:
  match img:
    case Pix{c}:
      1n
    case Qua{tl, tr, bl, br}:
      Nat.add(1n, Nat.add(Nat.add(nos(tl), nos(tr)),
        Nat.add(nos(bl), nos(br))))
