# Il Engine

Runtime de bancada para **mundos feitos de bolhas**, escrito em **Bend 2**
(2.0.40), com dois alvos de exibição que partilham o mesmo estado puro:

- **nativo Linux**, numa janela X11 do Bend (`App`/`Image`);
- **WebView**, numa página HTML com Canvas + DOM, pensada para navegador e
  WebView Android.

Uma bolha é um **registro tipado com campos**. O texto canônico `chave: valor`
do Il continua sendo o formato de armazenamento e transporte — e o endereço
continua sendo `blake3:<64 hex>` dos bytes —, mas **não é o formato de
execução**. O carregamento compila para estrutura; o laço não parseia texto.

```
estado ──passo(estado, eventos)──▶ estado'
   │                                  │
   └── render(estado) ────────┬───────┘
                              │
              nativo: Image (Pix | Qua)
              WebView: Descrição de Canvas + DOM
```

`passo` e `render` são puros. Só a janela/navegador e os eventos são impuros.

## A casa

- [`agentes.md`](agentes.md) — contrato canônico de boas práticas (o
  `AGENTS.md` do projeto); [`CLAUDE.md`](CLAUDE.md) aponta para ele.
- [`LAWS.bend`](LAWS.bend) e [`PROOF.bend`](PROOF.bend) — o portão de leis.
- [`docs/BEND-NA-PRATICA.md`](docs/BEND-NA-PRATICA.md) — os idiomas do Bend e
  as armadilhas que custaram tempo.
- [`docs/DESEMPENHO.md`](docs/DESEMPENHO.md) — orçamento, método e medições.
- [`tools/mutantes.sh`](tools/mutantes.sh) — cada lei tem um mutante.
- [`LICENSE`](LICENSE) — AGPL-3.0. [`TERCEIROS.md`](TERCEIROS.md) — origem e
  licença de tudo que não é nosso.

## Construir e usar

```bash
make help          # alvos disponíveis
make testar        # testes puros e integrados em Bend
make provar        # bend PROOF.bend
make verificar     # bend PROOF.bend --verdict (kernel em Lean)
make mutantes      # quebra o código de propósito; as leis têm de matar
make bench         # mede nativo e WebView
make tudo          # testar + verificar + mutantes
make nativo        # out/nativo/il-engine
make web           # out/web/index.html + módulo JS
```

O nativo precisa de um display X11:

```bash
./out/nativo/il-engine
```

A página web e sua casca:

```bash
make web
python3 -m http.server -d out/web 8000
# abra http://127.0.0.1:8000/
```

## Controles

| Gesto | Efeito |
|---|---|
| setas ou W/A/S/D | move a bolha selecionada em uma célula |
| clique / ponteiro | seleciona a bolha mais acima sob o ponto |
| espaço ou Tab | passa para a próxima bolha |
| Esc ou fechar a janela | sai |

O mundo de teste começa com **100 bolhas** coloridas em uma grade de
16 px, 64 × 48 células, sobre 1024 × 768 px.

## Queda para o WebView

O alvo JavaScript do Bend tem duas saídas diferentes:

- `-o x.mjs` gera **módulo ES** com as funções puras, importável pelo
  navegador;
- `-o x.js` gera **programa Node/Bun** (`process.argv`, `process.exit`,
  `bun:ffi`) e não é uma página.

`Window` do Bend também não existe no JS (o efeito devolve `Fail{"no display"}`
e o frame é identidade). A engine portanto usa o módulo `.mjs` gerado, e a
casca HTML o importa como `engine.js`. A casca **não implementa regras**:
traduz teclas/cliques nos mesmos códigos de evento e desenha os comandos da
descrição pura que o Bend devolve. O texto do HUD é DOM, de graça.

O caminho oficial alternativo é `bend web/index.html -o out/web`, que aceita
`import ... from "../alvos/web.bend"` e empacota tudo para o navegador. O
`bend x.bend -o x.html` **não** existe: gera um binário ELF.

## Escopo desta sessão

Entregue: passo puro, mundo de 100 bolhas, alvo nativo X11, alvo WebView
Canvas, testes integrados, imagem dourada nativa, leis provadas com mutantes,
medições dos dois alvos e clone limpo verificado.

Fora: jogo, rede, física, prova de renderização/pixels, backend Android nativo
(JNI/EGL), fonte bitmap no nativo. Texto no nativo fica adiado até uma decisão
de fonte; no WebView já é do navegador.

## Licença

AGPL-3.0. Veja [`LICENSE`](LICENSE). Código de terceiros e ferramentas:
[`TERCEIROS.md`](TERCEIROS.md).
