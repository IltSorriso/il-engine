# Il Engine

Runtime para **mundos feitos de bolhas** em **Bend 2**, com um único estado
puro e dois alvos de exibição:

- **nativo Linux/X11**, desenhando `Image` (`Pix | Qua`) e recebendo eventos;
- **WebView**, com Canvas + DOM, alimentado pela descrição pura do mesmo
  estado.

O jogo é um projeto separado que importa a engine. A fronteira entre as duas
camadas, o protocolo de pedidos e as lacunas atuais estão em
[`docs/FRONTEIRA-ENGINE-JOGO.md`](docs/FRONTEIRA-ENGINE-JOGO.md).

## O que já está aqui

- mundo de teste de 100 bolhas e passo puro por eventos (`nucleo/mundo.bend`);
- render nativo em quadtree de 32 px e descrição de Canvas
  (`nucleo/imagem.bend`, `nucleo/descricao.bend`);
- render por pinturas com dois modos de paralelismo — `imagemFina` e
  `imagemGrossa` — com a mesma imagem de saída;
- `LAWS.bend` e `PROOF.bend` verificados pelo kernel Lean, com mutantes;
- testes em Bend, imagem dourada nativa e benchmarks dos dois alvos;
- medições registradas em [`docs/DESEMPENHO.md`](docs/DESEMPENHO.md).

## Portão

```bash
make tudo      # testes + provas + kernel Lean + mutantes
make nativo    # janela X11: out/nativo/il-engine
make web       # casca WebView: out/web/
make bench     # medição nativa e WebView (Xvfb + Firefox)
```

A documentação completa está em [`LEIAME.md`](LEIAME.md); o contrato de
programação, em [`agentes.md`](agentes.md).

## Licença

AGPL-3.0 — ver [`LICENSE`](LICENSE). O runtime do Bend emitido em
`web/engine.js` é Apache-2.0; ver [`TERCEIROS.md`](TERCEIROS.md) e
[`LICENSES/Bend-Apache-2.0.txt`](LICENSES/Bend-Apache-2.0.txt).
