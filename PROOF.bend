import Base
import ./LAWS.bend as Laws
import ./nucleo/mundo.bend as M

# ===========================================================================
# PROOF.bend — as provas das leis de LAWS.bend.
#
# QUEM ESCREVE É A IA, junto com o código. `law foo` é provada por
# `def Laws.foo`. Bend não tem táticas: proposição é tipo, prova é `def`.
#   {==}    reflexividade (os dois lados computam ao mesmo termo)
#   %e : P  reescreve com e : {a == b : T}; `_` marca o lado substituído
# ===========================================================================

# PROVA da LEI 1 — indução em bs. A cabeça nova é sempre uma bolha; só o
# tamanho da cauda importa, e a hipótese de indução é a chamada recursiva.
def Laws.mover_conserva(cmd, foco, bs):
  match bs:
    case Nil{}:
      {==}
    case Con{h, t}:
      %Laws.mover_conserva(cmd, foco, t) :
        {Nat.add(1n, M.tam(M.moverLista(cmd, foco, t)))
          == Nat.add(1n, _) : Nat}
      {==}

# LEMMA — qualquer comando preserva o total.
def aplicar_conserva(
  +m: M.Mundo, cmd: M.Comando
) -> {M.total(M.aplicar(m, cmd)) == M.total(m) : Nat}:
  match m:
    case M.Mundo{+bolhas, +foco, +ativo}:
      match cmd:
        case M.Cima{}:
          Laws.mover_conserva(M.Cima{}, foco, bolhas)
        case M.Baixo{}:
          Laws.mover_conserva(M.Baixo{}, foco, bolhas)
        case M.Esquerda{}:
          Laws.mover_conserva(M.Esquerda{}, foco, bolhas)
        case M.Direita{}:
          Laws.mover_conserva(M.Direita{}, foco, bolhas)
        case M.Proxima{}:
          {==}
        case M.Sair{}:
          {==}
        case M.Nada{}:
          {==}

# LEMMA — o clique (via cliqueOk) preserva o total.
def cliqueOk_conserva(
  ok: Bool, +m: M.Mundo, cx: U32, cy: U32
) -> {M.total(M.cliqueOk(ok, m, cx, cy)) == M.total(m) : Nat}:
  match ok:
    case True{}:
      match m:
        case M.Mundo{bolhas, foco, ativo}:
          {==}
    case False{}:
      {==}

def clique_conserva(
  +m: M.Mundo, x: U32, y: U32, botao: U32, down: Bool
) -> {M.total(M.clique(m, x, y, botao, down)) == M.total(m) : Nat}:
  cliqueOk_conserva(Bool.and(U32.is_eq(botao, 0), down), m,
    U32.div(x, M.CELULA_PX()), U32.div(y, M.CELULA_PX()))

def tecla_conserva(
  +m: M.Mundo, code: U32, down: Bool
) -> {M.total(M.tecla(m, code, down)) == M.total(m) : Nat}:
  aplicar_conserva(m, M.comandoTecla(down, code))

# LEMMA — cada evento preserva o total.
def passoEvento_conserva(
  +m: M.Mundo, e: Event
) -> {M.total(M.passoEvento(m, e)) == M.total(m) : Nat}:
  match e:
    case Key{code, down}:
      tecla_conserva(m, code, down)
    case Press{_, _, x, y, _, button, down}:
      clique_conserva(m, F32.to_u32(x), F32.to_u32(y), button, down)
    case Close{}:
      aplicar_conserva(m, M.Sair{})
    case Text{_}:
      {==}
    case Move{_, _, _, _, _}:
      {==}
    case Leave{_}:
      {==}
    case Lost{_}:
      {==}
    case Look{_, _}:
      {==}
    case Scroll{_, _, _, _}:
      {==}
    case Focus{_}:
      {==}

# LEMMA — a sequência inteira preserva o total.
def passoEventos_conserva(
  es: List<&2, Event>, +m: M.Mundo
) -> {M.total(M.passoEventos(es, m)) == M.total(m) : Nat}:
  match es:
    case Nil{}:
      {==}
    case Con{+e, rest}:
      Equal.trans(Nat,
        M.total(M.passoEventos(rest, M.passoEvento(m, e))),
        M.total(M.passoEvento(m, e)),
        M.total(m),
        passoEventos_conserva(rest, M.passoEvento(m, e)),
        passoEvento_conserva(m, e))

# PROVA da LEI 2 — o passo é o laço de eventos; a sessão conserva o total.
def Laws.passo_conserva(m, es):
  passoEventos_conserva(es, m)

# PROVA do VETOR 3 — o mundo de 100 bolhas computa até 100.
def Laws.vetor_iniciar_cem():
  {==}
