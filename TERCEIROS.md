# Código e obras de terceiros

## Bend — runtime emitido em `web/engine.js`

- **Origem**: <https://github.com/bendlang/bend>
- **Versão / commit**: v2.0.40, commit `624dd9f4607cd29b0871a9b96d413bfb11e92f52`
- **Arquivos**: `web/engine.js` (gerado por `tools/web/gerar.sh` a partir de
  `alvos/web.bend`) e o texto da licença em
  [`LICENSES/Bend-Apache-2.0.txt`](LICENSES/Bend-Apache-2.0.txt).
- **Licença**: Apache-2.0, Copyright (c) os contribuidores do Bend (o texto
  original acompanha o projeto em `LICENSES/Bend-Apache-2.0.txt`).
- **Uso**: o módulo ES é um artefato gerado pelo compilador Bend; além das
  funções da engine, ele carrega o runtime do Bend. O arquivo é versionado
  porque a casca `web/index.html` precisa importá-lo num clone limpo. O
  cabeçalho de duas linhas no topo é adicionado por `tools/web/gerar.sh` só
  para declarar origem e licença; o restante é saída literal do compilador.

O núcleo, os alvos, a casca web e os testes são deste projeto e seguem a
AGPL-3.0 da raiz. A Apache-2.0 é compatível com a AGPL-3.0.

## Ferramentas usadas para construir e medir (não vendorizadas)

| Ferramenta | Origem | Versão / commit | Licença | Uso |
|---|---|---|---|---|
| Bend | <https://github.com/bendlang/bend> | v2.0.40, commit `624dd9f4607cd29b0871a9b96d413bfb11e92f52` | Apache-2.0 | compilador, `Base` e biblioteca padrão |
| Firefox | <https://www.mozilla.org/firefox/> | 161.0.1 | MPL-2.0 | navegador usado para medir e fotografar o alvo WebView |
| Xvfb | <https://www.x.org/> | o da máquina | licença do X.Org | display virtual para a janela nativa e para as capturas |
| Bash / GNU Make / Python | sistema | os da máquina | licenças do sistema | portão, mutação e medição |

## Artefatos gerados

`bend ... -o ...` emite um runtime pequeno junto do código gerado. Fora de
`web/engine.js` (o único artefato gerado versionado), a saída de compilação
fica em `build/` e `out/`, ambos ignorados; o repositório guarda as fontes, não
esses artefatos.

## Regra para o futuro

Qualquer arquivo de terceiros que venha a ser vendorizado precisa entrar aqui
com **origem, commit, arquivos e licença**, e a licença original deve
acompanhar os arquivos. MIT, Apache-2.0 e CC0 são compatíveis com a AGPL-3.0
deste projeto. Não redigir nem parafrasear termos legais: apontar para o texto
original.
