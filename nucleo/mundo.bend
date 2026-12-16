import Base

# ===========================================================================
# mundo.bend — o núcleo puro da Il Engine.
#
# Uma bolha é um registro tipado. Aqui, a bolha de teste é um retângulo
# colorido; o mundo é uma lista de bolhas mais o foco e o sinal de vida.
#
# A unidade de espaço é a CÉLULA (32 px). As posições são inteiras porque a
# quadtree nativa para em blocos de 32 px e porque isso deixa o render nativo
# barato: toda borda de bolha cai numa fronteira de célula. A primeira medição
# com célula de 16 px gastava 9,5 ms só de imagem; o custo está em
# docs/DESEMPENHO.md.
#
# O laço NÃO parseia texto. O texto canônico do Il é armazenamento e
# transporte; o estado de execução é esta estrutura.
# ===========================================================================

def LARGURA_CEL() -> U32:
  32

def ALTURA_CEL() -> U32:
  24

def CELULA_PX() -> U32:
  32

def LARGURA_PX() -> U32:
  1024

def ALTURA_PX() -> U32:
  768

def COR_FUNDO() -> U32:
  922651

def COR_FOCO() -> U32:
  16777215

type Bolha is Data:
  Bolha{id: U32, x: U32, y: U32, l: U32, a: U32, cor: U32}

type Mundo is Data:
  Mundo{bolhas: List<&2, Bolha>, foco: U32, ativo: Bool}

type Comando is Data:
  Nada{}
  Cima{}
  Baixo{}
  Esquerda{}
  Direita{}
  Proxima{}
  Sair{}

# Uma pintura é a bolha já resolvida para a tela: retângulo em células e cor
# final (o foco troca a cor, não a geometria). Os dois alvos partem daqui.
type Pintura is Data:
  Pintura{x: U32, y: U32, l: U32, a: U32, cor: U32}

# ---------------------------------------------------------------------------
# Contagem
# ---------------------------------------------------------------------------

def tam(bs: List<&2, Bolha>) -> Nat:
  match bs:
    case Nil{}:
      0n
    case Con{h, t}:
      Nat.add(1n, tam(t))

def total(m: Mundo) -> Nat:
  match m:
    case Mundo{bolhas, foco, ativo}:
      tam(bolhas)

# ---------------------------------------------------------------------------
# Movimento
# ---------------------------------------------------------------------------

def subirSe(pode: Bool, +v: U32) -> U32:
  match pode:
    case True{}:
      U32.sub(v, 1)
    case False{}:
      v

def descerSe(pode: Bool, +v: U32) -> U32:
  match pode:
    case True{}:
      U32.add(v, 1)
    case False{}:
      v

def Bolha.subir(+b: Bolha) -> Bolha:
  Bolha{id, x, y, l, a, cor} = b
  Bolha{id, x, subirSe(U32.is_gt(y, 0), y), l, a, cor}

def Bolha.descer(+b: Bolha) -> Bolha:
  Bolha{id, x, y, l, a, cor} = b
  Bolha{id, x, descerSe(U32.is_lt(U32.add(y, a), ALTURA_CEL()), y), l, a,
    cor}

def Bolha.paraEsquerda(+b: Bolha) -> Bolha:
  Bolha{id, x, y, l, a, cor} = b
  Bolha{id, subirSe(U32.is_gt(x, 0), x), y, l, a, cor}

def Bolha.paraDireita(+b: Bolha) -> Bolha:
  Bolha{id, x, y, l, a, cor} = b
  Bolha{id, descerSe(U32.is_lt(U32.add(x, l), LARGURA_CEL()), x), y, l, a,
    cor}

def Bolha.mover(cmd: Comando, +b: Bolha) -> Bolha:
  match cmd:
    case Cima{}:
      Bolha.subir(b)
    case Baixo{}:
      Bolha.descer(b)
    case Esquerda{}:
      Bolha.paraEsquerda(b)
    case Direita{}:
      Bolha.paraDireita(b)
    case _:
      b

def escolherBolha(ativo: Bool, +cmd: Comando, +b: Bolha) -> Bolha:
  match ativo:
    case True{}:
      Bolha.mover(cmd, b)
    case False{}:
      b

def Bolha.moverSe(+foco: U32, +cmd: Comando, +b: Bolha) -> Bolha:
  match b:
    case Bolha{id, x, y, l, a, cor}:
      escolherBolha(U32.is_eq(id, foco), cmd, Bolha{id, x, y, l, a, cor})

def moverLista(
  +cmd: Comando, +foco: U32, bs: List<&2, Bolha>
) -> List<&2, Bolha>:
  match bs:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      Bolha.moverSe(foco, cmd, h) <> moverLista(cmd, foco, t)

def escolher(cond: Bool, a: U32, b: U32) -> U32:
  match cond:
    case True{}:
      a
    case False{}:
      b

def proximo(id: U32, total: U32) -> U32:
  +p = U32.add(id, 1)
  escolher(U32.is_lt(p, total), p, 0)

# ---------------------------------------------------------------------------
# A máquina de estado: aplicar um comando é o único lugar que muda o mundo.
# ---------------------------------------------------------------------------

def aplicar(m: Mundo, +cmd: Comando) -> Mundo:
  match m:
    case Mundo{+bolhas, +foco, +ativo}:
      match cmd:
        case Cima{}:
          Mundo{moverLista(Cima{}, foco, bolhas), foco, ativo}
        case Baixo{}:
          Mundo{moverLista(Baixo{}, foco, bolhas), foco, ativo}
        case Esquerda{}:
          Mundo{moverLista(Esquerda{}, foco, bolhas), foco, ativo}
        case Direita{}:
          Mundo{moverLista(Direita{}, foco, bolhas), foco, ativo}
        case Proxima{}:
          Mundo{bolhas, proximo(foco, U32.from_nat(tam(bolhas))), ativo}
        case Sair{}:
          Mundo{bolhas, foco, False{}}
        case Nada{}:
          Mundo{bolhas, foco, ativo}

# ---------------------------------------------------------------------------
# Eventos
# ---------------------------------------------------------------------------

def comandoTecla(down: Bool, code: U32) -> Comando:
  match down:
    case True{}:
      match code:
        case 63232:
          Cima{}
        case 119:
          Cima{}
        case 63233:
          Baixo{}
        case 115:
          Baixo{}
        case 63234:
          Esquerda{}
        case 97:
          Esquerda{}
        case 63235:
          Direita{}
        case 100:
          Direita{}
        case 32:
          Proxima{}
        case 9:
          Proxima{}
        case 25:
          Proxima{}
        case 27:
          Sair{}
        case _:
          Nada{}
    case False{}:
      Nada{}

def tecla(m: Mundo, code: U32, down: Bool) -> Mundo:
  aplicar(m, comandoTecla(down, code))

def Bolha.contem(+b: Bolha, +cx: U32, +cy: U32) -> Bool:
  Bolha{id, x, y, l, a, cor} = b
  +x1 = U32.add(x, l)
  +y1 = U32.add(y, a)
  Bool.and(
    Bool.and(U32.is_le(x, cx), U32.is_lt(cx, x1)),
    Bool.and(U32.is_le(y, cy), U32.is_lt(cy, y1)))

def escolherId(cond: Bool, a: U32, b: U32) -> U32:
  match cond:
    case True{}:
      a
    case False{}:
      b

def idDoHit(+b: Bolha, +cx: U32, +cy: U32, atual: U32) -> U32:
  Bolha{id, x, y, l, a, cor} = b
  escolherId(Bolha.contem(Bolha{id, x, y, l, a, cor}, cx, cy), id, atual)

def acharFoco(
  bs: List<&2, Bolha>, +cx: U32, +cy: U32, atual: U32
) -> U32:
  match bs:
    case Nil{}:
      atual
    case Con{h, t}:
      acharFoco(t, cx, cy, idDoHit(h, cx, cy, atual))

def cliqueOk(ok: Bool, m: Mundo, +cx: U32, +cy: U32) -> Mundo:
  match ok:
    case True{}:
      match m:
        case Mundo{+bolhas, foco, ativo}:
          Mundo{bolhas, acharFoco(bolhas, cx, cy, foco), ativo}
    case False{}:
      m

def clique(m: Mundo, x: U32, y: U32, botao: U32, down: Bool) -> Mundo:
  +ok = Bool.and(U32.is_eq(botao, 0), down)
  +cx = U32.div(x, CELULA_PX())
  +cy = U32.div(y, CELULA_PX())
  cliqueOk(ok, m, cx, cy)

def passoEvento(m: Mundo, e: Event) -> Mundo:
  match e:
    case Key{code, down}:
      tecla(m, code, down)
    case Press{_, _, x, y, _, button, down}:
      clique(m, F32.to_u32(x), F32.to_u32(y), button, down)
    case Close{}:
      aplicar(m, Sair{})
    case _:
      m

def passoEventos(eventos: List<&2, Event>, m: Mundo) -> Mundo:
  match eventos:
    case Nil{}:
      m
    case e <> rest:
      passoEventos(rest, passoEvento(m, e))

# O `passo` recebe eventos reutilizáveis: além de ser o mesmo valor para os
# dois alvos, isso deixa a indução da lei reutilizar o evento da cabeça. A
# janela entrega uma lista afim; a conversão é cópia só da lista, no máximo
# uma por quadro.
def eventosDados(eventos: List<Event>) -> List<&2, Event>:
  match eventos:
    case Nil{}:
      Nil{}
    case e <> rest:
      e <> eventosDados(rest)

def passo(m: Mundo, eventos: List<&2, Event>) -> Mundo:
  passoEventos(eventos, m)

# ---------------------------------------------------------------------------
# Mundo de teste
# ---------------------------------------------------------------------------

def Bolha.nova(+id: U32) -> Bolha:
  +l = U32.add(1, U32.mod(id, 2))
  +a = U32.add(1, U32.mod(U32.div(id, 2), 2))
  # Cada bolha ganha um bloco 2x2 exclusivo (192 blocos na grade 32x24).
  # O multiplicador 53 é coprimo de 192; para id < 100 os blocos não repetem.
  # Assim as 100 bolhas nascem visíveis, sem sobreposição, e a seleção por
  # clique nunca esconde uma bolha desde o primeiro quadro.
  +bloco = U32.mod(U32.add(U32.mul(id, 53), 35), 192)
  +coluna = U32.mod(bloco, 16)
  +linha = U32.div(bloco, 16)
  +ox = U32.mod(U32.div(id, 7), U32.sub(3, l))
  +oy = U32.mod(U32.div(id, 13), U32.sub(3, a))
  +x = U32.add(U32.mul(coluna, 2), ox)
  +y = U32.add(U32.mul(linha, 2), oy)
  +r = U32.add(80, U32.mod(U32.mul(id, 67), 144))
  +g = U32.add(80, U32.mod(U32.mul(id, 131), 144))
  +b = U32.add(80, U32.mod(U32.mul(id, 197), 144))
  +cor = U32.or(U32.or(U32.shln(r, 16n), U32.shln(g, 8n)), b)
  Bolha{id, x, y, l, a, cor}

def gerar(n: Nat, +id: U32) -> List<&2, Bolha>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      Bolha.nova(id) <> gerar(p, U32.add(id, 1))

def iniciar(n: Nat) -> Mundo:
  Mundo{gerar(n, 0), 0, True{}}

# ---------------------------------------------------------------------------
# A pintura: bolhas em ordem de camada, com o foco trocando a cor.
# ---------------------------------------------------------------------------

def corDaBolha(ativa: Bool, cor: U32) -> U32:
  match ativa:
    case True{}:
      COR_FOCO()
    case False{}:
      cor

def Bolha.pintura(foco: U32, +b: Bolha) -> Pintura:
  Bolha{id, x, y, l, a, cor} = b
  Pintura{x, y, l, a, corDaBolha(U32.is_eq(id, foco), cor)}

def pinturasLista(
  +foco: U32, bs: List<&2, Bolha>
) -> List<&2, Pintura>:
  match bs:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      Bolha.pintura(foco, h) <> pinturasLista(foco, t)

def pinturas(m: Mundo) -> List<&2, Pintura>:
  match m:
    case Mundo{bolhas, foco, _}:
      pinturasLista(foco, bolhas)
