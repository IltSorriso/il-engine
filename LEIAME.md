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

## Duas caras, um estado

![Janela nativa X11 da Il Engine, 1024×768, 100 bolhas em blocos 2×2](docs/imagens/nativo.png)

![Alvo WebView em Canvas, com HUD em DOM, desenhando o mesmo estado](docs/imagens/webview.png)

As duas capturas foram feitas do mesmo mundo inicial, no mesmo commit: a
primeira pela janela X11 (Xvfb); a segunda pelo Firefox headless. A quadtree
nativa e a descrição de Canvas partem da mesma lista de pinturas.

## A casa

- [`agentes.md`](agentes.md) — contrato canônico de boas práticas (o
  `AGENTS.md` do projeto); [`CLAUDE.md`](CLAUDE.md) aponta para ele.
- [`LAWS.bend`](LAWS.bend) e [`PROOF.bend`](PROOF.bend) — o portão de leis.
- [`docs/BEND-NA-PRATICA.md`](docs/BEND-NA-PRATICA.md) — os idiomas do Bend e
  as armadilhas que custaram tempo.
- [`docs/DESEMPENHO.md`](docs/DESEMPENHO.md) — orçamento, método e medições.
- [`docs/FRONTEIRA-ENGINE-JOGO.md`](docs/FRONTEIRA-ENGINE-JOGO.md) — o que é
  da engine, o que é do jogo e como as duas camadas se falam.
- [`CHANGES.md`](CHANGES.md) — mudanças de interface que o projeto do jogo
  precisa conhecer.
- [`tools/mutantes.sh`](tools/mutantes.sh) — cada lei tem um mutante.
- [`LICENSE`](LICENSE) — AGPL-3.0. [`TERCEIROS.md`](TERCEIROS.md) — origem e
  licença de tudo que não é nosso. O runtime do Bend emitido em
  `web/engine.js` é Apache-2.0; o texto está em
  [`LICENSES/Bend-Apache-2.0.txt`](LICENSES/Bend-Apache-2.0.txt).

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

O `web/engine.js` versionado é o módulo gerado; `make web` o regenera a partir
de `alvos/web.bend` e monta `out/web/`. Também é possível servir `web/`
diretamente.

O `make bench` precisa de `Xvfb` e `firefox` no `PATH`; ele compila os dois
alvos, roda o mínimo de 3 execuções e grava `build/bench/resultado.json`.
Números, método e o histórico da otimização de célula estão em
[`docs/DESEMPENHO.md`](docs/DESEMPENHO.md).

## Controles

| Gesto | Efeito |
|---|---|
| setas ou W/A/S/D | move a bolha selecionada em uma célula |
| clique / ponteiro | seleciona a bolha mais acima sob o ponto |
| espaço ou Tab | passa para a próxima bolha |
| Esc ou fechar a janela | sai |

O mundo de teste começa com **100 bolhas** coloridas em uma grade de
32 px, 32 × 24 células, sobre 1024 × 768 px. Cada bolha ocupa um bloco 2×2
exclusivo (192 blocos possíveis), com 1 ou 2 células de lado, de modo que as
100 nascem visíveis e sem sobreposição.

Para quem vai construir o jogo, a engine já exporta renderização a partir de
uma lista de `Pintura` (`imagemFinaDePinturas`, `imagemGrossaDePinturas`,
`descreverDePinturas`), além dos modos `imagemFina`/`imagemGrossa` sobre o
mundo de demonstração. O game é um projeto separado que importa este
repositório; a fronteira e o protocolo de pedidos estão em
[`docs/FRONTEIRA-ENGINE-JOGO.md`](docs/FRONTEIRA-ENGINE-JOGO.md).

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

Para WebView Android, sirva `out/web/` por `WebViewAssetLoader` (ou equivalente)
com MIME de JavaScript para os `.js`: módulos ES não carregam de `file://` no
WebView. O APK/Activity não faz parte desta primeira sessão, por decisão de
escopo.

## Escopo desta sessão

Entregue: passo puro, mundo de 100 bolhas, alvo nativo X11, alvo WebView
Canvas, testes integrados, imagem dourada nativa, leis provadas com mutantes,
medições dos dois alvos e clone limpo verificado.

Fora: jogo, rede, física, prova de renderização/pixels, backend Android nativo
(JNI/EGL), fonte bitmap no nativo. Texto no nativo fica adiado até uma decisão
de fonte; no WebView já é do navegador.

## Limites conhecidos da primeira sessão

- O carregador de **texto canônico** e o endereçamento **BLAKE3** ainda não
  existem: nesta sessão o mundo nasce das definições Bend compiladas. O texto
  `chave: valor` e o endereço `blake3:<64 hex>` continuam sendo o contrato de
  armazenamento/transporte; o parse para estrutura entra quando houver
  depósito/carga. O laço já não parseia texto.
- Não há APK nem Activity Android: o alvo WebView é a página + módulo gerado.
  Ela precisa ser servida com MIME correto (ver a nota acima).
- O foco é mostrado pela cor da bolha; depois que o usuário move bolhas umas
  sobre as outras, a ordem de camada é a da lista (a última fica por cima). O
  mundo inicial não tem sobreposição.
- Não foi introduzido módulo `@unsafe`: o paralelismo usado é o das chamadas
  paralelas puras dos quatro quadrantes da quadtree. `Array.fork`/`IO.fork`
  não foram adotados nem medidos nesta sessão.

## Licença

AGPL-3.0. Veja [`LICENSE`](LICENSE). Código de terceiros e ferramentas:
[`TERCEIROS.md`](TERCEIROS.md). O único artefato de terceiros versionado é o
runtime do Bend dentro de `web/engine.js` (Apache-2.0, com licença em
`LICENSES/`).
