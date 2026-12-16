<!-- doc: tipo=contrato autoridade=referencia estado=v0 -->

# BEND NA PRÁTICA — os idiomas que a engine exigiu

Registro dos obstáculos reais encontrados ao escrever o núcleo em Bend 2.0.40,
com a mensagem do compilador e o idioma que resolve. Sem isto, cada fase
redescobre os mesmos erros.

---

## 1. `match` não inspeciona valor computado

```python
match Char.is_eq(h, '\n'):     # ERRO
```

```
- message : a parameter or field scrutinee (a match cannot scrutinize a
            computed value: give it its own def)
```

**Idioma:** o valor calculado vira **parâmetro** de um `passo` que casa nele.

```python
def passoLinha(b: Bool, ...) -> Linhas:
  match b:
    case True{}: ...
```

Na engine: `Mundo.deveSair(events)` devolve `Bool`; o `tick` não faz
`match Mundo.deveSair(events):`. Ele chama `tickCom(deveSair, events, m)`, que
recebe o booleano já calculado como parâmetro.

---

## 2. Bend proíbe recursão mútua

`laco` chamando `passo`, e `passo` chamando `laco` de volta: recusado.

**Idioma:** **máquina de estado**. O `passo` é puro e devolve o **próximo
estado**; só o laço se chama a si mesmo.

```python
type Linhas is Data:
  L{cs: List<&2, Char>, atual: List<&2, Char>, acc: List<&2, List<&2, Char>>}

def passoLinha(...) -> Linhas: ...        # não chama lacoLinhas
def lacoLinhas(n: Nat, x: Linhas) -> ...: # casa no parâmetro, chama passo
```

Na engine: o laço é o `App.loop` da `Base`; `passo` nunca chama a janela.

---

## 3. Laço com estado reconstruído não termina para o checador

```
- expected : a call smaller than lacoLinhas(L{...})
- observed : lacoLinhas(passoLinha(...))
```

**Idioma:** **combustível**. Um `Nat` na primeira posição, decrescente.

```python
def lacoLinhas(n: Nat, x: Linhas) -> ...:
  match n:
    case 0n: ...        # fallback: combustível esgotado
    case 1n+p:
      match x:
        ...
        case Con{h, t}:
          lacoLinhas(p, passoLinha(...))   # `p` é menor: termina
```

O combustível é derivado da entrada (`String.length(s) + 1`), não um número
mágico. Combustível curto devolve resultado **errado em silêncio** — é o ponto
mais delicado deste idioma.

---

## 4. `+x` exige `Data`, e a forma curta de lista **não** é Data

```python
def f(+xs: List<Char>)      # ERRO
```

```
- expected : Data
- observed : Type
Note: +xs can be used many times, so its type must be Data.
```

`List<Char>` é `List<&1, Char>` — **afim**. A forma explícita `List<&2, Char>`
é `Data` e aceita `+`. Vale para `String` também (é `Data`).

**Regra prática:** marque `+` só onde o valor é usado duas vezes, e use
`List<&2, T>` nesses casos.

---

## 5. O `+` vai no **pattern**, não no parâmetro

```python
case Con{h, t}:
  passoLinha(Char.is_eq(h, '\n'), h, t, ...)   # ERRO: h usado 2x
```

```
- expected : h
- observed : h (consumed more than once)
```

**Idioma:** `case Con{+h, t}:`.

---

## 6. Ordem dos binders e ordem dos defs

- Num `match`, os scrutinees seguem a ordem dos **parâmetros**. Se `s` vem
  antes de `n`, é `s` que se casa primeiro — e o valor original se reconstrói
  com `h <> t`.
- Um `def` só chama o que está **acima** dele. Laços exigem os `passo`
  declarados antes.

---

## 7. `do`-block e afinidade

```python
do IO<Unit>:
  texto = "..."          # ERRO: let em do exige tipo
  IO.print(texto ++ texto)   # e string é afim: não pode reusar
```

**Idioma:** `texto : String = ...` para o tipo; e, para reutilizar, use uma
**definição de topo** (livre para reusar) em vez de `let`.

---

## 8. Recursão funda estoura a pilha

O Bend tem ~64 KiB de pilha. `String.from_list` é recursivo e listas longas
estouram. O mesmo vale para construir uma string com `++` em laço profundo.

**Idiomas:** não materialize a quadtree inteira como string; use `Array` ou
percorra em profundidade; mantenha os testes e as descrições em estruturas
pequenas.

---

## 9. O que não existe (e não vale a pena contornar)

| Ausência | Contorno usado |
|---|---|
| `if`/`else` | máquina de estado (§1) |
| framework de teste | `veredito(b)` + uma linha por caso |
| `splitOn` em String | varredura de `List<Char>` |
| igualdade de valores com `==` | `String.eq`, `Char.is_eq` (operador é só de tipo) |
| operador sem anotação | `(a + b : Nat)` — obrigatório desde 2.0.16 |
| `bend x.bend -o x.html` | não existe: gera ELF; use `.mjs` ou bundle de página |

---

## 10. Como testar em Bend

Não há framework. O que funciona:

```python
def veredito(b: Bool) -> String:
  match b:
    case True{}:  "ok   "
    case False{}: "FALHA"

def confere(nome: String, +obtido: String, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperado)) ++ " " ++ nome ++ " = " ++ obtido)
```

Cada caso vira uma linha; erro aparece com nome e valor. É primitivo, mas é o
que a linguagem oferece — e obriga o teste a ser **legível**, que é o ponto.

```bash
bend tests/mundo.bend
```

---

## 11. Alvos: nativo, `.mjs` e WebView

Fatos verificados no Bend 2.0.40 desta máquina:

- `bend alvos/nativo.bend -o out/nativo/il-engine` gera binário ELF que usa
  X11 no Linux (`libx11-dev` e `libasound2-dev` para áudio).
- `bend alvos/web.bend -o out/web/engine.mjs` gera um módulo ES com as defs
  puras. É importável por navegador.
- `bend alvos/web.bend -o out/web/engine.js` é um **programa Node/Bun**, com
  `process.argv`, `process.exit` e `bun:ffi`. Não é página.
- `bend web/index.html -o out/web` usa o empacotador oficial (Bun embutido no
  compilador) e aceita `import ... from "../alvos/web.bend"` na página.

A engine usa a primeira forma: o núcleo e o alvo web compilam para `.mjs`; a
casca HTML importa o módulo gerado. O arquivo de saída é copiado para
`engine.js` na distribuição web porque navegadores importam módulos pela
extensão do `.js` — o conteúdo é o módulo gerado pelo Bend, não a saída de
programa Node.

O `Window` do Bend **não existe no alvo JS**: `Window.open` devolve
`Fail{"no display"}` e `Window.frame` é identidade. Por isso o WebView tem
laço e pintura próprios na casca; o **estado e a descrição** continuam sendo
os mesmos do Bend compilado.
