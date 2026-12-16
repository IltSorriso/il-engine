# Código e obras de terceiros

## Nada vendorizado ainda

Nesta primeira sessão **nenhum código de terceiros foi copiado para o
repositório**. O núcleo, os alvos, a casca web e os testes são deste projeto.

Ferramentas usadas para construir e medir, sem cópia para o repositório:

| Ferramenta | Origem | Versão / commit | Licença | Uso |
|---|---|---|---|---|
| Bend | <https://github.com/bendlang/bend> | v2.0.40, commit `624dd9f4607cd29b0871a9b96d413bfb11e92f52` | Apache-2.0 | compilador, `Base` e biblioteca padrão |
| Firefox | <https://www.mozilla.org/firefox/> | o da máquina de medição | MPL-2.0 | navegador usado para medir e fotografar o alvo WebView |
| Bash / GNU Make / Python | sistema | os da máquina | licenças do sistema | portão, mutação e medição |

## Artefatos gerados

`bend ... -o ...` emite um runtime pequeno junto do código gerado. Se um
artefato assim for distribuído, ele carrega código do compilador Bend
(Apache-2.0, origem e versão na tabela acima). O `.gitignore` mantém a saída de
compilação em `build/` e `out/`; o repositório guarda as fontes, não o runtime.

## Regra para o futuro

Qualquer arquivo de terceiros que venha a ser vendorizado precisa entrar aqui
com **origem, commit, arquivos e licença**, e a licença original deve
acompanhar os arquivos. MIT, Apache-2.0 e CC0 são compatíveis com a AGPL-3.0
deste projeto. Não redigir nem parafrasear termos legais: apontar para o texto
original.
