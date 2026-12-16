<!-- doc: tipo=medicao autoridade=referencia estado=v0 -->

# DESEMPENHO — como medir e o que re-medir

A engine nasce com orçamento declarado. Nenhum número entra aqui sem o caso,
a máquina e o método que o produziu.

## Orçamento

| Alvo | Orçamento | Onde |
|---|---|---|
| Nativo Linux, X11, software | **≤ 16 ms/quadro** a 1024×768 | `render` puro + cópia do quadro; `Window.frame` incluso quando o teste tiver display |
| WebView (navegador) | registrar antes de otimizar | `passo` + `descricao` + pintura Canvas, sem contar vsync |

Máquina de referência: 4 núcleos, 3,7 GiB, sem GPU (Pentium Gold 6500Y /
esta máquina do laboratório). Os números abaixo são o mínimo de 5 execuções
quando o ruído for visível, e todas as medições registram o que mudou.

## Método

1. `bend tests/*.bend` mede corretude; não mede desempenho.
2. `make bench` compila os dois alvos e roda casos fixos, com a mesma
   semente/estado inicial:
   - **passo**: 100 bolhas, 1000 quadros sintéticos sem janela;
   - **render**: estado fixo de 100 bolhas, `Image` de 1024×768, medindo
     construção da quadtree, contagem de nós e pico de RSS;
   - **janela nativa**: `Window.frame` em laço com `Xvfb`, quando houver
     display; se não houver, o custo de X11 é anotado como não medido;
   - **WebView**: módulo `.mjs` gerado chamado pela casca HTML em Firefox
     headless, medindo `passo` + `descricao` + `drawImage`/`fillRect` no
     Canvas e reportando por `fetch` ao servidor de medição;
     `performance.memory`/RSS do processo é registrado quando o navegador
     expõe o dado.
3. O relógio do Bend nativo é `IO.now()` (ns monotônicos); o do navegador é
   `performance.now()`.
4. Nada de medir com o otimizador "esperando": o programa de bench consome o
   resultado (imprime um resumo do estado/imagem) para forçar a avaliação.

## O que re-medir a cada mudança

1. `make bench` depois de qualquer mudança em `nucleo/mundo.bend`,
   `nucleo/imagem.bend`, `nucleo/descricao.bend`, na casca ou no Makefile.
2. Se o tempo de **passo** subir sem nova regra de jogo, houve regressão de
   representação (listas/ cópias).
3. Se o tempo de **render nativo** passar de 16 ms ou o número de nós da
   quadtree crescer mais que o esperado com 100 bolhas, pare e investigue a
   parada antecipada de regiões uniformes.
4. Se o pico de RSS crescer sem crescimento do estado, há cópia residual.
5. Se a pintura WebView passar de um quadro de 60 Hz (16,7 ms) no trabalho
   síncrono, mova o HUD/DOM para fora do caminho quente ou reduza comandos
   redundantes; não empurre o problema para o vsync.

## Números

As medições da primeira sessão estão registradas abaixo, com data e máquina,
depois de rodar `make bench`. **Nenhum número foi preenchido antes de ser
medido.**

<!-- medicao:inicio -->
_Aguardando a primeira execução._
<!-- medicao:fim -->
