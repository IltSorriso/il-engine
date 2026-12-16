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

Na engine: o `tick` nativo não faz `match` no resultado de `M.passo`; ele
entrega o resultado a `tickCom`, que casa no campo `ativo` de um **parâmetro**.
No núcleo, `comandoTecla(down, code)` casa em `down` e depois em `code`, ambos
parâmetros.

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

O `passo` da engine recebe `List<&2, Event>`, não `List<Event>`. A janela
entrega uma lista afim por quadro; `eventosDados` a converte numa lista cujos
elementos podem ser reusados. O motivo aparece na prova de `passo_conserva`:
a indução precisa do evento da cabeça tanto para produzir o próximo estado
quanto para usar a hipótese de que **um** evento conserva o total. No laço
não há parse nem cópia das bolhas: só a lista curta de eventos daquele quadro.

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

### 6.1 O argumento que diminui precisa vir antes

O checador lê os argumentos da chamada recursiva da esquerda para a direita:
os anteriores ao que diminui têm de ficar **iguais**. Por isso:

```python
def passo(m: Mundo, eventos: List<Event>) ...   # ERRO se chama passo(passoEvento(m, e), rest)
```

**Idioma:** o laço interno recebe a lista primeiro
(`passoEventos(eventos, m)`) e o `passo` público vira uma casca de uma linha.
O mesmo vale para `acharFoco`: `bs` é o primeiro parâmetro.

### 6.2 Campo não se acessa com ponto

```python
U32.is_eq(h.id, foco)     # ERRO: expected a defined name, observed h.id
```

**Idioma:** desestruture o registro antes. Se o valor veio de uma chamada e
precisa de `match`, passe-o como **parâmetro** de um helper (é o que
`tickCom`, `xPrimeira` e `pintura` fazem).

```python
def Bolha.moverSe(+foco: U32, +cmd: Comando, +b: Bolha) -> Bolha:
  match b:
    case Bolha{id, x, y, l, a, cor}:
      escolherBolha(U32.is_eq(id, foco), cmd, Bolha{id, x, y, l, a, cor})
```

### 6.3 A ordem dos `match` segue a ordem dos parâmetros

Erro real da engine:

```
- message : 'cmd' can't be matched in this position (it is matched after a
            local statement or after a match on a later binder ...)
```

`Bolha.mover(cmd, b)` desestruturava `b` (segundo parâmetro) e só então casava
`cmd` (primeiro). **Idioma:** case primeiro o parâmetro que vem antes, ou
separe em helpers (`Bolha.subir(b)`, `Bolha.descer(b)`, ...).

---

## 7. `do`-block e afinidade

```python
do IO<Unit>:
  texto = "..."          # ERRO: let em do exige tipo
  IO.print(texto ++ texto)   # e string é afim: não pode reusar
```

**Idioma:** `texto : String = ...` para o tipo; para reutilizar, `+texto : String = ...`
(o valor precisa ser `Data`), e nas chamadas com efeito `x : T <- acao`.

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

Não há framework. O que funciona no projeto é uma checagem que falha cedo:

```python
def confereOk(ok: Bool, +nome: String, +obtido: String, +esperado: String) -> IO(Unit):
  match ok:
    case True{}:
      IO.print("ok    " ++ nome ++ " = " ++ obtido)
    case False{}:
      IO.die(Unit, 1, "FALHA " ++ nome ++ ": esperado " ++ esperado ++ ", obtido " ++ obtido)

def confereTexto(+nome: String, +obtido: String, +esperado: String) -> IO(Unit):
  do IO<Unit>:
    confereOk(String.eq(obtido, esperado), nome, obtido, esperado)
```

Cada caso vira uma linha; o primeiro erro tem nome, esperado e obtido, e
encerra o processo com código 1 — então `make testar` não passa por cima de um
teste vermelho. É primitivo, mas é o que a linguagem oferece — e obriga o teste
a ser **legível**, que é o ponto.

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

Para o alvo web a engine usa a forma `.mjs`: `alvos/web.bend` (que importa o
núcleo) compila para um módulo ES; a casca HTML importa o módulo gerado. `tools/web/gerar.sh` compila para
`build/web/engine.mjs`, acrescenta um cabeçalho de duas linhas com origem e
licença, e copia o resultado para `web/engine.js` — importável pela extensão `.js`
que o navegador espera, não a saída de programa Node. O repositório versiona
esse artefato para o clone limpo abrir a página sem passo de build;
`make web` o regenera.

O `Window` do Bend **não existe no alvo JS**: `Window.open` devolve
`Fail{"no display"}` e `Window.frame` é identidade. Por isso o WebView tem
laço e pintura próprios na casca; o **estado e a descrição** continuam sendo
os mesmos do Bend compilado.
