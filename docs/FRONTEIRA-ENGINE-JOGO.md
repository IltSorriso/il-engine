<!-- doc: tipo=contrato autoridade=proposta estado=v1 -->

# FRONTEIRA — engine × jogo (proposta inicial)

A partir da segunda fase, duas camadas evoluem juntas:

- **engine**: este repositório, `il-engine`;
- **jogo**: um repositório separado, irmão da engine, que a importa.

A regra é simples: **o jogo não edita a engine e a engine não importa o
jogo**. O que serve a qualquer aplicação fica na engine; o que só faz sentido
para este jogo fica no jogo. Na dúvida, o jogo escreve um pedido e a engine
decide se é primitiva genérica ou se pertence ao jogo.

> **Estado:** proposta da engine, ainda sem validação do projeto do jogo. O
> chat/agente do jogo deve contestar o que não servir. Quando as duas camadas
> concordarem, o que for decidido passa a normativo.

## Como decidir

| Pergunta | Camada |
|---|---|
| Serve a qualquer mundo/aplicação que use a engine? | **engine** |
| Só faz sentido para as criaturas, mapa, história ou conteúdo deste jogo? | **jogo** |
| É regra de renderização, input, janela, relógio ou áudio genérico? | **engine** |
| É especificação, cena concreta, coreografia ou escolha de som? | **jogo** |
| É um mecanismo reutilizável de tipos de bolha, grupos, referências ou trilhas? | **engine**, se aprovado como primitiva |
| São os tipos, grupos, valores e trilhas concretos deste jogo? | **jogo** |
| É lei/teste de um invariante do estado puro do jogo? | **jogo** |
| É lei/teste de uma primitiva da engine? | **engine** |
| Ambíguo? | vira pedido `PENDING.md` do jogo; a engine responde em `CHANGES.md` |

## O que é de cada camada

### Engine

- primitivas de bolha/pintura, quadtree, `Image`, descrição de Canvas;
- mecanismos genéricos de bolhas tipadas, grupos, referências e trilhas
  (quando existirem e forem aprovados como primitiva reutilizável);
- modos de renderização e sua medição;
- alvos de exibição, janela, eventos, loop de aplicação, relógio e tique;
- casca WebView e contrato JS de importação;
- reprodução de áudio como capacidade de runtime (quando existir);
- carregamento de texto canônico, endereço BLAKE3 e depósito (quando existirem);
- testes, leis, provas, mutantes e benchmarks das primitivas acima.

### Jogo

- tipos de domínio (criatura, lugar, objeto, especificação, acontecimento,
  etc.) e seus campos;
- a definição concreta dos grupos, referências e regras de composição do
  domínio (se a primitiva genérica de grupos existir na engine, ela é o
  mecanismo; os dados e regras do jogo ficam no jogo);
- simulação e passo puro do mundo do jogo;
- composição da cena: a função pura que transforma estado do jogo em pinturas;
- coreografia das animações, trilhas, keyframes e escolha de sons;
- HUD e conteúdo textual do jogo;
- testes, leis, provas, benchmarks e documentação do jogo.

A engine não conhece “criatura”, “fome”, “colônia” nem qualquer tipo do
jogo. O jogo não copia `nucleo/imagem.bend`, `nucleo/descricao.bend` nem a
casca WebView: ele chama as funções exportadas.

## API disponível para o jogo hoje

- **render nativo**: `I.imagem`, `I.imagemFina`, `I.imagemGrossa`,
  `I.imagemFinaDePinturas`, `I.imagemGrossaDePinturas`.
- **render WebView**: `D.descrever` e `D.descreverDePinturas`.
- **primitivas de pintura**: `M.Pintura` é o retângulo `{x, y, l, a, cor}`
  em células de 32 px, definido em `nucleo/mundo.bend`.
- **mundo de demonstração**: `M.Mundo`, `M.Bolha`, `M.iniciar`, `M.passo`,
  `M.tecla`, `M.clique`. Use-o como exemplo/teste; ele não é a camada de
  domínio do jogo.

A lista detalhada das funções por pinturas e dos modos de paralelismo está em
[`CHANGES.md`](../CHANGES.md). Mudanças futuras de API entram lá com nota de
migração.

## Lacunas atuais da engine (o jogo deve pedir, não reimplementar)

- host genérico de aplicação: hoje `alvos/nativo.bend` e `web/index.html` são
  apps de demonstração do mundo de 100 bolhas;
- tempo/tique e avanço autônomo de quadros na WebView;
- loop/entrada reaproveitáveis para um estado arbitrário do jogo;
- áudio: plano puro e reprodução nativa/Web Audio;
- texto nativo (fonte bitmap) e primitivas de texto da WebView;
- tipos de bolha/cena mais gerais que `M.Pintura` (por exemplo, rotação,
  escala, alpha);
- carregamento de texto canônico e BLAKE3.

Para o teste imediato de desempenho em um cenário maior, o jogo pode usar as
funções de render por pinturas e escrever seu próprio cenário/medição. Host e
relógio genéricos podem ser pedidos em paralelo.

## Protocolo de colaboração

1. O jogo fica em um repositório separado, irmão de `il-engine` no workspace,
   e importa a engine por caminho relativo. Nada de cópia de código da engine.
2. O jogo registra em `docs/PENDING.md` o que precisa da engine. Cada pedido:
   número, data, necessidade, por que não pode ficar no jogo, uso/API
   desejado e impacto. Um pedido é uma proposta; a engine responde com o
   desenho que aceitar.
3. A engine registra toda mudança de interface em `CHANGES.md`, com data,
   o que mudou, garantias e migração.
4. O jogo anota o commit da engine com que foi validado. Se a engine mudar
   algo breaking, o jogo migra na mesma leva; se não for breaking, só atualiza
   a pinagem.
5. Cada camada tem seu próprio portão: `make tudo` na engine; o portão do
   jogo no repositório do jogo. O portão da engine não testa o jogo, e o do
   jogo não prova as leis da engine.
6. A engine nunca conhece tipos do jogo; o jogo nunca define renderização,
   janela ou áudio “por dentro” da engine.

Cada pedido do jogo pode seguir este formato mínimo:

```markdown
## P-001 — título curto

- data:
- estado: aberto | aceito | recusado | entregue na engine
- necessidade:
- por que não pode ficar só no jogo:
- API ou uso desejado:
- impacto no jogo:
```

## Encaixe para o teste de desempenho em cenário maior

- O jogo define o cenário (quantas bolhas, quais grupos, quais movimentos),
  o estado puro e o passo.
- A cada quadro, o jogo compõe uma lista de `List<&2, M.Pintura>` e chama o
  modo escolhido: `imagemFinaDePinturas` ou `imagemGrossaDePinturas`.
- O jogo mede os dois modos no cenário dele; a engine mede o mundo de teste.
- O resultado decide o modo padrão e se vale a pena investir em outra
  granularidade. Até lá, `I.imagem` continua sendo o modo fino.
