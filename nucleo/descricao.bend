import Base
import ./mundo.bend as M

# ===========================================================================
# descricao.bend — o render do alvo WebView.
#
# Em vez de pixels, o Bend devolve uma descrição tipada: o fundo, a lista de
# retângulos (já em pixels) e os números que o HUD mostra. O DOM/Canvas da
# casca só obedece. Texto, layout e rolagem são do navegador.
# ===========================================================================

type Retangulo is Data:
  Retangulo{x: U32, y: U32, l: U32, a: U32, cor: U32}

type Descricao is Data:
  Descricao{
    largura: U32,
    altura: U32,
    fundo: U32,
    retangulos: List<&2, Retangulo>,
    total: Nat,
    foco: U32,
    ativo: Bool
  }

def Retangulo.dePintura(p: M.Pintura) -> Retangulo:
  M.Pintura{x, y, l, a, cor} = p
  +k = M.CELULA_PX()
  Retangulo{U32.mul(x, k), U32.mul(y, k), U32.mul(l, k), U32.mul(a, k), cor}

def retangulos(ps: List<&2, M.Pintura>) -> List<&2, Retangulo>:
  match ps:
    case Nil{}:
      Nil{}
    case Con{p, t}:
      Retangulo.dePintura(p) <> retangulos(t)

def descreverDePinturas(
  ps: List<&2, M.Pintura>, +total: Nat, +foco: U32, +ativo: Bool
) -> Descricao:
  Descricao{M.LARGURA_PX(), M.ALTURA_PX(), M.COR_FUNDO(), retangulos(ps),
    total, foco, ativo}

def descrever(m: M.Mundo) -> Descricao:
  M.Mundo{+bolhas, +foco, ativo} = m
  +ps = M.pinturasLista(foco, bolhas)
  descreverDePinturas(ps, M.tam(bolhas), foco, ativo)
