import Base

# ===========================================================================
# checagem.bend — o testador mínimo, em Bend.
#
# Não há framework. Cada chamada vira uma linha legível e a primeira falha
# encerra o processo com código 1, para o `make testar` não passar por cima
# de um teste vermelho.
# ===========================================================================

def confereOk(
  ok: Bool, +nome: String, +obtido: String, +esperado: String
) -> IO(Unit):
  match ok:
    case True{}:
      IO.print("ok    " ++ nome ++ " = " ++ obtido)
    case False{}:
      IO.die(Unit, 1, "FALHA " ++ nome ++ ": esperado " ++ esperado
        ++ ", obtido " ++ obtido)

def confereTexto(+nome: String, +obtido: String, +esperado: String) -> IO(Unit):
  confereOk(String.eq(obtido, esperado), nome, obtido, esperado)

def confereNat(nome: String, obtido: Nat, esperado: Nat) -> IO(Unit):
  confereTexto(nome, Nat.show(obtido), Nat.show(esperado))

def confereU32(nome: String, obtido: U32, esperado: U32) -> IO(Unit):
  confereTexto(nome, U32.show(obtido), U32.show(esperado))

def confereBool(nome: String, obtido: Bool, esperado: Bool) -> IO(Unit):
  confereTexto(nome, Bool.show(obtido), Bool.show(esperado))
