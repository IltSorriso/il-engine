# CHANGES — o que o projeto do jogo precisa saber

Registro das mudanças de interface da engine que afetam quem a importa. O
projeto do jogo é um repositório separado; ele lê este arquivo antes de pedir
ou migrar algo. A fronteira e o protocolo estão em
[`docs/FRONTEIRA-ENGINE-JOGO.md`](docs/FRONTEIRA-ENGINE-JOGO.md).

## 2026-12-16 — modos de render e render por pinturas

Adicionado sem quebrar a API existente:

- `nucleo/imagem.bend`
  - `imagemFina(m: M.Mundo) -> Image`: paraleliza os quatro quadrantes em todo
    nó `Qua` (modo que já existia).
  - `imagemGrossa(m: M.Mundo) -> Image`: paraleliza só os quatro quadrantes da
    raiz; as subárvores descem sequenciais.
  - `imagemFinaDePinturas(ps: List<&2, M.Pintura>) -> Image` e
    `imagemGrossaDePinturas(ps) -> Image`: as mesmas duas políticas, partindo
    de uma lista de pinturas já resolvida. É esta a porta para o jogo usar os
    próprios tipos de bolha.
  - `imagem(m)` continua igual a `imagemFina(m)`.
- `nucleo/descricao.bend`
  - `descreverDePinturas(ps, total, foco, ativo) -> Descricao`: monta a
    descrição de Canvas a partir de pinturas resolvidas. `total`, `foco` e
    `ativo` são apenas os dados de HUD que a casca mostra; o jogo decide os
    valores.
  - `descrever(m)` foi reescrito para usar essa função; a saída não mudou.

Garantias exercitadas pelos testes de `tests/imagem.bend`: os dois modos de
render e as duas portas por pinturas produzem a mesma imagem dourada — 561
nós e assinatura estrutural `2460906087` para o mundo de 100 bolhas. O
comando `make testar` cobre os quatro caminhos.

Nenhuma lei de `LAWS.bend` mudou. Renderização continua sem prova formal; o
que existe é teste e medição.

### Migração

Não há migração obrigatória: `imagem` mantém o comportamento anterior. O jogo
pode escolher o modo explicitamente:

```python
# mundo de demonstração da engine
img = I.imagemFina(m)        # igual ao comportamento anterior
img = I.imagemGrossa(m)      # menos CPU por quadro no mundo de teste

# tipos próprios do jogo
pinturas = MeuModulo.pinturas(meuEstado)
img = I.imagemGrossaDePinturas(pinturas)
```

O padrão não foi trocado para `imagemGrossa`. A medição do cenário maior do
jogo decide se a engine muda o padrão; quando isso acontecer, haverá nova
entrada neste arquivo.

### Limites conhecidos desta entrada

- `M.Pintura` continua sendo o retângulo alinhado à célula de 32 px; não há
  rotação, escala fracionária, alpha nem texto nativo.
- A folha de desenho é a grade fixa de 32 × 24 células (1024 × 768 px); o
  fundo é `M.COR_FUNDO` e pinturas fora da grade ficam recortadas.
- Os alvos em `alvos/` e a casca em `web/` ainda são os apps de demonstração
  do mundo de 100 bolhas, não um host genérico para o jogo. Se o jogo precisar
  de loop/tique/WebView reutilizáveis, isso é um pedido de engine.
- Ainda não há animação, grupos, especificações, trilhas nem áudio em nenhuma
  camada. Quando o jogo pedir, o que for mecanismo reutilizável vai para a
  engine; o conteúdo concreto do jogo fica no jogo.
