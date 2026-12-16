<!-- doc: tipo=medicao autoridade=referencia estado=v1 -->

# DESEMPENHO — caso, tempo, memória e o que mudou

Medição de **2026-12-16** da primeira sessão. Máquina de referência:
Intel Pentium Gold 6500Y (4 threads lógicos, 2 núcleos), 3,7 GiB, sem GPU,
Linux 7.3; Bend 2.0.40; Firefox 161.0.1; Python 3.14.10.

O orçamento nativo é **16 ms de trabalho por quadro** a 1024 × 768. O mundo de
teste tem 100 bolhas, grade de 32 px (32 × 24 células), uma janela de 1024 ×
768.

## Método

`make bench` compila e roda três vezes cada caso; vale o **mínimo**. A saída
legível é a mesma que aparece abaixo e o JSON fica em
`build/bench/resultado.json`.

### Nativo

- **passo puro**: 3000 quadros de 4 eventos (direita, esquerda, baixo, cima)
  no mundo de 100 bolhas, cronometrado com `IO.now` (ms monotônicos do Bend).
- **imagem + nós**: 1000 construções da `Image` 1024 × 768 pelo modo `imagem`
  (`imagemFina`), cada uma seguida de `nos` (a contagem de nós da quadtree). O
  custo da travessia de `nos` é
  medido à parte: 1000 travessias da mesma imagem custam 5–15 ms no total
  (≈ 0,01 ms por quadro), então o número de "imagem + nós" é praticamente o
  custo de construir a imagem.
- **janela**: `tools/bench/janela.bend` roda 300 quadros completos sob Xvfb
  (passo + `Image` + `Window.frame`), termina sozinho e o medidor lê com
  `wait4` o tempo de CPU, o tempo de parede e o pico de RSS do processo. O
  tempo de parede inclui a espera de vsync do X11; o de CPU soma os threads
  (é um teto conservador do trabalho).
- O critério de "trabalho" é o tempo de CPU da janela; o prazo de 16,7 ms do
  refresh é de parede. Se o trabalho passasse do refresh, a parede também
  passaria.

### WebView

- `web/bench.html` importa o mesmo `engine.js` gerado de `alvos/web.bend`.
- **passo**: 1000 quadros, 4 teclas cada, pelo módulo ES.
- **descrição**: 1000 chamadas a `descrever(estado)`.
- **pintura Canvas**: 500 pinturas da descrição fixa no Canvas 1024 × 768,
  com `getImageData(0,0,1,1)` antes/depois para forçar a rasterização.
- **quadro completo**: 300 iterações de 4 teclas + `descrever` + pintura.
- O tempo é `performance.now()` dentro do Firefox headless; vale o mínimo de
  3 execuções. A memória da árvore do Firefox é amostrada de fora, a cada
  10 ms, somando **PSS** (`smaps_rollup`) — não é heap JS, e inclui o próprio
  navegador. O Firefox 161 não expõe `performance.memory` nem
  `measureUserAgentSpecificMemory`: o campo `memoria_js` fica nulo.

### O que os números não são

- Não são prova de renderização (render não se prova; mede-se).
- No WebView, o JavaScript do lado do hospedeiro pinta a descrição; o número
  de "quadro completo" não inclui o compositor nem o vsync do navegador.
- Sem GPU. Nenhum número aqui foi obtido com aceleração gráfica.

## Números finais

Mínimo de 3 execuções; data e máquina acima.

### Nativo Linux/X11

| Caso | Valor |
|---|---|
| passo puro (3000 quadros, 4 eventos por quadro) | **0,0230 ms/quadro** |
| imagem + contagem de nós (1000 imagens de 1024 × 768) | **3,4860 ms/quadro** |
| nós da quadtree no mundo inicial | **561** |
| janela: CPU por quadro (300 quadros, soma dos threads) | **11,4086 ms/quadro** |
| janela: parede por quadro (inclui vsync do Xvfb) | 17,6221 ms/quadro |
| janela: pico de RSS do processo | **14,59 MiB** |

**Decisão:** o trabalho de CPU por quadro (11,41 ms) cabe no orçamento de
16 ms, com ~4,6 ms de folga. A parede de 17,62 ms é compatível com a cadência
de ~60 Hz do Xvfb e inclui a espera de vsync; o trabalho medido é o de CPU. O
passo puro e a imagem somam 3,51 ms; o restante é o preenchimento/cópia da
janela no runtime do Bend.

### WebView (Firefox headless)

| Caso | Valor |
|---|---|
| passo (4 teclas por quadro, 1000 quadros) | **0,1301 ms/quadro** |
| descrição de Canvas (1000 descrições) | **0,0501 ms/quadro** |
| pintura Canvas (500 pinturas) | **1,4950 ms/quadro** |
| quadro completo (300 quadros) | **1,9348 ms/quadro** |
| comandos de Canvas por quadro | **100 retângulos** |
| pico de PSS da árvore Firefox (9 processos) | **466,04 MiB** |
| heap JS | não exposto pelo Firefox (`null`) |

O WebView não tem orçamento formal nesta sessão; o quadro completo de
**1,93 ms** fica bem abaixo de 16,7 ms, e o custo é dominado pela pintura dos
100 retângulos (1,50 ms), não pelo estado nem pela descrição. O PSS de 466 MiB
é o Firefox inteiro (processo principal, conteúdo, GPU etc.), não o consumo
exclusivo da engine.

## O que mudou: de 16 px para 32 px

A primeira implementação usava células de **16 px** (grade 64 × 48, quadtree
de profundidade 6). A medição inicial mostrou que a `Image` levava
**9,49 ms** e a janela inteira **25,2 ms de CPU por quadro** — acima do
orçamento — mesmo com apenas 1597 nós. O gargalo era a quantidade de
fronteiras de bolha em célula fina e o custo das varreduras de plano/cor.

| Versão | Nós | Imagem + nós (ms/quadro) | Janela CPU (ms/quadro) | Observação |
|---|---:|---:|---:|---|
| inicial, célula 16 px, layout sobreposto | 1597 | 9,488 | 25,213 | amostra única; acima do orçamento |
| intermediária, célula 32 px, layout sobreposto | 477 | 2,789 | 8,564 | amostra única; bolhas ainda podiam se esconder |
| **final**, célula 32 px, blocos 2×2 exclusivos | **561** | **3,486** | **11,409** | mínimo de 3; as 100 bolhas nascem visíveis |

A decisão foi aumentar a célula para **32 px** e dar a cada bolha um bloco
2×2 exclusivo (192 blocos possíveis; 100 deles ocupados). As bolhas têm 1 ou
2 células de lado, então continuam retângulos de 32–64 px. A mudança de
layout custou ~84 nós em relação ao intermediário sobreposto, mas garante que
o foco e qualquer clique encontrem uma bolha visível desde o primeiro quadro.
O pico de RSS nativo **não** acompanhou a queda de nós: 14,59 MiB contra
12,53 MiB da primeira amostra. A memória do processo não foi o gargalo e não
foi otimizada nesta sessão.

## Paralelismo: o que já está paralelo e a granularidade

O render nativo usa chamadas paralelas do Bend; o runtime usa 4 threads por
padrão (`IO.thread_count()` devolve 4). O passo, o clique e a montagem da
lista de pinturas continuam sequenciais: eles custam ~0,02 ms, ~0 ms e
~0,01–0,06 ms por quadro, e uma tarefa paralela para esse tamanho só criaria
overhead. O preenchimento/cópia da janela X11 fica no runtime do Bend, fora
do núcleo puro.

O que mudou foi a **granularidade** do paralelismo no render:

- `imagemFina` (o modo padrão de `imagem` até a medição do jogo): quatro
  chamadas paralelas em cada nó `Qua`;
- `imagemGrossa`: quatro chamadas paralelas só nos quadrantes da raiz; o resto
  desce sequencial. Produz exatamente a mesma imagem (561 nós, assinatura
  dourada `2460906087` nos testes).

Em uma comparação intercalada à parte (duas execuções válidas de 300 quadros
completos de janela sob Xvfb), com as próprias funções:

| Modo | CPU por quadro | Parede por quadro |
|---|---:|---:|
| `imagemFina` | 10,2–10,6 ms | ~16,9 ms (vsync) |
| `imagemGrossa` | 4,7–5,1 ms | ~16,9 ms (vsync) |

Os dois bateram no vsync; a diferença apareceu no custo de CPU. Ou seja, o
render já era paralelo, mas centenas de tarefas pequenas consumiam CPU sem
traduzir o mesmo em parede. A medição do cenário maior do jogo — com as
funções por pinturas, em `nucleo/imagem.bend` — é que decide se o modo padrão
muda. Por isso `make bench` continua medindo o modo fino e o padrão não foi
trocado.

## O que re-medir a cada mudança

1. `make bench` depois de qualquer mudança em `nucleo/mundo.bend`,
   `nucleo/imagem.bend`, `nucleo/descricao.bend`, `alvos/`, na casca ou no
   Makefile.
2. Se **imagem + nós** subir bem acima de 3,5 ms/quadro, ou os nós passarem
   de 561 sem novas bolhas, houve regressão de representação/parada
   antecipada.
3. Se a **CPU da janela** subir acima de 16 ms/quadro, o orçamento foi
   perdido mesmo que o Xvfb ainda pareça 60 Hz.
4. Se o **PSS do Firefox** crescer muito, verifique se o número de comandos
   de Canvas ou o tamanho das estruturas JS mudou; lembre que ele inclui o
   navegador (o número de processos e a versão do Firefox mudam o valor).
5. Rode `BENCH_RUNS=5 make bench` quando a máquina estiver ruidosa; o mínimo
   de 3 é o padrão do portão de desempenho.
6. Na medição do cenário maior do jogo, compare `imagemFinaDePinturas` e
   `imagemGrossaDePinturas` com o mesmo estado, conferindo a igualdade da
   descrição/imagem antes de comparar tempos. O resultado do jogo informa a
   decisão de padrão da engine.

<!-- medicao:fim -->
