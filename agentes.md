<!-- doc: tipo=contrato autoridade=normativa estado=v0 -->

# agentes.md — como se programa a Il Engine em Bend 2

> Este é o `AGENTS.md` do projeto. Vale para qualquer agente (Claude, DeepSeek,
> Codex, Cursor) e para qualquer pessoa. `CLAUDE.md` aponta para cá.
>
> Escrito seguindo o site [bend-lang.com](https://bend-lang.com), o exemplo do
> [`agentes.md` do Il v3](https://github.com/IltSorriso/Il/blob/bend2-reescrita/agentes.md)
> e o que a primeira sessão da engine aprendeu.

---

## 0. O bloco canônico (o site manda colar exatamente isto)

```
When using Bend:
- run `bend guide` to learn it
- use `LAWS.bend` to keep important rules
- run `bend PROOF.bend` before committing
- parallelize the code whenever possible
```

Em português:

```
Ao usar Bend:
- rode `bend guide` para aprender a linguagem
- use `LAWS.bend` para guardar as regras importantes
- rode `bend PROOF.bend` antes de commitar
- paralelize o código sempre que possível
```

O resto deste arquivo **expande** essas quatro linhas para a Il Engine. Nenhuma
delas é decorativa.

---

## 1. Antes da primeira linha de código

A linguagem é nova e não perdoa suposições. **Rode `bend guide`.** Depois leia,
nesta ordem:

| Arquivo | Por quê |
|---|---|
| [`LEIAME.md`](LEIAME.md) | o contrato da engine e o caminho de construção |
| [`docs/BEND-NA-PRATICA.md`](docs/BEND-NA-PRATICA.md) | os idiomas que o Bend exigiu — **economiza horas** |
| [`docs/DESEMPENHO.md`](docs/DESEMPENHO.md) | o que se mede, o orçamento e o que já foi re-medido |

O terceiro não é opcional. Sem ele, o agente redescobre os mesmos erros e
recomeça a medir o que já tinha número.

O repositório modelo do Il v3 é a referência de disciplina:
<https://github.com/IltSorriso/Il>, branch `bend2-reescrita`. Ele não é uma
dependência da engine.

---

## 2. Lei antes de código

O fluxo é o de **desenvolvimento guiado por leis**, e os papéis são fixos:

| Arquivo | Quem escreve | Papel |
|---|---|---|
| `LAWS.bend` | **humano** | afirma as regras que não podem quebrar |
| `PROOF.bend` | **IA** | prova cada lei com `def Laws.<nome>` |
| `nucleo/` | **IA** | a implementação pura |
| `tests/` | **IA** | testes em Bend, um por comportamento |
| `alvos/` | **IA** | janela, eventos e laço — sem prova, só teste e medição |

Regras duras:

1. `PROOF.bend` **precisa** importar `LAWS.bend` — o compilador recusa se não.
2. `law foo` é provada por `def Laws.foo`. Sem isso, a lei fica aberta e o
   portão imprime `SOME PROOFS FAIL`.
3. **A IA não edita `LAWS.bend`.** Se uma lei parece errada, o agente diz por
   quê e espera decisão humana.
4. Lei que não pode falhar é comentário. Toda lei nova precisa de um **mutante**
   que a mate antes de contar como cobertura — e o mutante entra em
   `tools/mutantes.sh`, que o portão roda.
5. Renderização, eventos e pixels **não têm prova**: têm teste integrado e
   medição. Não tente provar pixels.

Hoje, em `LAWS.bend`:

| Lei | Afirma |
|---|---|
| `mover_conserva` | mover a bolha focada não cria nem apaga bolhas |
| `passo_conserva` | qualquer sequência de eventos conserva o número de bolhas |
| `vetor_iniciar_cem` | (vetor) o mundo de teste começa com exatamente 100 bolhas |

As leis são do núcleo puro. O alvo nativo e o alvo WebView usam o **mesmo**
`passo`; o que muda é só a descrição pura da imagem.

---

## 3. Uma implementação só

**Não existe segunda implementação.** Nada de Python, nada de "referência
paralela para comparar". Duas implementações não se conferem por existirem.

O que substitui a segunda opinião:

1. **a lei** — o que se afirma está provado, não traduzido;
2. **o teste em Bend** — roda no mesmo lugar onde o código roda;
3. **a especificação** — escrita antes, revisada contra o código.

A casca JavaScript do WebView é **adaptador de hospedeiro**, não um segundo
motor: ela traduz teclado/ponteiro em eventos, chama o `passo` compilado do
Bend e obedece à descrição de Canvas que o Bend devolve. Texto, layout e
rolagem da página são do navegador. Nenhuma regra do mundo é reimplementada em
JavaScript.

O projeto do jogo, quando existir, é um **repositório separado** que importa a
engine. A engine não importa o jogo nem conhece tipos do domínio; o jogo não
copia renderização, loop ou casca da engine. A proposta de divisão e o
protocolo de pedidos estão em
[`docs/FRONTEIRA-ENGINE-JOGO.md`](docs/FRONTEIRA-ENGINE-JOGO.md), e
mudanças de interface entram em [`CHANGES.md`](CHANGES.md).

---

## 4. O portão

```bash
make testar      # testes em Bend: mundo, imagem, descrição e integração
make provar      # bend PROOF.bend            → ALL PROOFS CHECK
make verificar   # bend PROOF.bend --verdict  → kernel provado em Lean
make mutantes    # quebra o código de propósito: as leis têm de matar
make tudo        # testar + verificar + mutantes
```

**Nada é commitado com `SOME PROOFS FAIL`.** Nada é commitado com teste
vermelho. `--verdict` é exigido antes de commit que toque em `LAWS.bend`,
`PROOF.bend` ou `nucleo/`.

O `--verdict` exige `lean` no `PATH`:

```bash
echo 'export PATH="$HOME/.elan/bin:$PATH"' >> ~/.bashrc
```

O portão também exige um **clone limpo**:

```bash
git archive HEAD | tar -x -C /caminho/temporario
(cd /caminho/temporario && make tudo)
```

`git add -A` esconde arquivo ignorado; só o arquivo extraído do commit mostra o
que realmente foi versionado.

`make bench` é fora do portão: precisa de `Xvfb`, `firefox` e `python3`, e
serve para comparar antes/depois. Número de benchmark não substitui prova; os
dois convivem em `docs/DESEMPENHO.md`.

---

## 5. Versionamento

Não há remote. **Commite mesmo assim**, a cada bloco concluído:

- um commit por unidade coerente (casa, leis, núcleo, alvo nativo, WebView,
  desempenho);
- mensagem em português, com prefixo do módulo (`docs:`, `leis:`, `engine:`,
  `web:`, `testes:`, `bench:`), dizendo **o que mudou e por quê**;
- nada de `git add -A` cego: revise o que entra;
- artefatos gerados (`*.olean`, `build/`, `out/`) ficam no `.gitignore`.

O histórico é o diário do projeto. Sem remote, ele é a única memória.

---

## 6. Escrever código Bend neste projeto

### 6.1 Os idiomas (detalhe em `docs/BEND-NA-PRATICA.md`)

| Regra | Consequência prática |
|---|---|
| `match` não inspeciona valor computado | o valor vira **parâmetro** de um `passo` que casa nele |
| recursão mútua é proibida | **máquina de estado**: passo puro devolve o próximo estado |
| laço com estado reconstruído não termina | **combustível**: `Nat` decrescente na 1ª posição |
| `+x` exige `Data` | `List<Char>` é afim; `List<&2, Char>` é `Data` |
| `+` vai no **pattern** | `case Con{+h, t}:` quando `h` é usado duas vezes |
| defs são checados em ordem | a folha da cadeia vem primeiro; a entrada, por último |
| `do` exige tipo | binding `x : T <- acao`; let `x : T = valor` |
| recursão funda estoura a pilha | evite construir strings/listas gigantes recursivamente |

### 6.2 Paralelize

Esta é a recomendação que o Taelin mais repete. Duas condições: as chamadas
precisam ser **independentes** (em Bend, sempre, porque é puro) e **balanceadas**
(sua responsabilidade — o escalonador é fork-join binário).

```python
tl tr bl br = desenhar(...) desenhar(...) desenhar(...) desenhar(...)
```

O desenho da quadtree em quatro quadrantes é naturalmente paralelo. Mas
**paralelismo não é de graça**: meça antes de adotar. Fatos medidos no
turboblake: 4 threads = 1,75×. `Array.fork` é `@unsafe` e, se for usado, mora
num módulo separado do núcleo puro (como o turboblake faz); `IO.fork` é do
laço, não do estado. No alvo JS, "paralelismo" é do navegador: **não conte com
threads**.

### 6.3 Anote tudo

Bend quase não infere. Operador sem anotação é erro desde 2.0.16:
`(a + b : Nat)`. Na dúvida, anote. Nos `do` blocks, todo binding tem tipo.

### 6.4 Não invente termo jurídico

O projeto **aponta** para catálogos reais (Creative Commons, SPDX). Nunca
redigir licença, nunca parafrasear termo legal.

---

## 7. Fatos do projeto que o agente precisa saber

| Fato | Por quê |
|---|---|
| A bolha é um **registro tipado** com campos | o texto canônico `chave: valor` é armazenamento/transporte, nunca execução |
| O endereço é **`blake3:<64 hex>`** dos bytes | decisão herdada do Il; endereço é build/carga, não laço |
| O carregamento compila texto em estrutura; **o laço não parseia texto** | parse por quadro é caro e desnecessário |
| Estado, passo, imagem e descrição são **puros** | testáveis sem janela; só janela e eventos são impuros |
| `Image = Pix{cor} | Qua{tl,tr,bl,br}` | quadtree de pixels; **não tem fonte**, texto nativo está adiado |
| Célula nativa de 32 px, grade 32 × 24 | 100 bolhas em blocos 2×2 exclusivos; o render para em regiões uniformes (561 nós no mundo inicial) |
| O alvo WebView usa `<canvas>` + DOM | texto, layout e rolagem são grátis; JS não decide regra |
| `bend x.bend -o x.js` é programa **Node/Bun**, não página | o módulo para navegador é `-o x.mjs` ou o bundle de `bend index.html -o dist` |
| O módulo de navegador versionado é `web/engine.js` | gerado de `alvos/web.bend`; runtime do Bend é Apache-2.0, ver `TERCEIROS.md` |
| Orçamento nativo: **16 ms/quadro a 1024×768** | máquina de 4 threads lógicos sem GPU; medir antes de otimizar |
| Compilar importando 15 mil linhas custa 32–47 s | mantenha o projeto leve e importe só o necessário |
| Teste é `(estado, eventos) → estado` | imagem dourada só no nativo, quando precisar |

### Primeira sessão (escopo que não se negocia)

- `passo` puro + mundo de teste com 100 retângulos coloridos movidos por
  eventos;
- alvo nativo: janela X11 abre, desenha `Image`, recebe eventos;
- alvo WebView: `index.html` mínimo que importa o módulo gerado e desenha o
  MESMO estado em Canvas;
- teste integrado de eventos → estado final e imagem dourada no nativo;
- medições dos dois alvos em `docs/DESEMPENHO.md`;
- `LAWS.bend` + `PROOF.bend` com leis do núcleo e mutantes.

**Não faça:** jogo; rede; física; provar render; backend Android nativo
(JNI/EGL); fonte bitmap na primeira sessão.

---

## 8. Contrato do agente (resumo executável)

Antes de dizer "pronto", o agente confirma:

1. rodei `bend guide` e li `docs/BEND-NA-PRATICA.md`;
2. não toquei em `LAWS.bend` (se a lei é do humano) e não escondi lacuna;
3. toda lei tem prova em `PROOF.bend` e um mutante em `tools/mutantes.sh`;
4. `make tudo` está verde (testes + provas + kernel + mutantes);
5. medi os dois alvos e registrei caso, tempo, memória e o que mudou em
   `docs/DESEMPENHO.md`;
6. `git archive HEAD` num diretório temporário passou o portão;
7. o commit tem mensagem em português dizendo o **porquê**, não só o quê.

---

## 9. Referências

- Site: <https://bend-lang.com>
- Guia: `bend guide` · [GUIDE.md](https://github.com/bendlang/bend/blob/main/guide/GUIDE.md)
- Repositório: <https://github.com/bendlang/bend>
- Hub de pacotes: <https://hub.bend-lang.com>
- Projeto modelo: <https://github.com/IltSorriso/Il>, branch `bend2-reescrita`
- Exemplo de leis: <https://github.com/Giulio2002/bend-sha256>
- Discord: <https://discord.bend-lang.com>

Bend é jovem: espere bugs e [reporte](https://github.com/bendlang/bend/issues).
