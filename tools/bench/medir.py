#!/usr/bin/env python3
"""Mede os dois alvos da Il Engine e imprime um resumo legível.

O resultado também é gravado em build/bench/resultado.json. O método está em
docs/DESEMPENHO.md. Requisitos: bend, Xvfb, firefox e python3.
"""

from __future__ import annotations

import http.server
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
BEND = os.environ.get("BEND", "bend")
FIREFOX = os.environ.get("FIREFOX", "firefox")
RUNS = int(os.environ.get("BENCH_RUNS", "3"))
QUADROS_JANELA = 300


def rodar(cmd: list[str], **kwargs) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, cwd=RAIZ, check=True, text=True, **kwargs)


def ler_bench(texto: str) -> dict[str, int]:
    valores: dict[str, int] = {}
    for linha in texto.splitlines():
        partes = linha.split()
        if len(partes) == 3 and partes[0] == "bench":
            valores[partes[1]] = int(partes[2])
    return valores


def compilar() -> None:
    (RAIZ / "build" / "bench").mkdir(parents=True, exist_ok=True)
    rodar([BEND, "tools/bench/puro.bend", "-o", "build/bench/puro"],
          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    rodar([BEND, "tools/bench/janela.bend", "-o", "build/bench/janela"],
          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    rodar(["tools/web/gerar.sh"], stdout=subprocess.DEVNULL)


def medir_puro() -> dict:
    execucoes = []
    for _ in range(RUNS):
        saida = rodar(["build/bench/puro"], capture_output=True).stdout
        execucoes.append(ler_bench(saida))

    def minimo(chave: str) -> int:
        return min(e[chave] for e in execucoes)

    passo_n, imagem_n, nos_n = (execucoes[0]["passo_n"],
                                execucoes[0]["imagem_n"],
                                execucoes[0]["nos_n"])
    resultado = {
        "passo_n": passo_n,
        "passo_ms_total": minimo("passo_ms"),
        "passo_ms_por_quadro": minimo("passo_ms") / passo_n,
        "imagem_n": imagem_n,
        "imagem_ms_total": minimo("imagem_ms"),
        "imagem_ms_por_quadro": minimo("imagem_ms") / imagem_n,
        "nos_n": nos_n,
        "nos_ms_total": minimo("nos_ms"),
        "nos_ms_por_quadro": minimo("nos_ms") / nos_n,
        "nos_por_quadro": execucoes[0]["nos_quadro"],
        "execucoes": execucoes,
    }
    return resultado


class ServidorBench(http.server.ThreadingHTTPServer):
    allow_reuse_address = True

    def __init__(self, diretorio: Path):
        self.diretorio = diretorio
        self.resultado: dict | None = None
        self.chegou = threading.Event()
        self.trava = threading.Lock()
        HandlerBench.diretorio = str(diretorio)
        super().__init__(("127.0.0.1", 0), HandlerBench)

    @property
    def url(self) -> str:
        host, porta = self.server_address[:2]
        return f"http://{host}:{porta}"


class HandlerBench(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=self.diretorio, **kwargs)

    def end_headers(self) -> None:
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_POST(self) -> None:  # noqa: N802 (nome vem de http.server)
        if self.path != "/__resultado":
            self.send_error(404)
            return
        tamanho = int(self.headers.get("Content-Length", "0"))
        corpo = self.rfile.read(tamanho)
        try:
            dados = json.loads(corpo)
        except Exception as erro:  # pragma: no cover - diagnóstico
            dados = {"erro": f"resposta inválida: {erro}", "corpo": corpo[:200].decode(errors="replace")}
        with self.server.trava:
            self.server.resultado = dados
            self.server.chegou.set()
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args) -> None:
        pass


def memoria_da_arvore(raiz: int) -> tuple[int, int]:
    """PSS (KiB) e quantidade de processos da árvore de `raiz`.

    Usa `smaps_rollup` (PSS) quando disponível, que rateia páginas
    compartilhadas e evita a soma enganosa de VmRSS; cai para VmRSS se o
    kernel não expuser PSS.
    """
    filhos: dict[int, list[int]] = {}
    rss: dict[int, int] = {}
    pss: dict[int, int] = {}
    for nome in os.listdir("/proc"):
        if not nome.isdigit():
            continue
        pid = int(nome)
        try:
            with open(f"/proc/{pid}/status", encoding="ascii", errors="replace") as f:
                pai = None
                memoria = 0
                for linha in f:
                    if linha.startswith("PPid:"):
                        pai = int(linha.split()[1])
                    elif linha.startswith("VmRSS:"):
                        memoria = int(linha.split()[1])
            if pai is None:
                continue
            filhos.setdefault(pai, []).append(pid)
            rss[pid] = memoria
            try:
                with open(f"/proc/{pid}/smaps_rollup", encoding="ascii",
                          errors="replace") as f:
                    for linha in f:
                        if linha.startswith("Pss:"):
                            pss[pid] = int(linha.split()[1])
                            break
            except (FileNotFoundError, ProcessLookupError, PermissionError):
                pass
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue

    total = 0
    processos = 0
    pilha = [raiz]
    vistos = set()
    while pilha:
        pid = pilha.pop()
        if pid in vistos:
            continue
        vistos.add(pid)
        total += pss.get(pid, rss.get(pid, 0))
        processos += 1
        pilha.extend(filhos.get(pid, ()))
    return total, processos


def medir_janela() -> dict:
    """Roda janela.bend (300 quadros) sob Xvfb e mede CPU, parede e RSS."""
    # Um display livre qualquer; Xvfb não reutiliza o nosso para os outros.
    display = None
    xvfb = None
    for numero in range(90, 130):
        try:
            p = subprocess.Popen(
                ["Xvfb", f":{numero}", "-screen", "0", "1024x768x24",
                 "-nolisten", "tcp"],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            )
        except FileNotFoundError:
            raise RuntimeError("Xvfb não encontrado; o bench nativo precisa de Xvfb")
        time.sleep(0.5)
        if p.poll() is None:
            display, xvfb = numero, p
            break
    if display is None:
        raise RuntimeError("não consegui abrir um display Xvfb")

    envi = os.environ.copy()
    envi["DISPLAY"] = f":{display}"
    execucoes = []
    try:
        for _ in range(RUNS):
            t0 = time.perf_counter()
            pid = os.fork()
            if pid == 0:  # pragma: no cover - este é o filho depois do fork
                null = os.open(os.devnull, os.O_WRONLY)
                os.dup2(null, 1)
                os.dup2(null, 2)
                os.execvpe("build/bench/janela", ["build/bench/janela"], envi)
                os._exit(127)
            _, status, uso = os.wait4(pid, 0)
            parede = time.perf_counter() - t0
            if not os.WIFEXITED(status) or os.WEXITSTATUS(status) != 0:
                raise RuntimeError(f"bench da janela terminou com status {status}")
            execucoes.append({
                "parede_s": parede,
                "cpu_ms": (uso.ru_utime + uso.ru_stime) * 1000.0,
                "rss_kb": uso.ru_maxrss,
            })
    finally:
        if xvfb is not None:
            xvfb.terminate()
            try:
                xvfb.wait(timeout=5)
            except subprocess.TimeoutExpired:
                xvfb.kill()

    return {
        "quadros": QUADROS_JANELA,
        "parede_ms_por_quadro": min(e["parede_s"] for e in execucoes)
            * 1000.0 / QUADROS_JANELA,
        "cpu_ms_por_quadro": min(e["cpu_ms"] for e in execucoes)
            / QUADROS_JANELA,
        "rss_mb": min(e["rss_kb"] for e in execucoes) / 1024.0,
        "execucoes": execucoes,
    }


def medir_web() -> dict:
    servidor = ServidorBench(RAIZ / "out" / "web")
    threading.Thread(target=servidor.serve_forever, daemon=True).start()
    execucoes = []
    try:
        for _ in range(RUNS):
            with servidor.trava:
                servidor.resultado = None
                servidor.chegou.clear()
            perfil = tempfile.mkdtemp(prefix="il-engine-firefox-")
            log = open(Path(perfil) / "firefox.log", "wb")
            proc = subprocess.Popen(
                [FIREFOX, "--headless", "--no-remote", "--profile", perfil,
                 "--window-size=1100,1000", f"{servidor.url}/bench.html?auto=1"],
                stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
                cwd=RAIZ,
            )
            pico_pss = [0]
            pico_procs = [0]
            parar = threading.Event()

            def amostrar() -> None:
                while not parar.is_set():
                    try:
                        pss, procs = memoria_da_arvore(proc.pid)
                        pico_pss[0] = max(pico_pss[0], pss)
                        if pss == pico_pss[0]:
                            pico_procs[0] = max(pico_procs[0], procs)
                    except Exception:
                        pass
                    parar.wait(0.01)

            amostra = threading.Thread(target=amostrar, daemon=True)
            amostra.start()
            chegou = servidor.chegou.wait(timeout=60)
            time.sleep(0.2)
            parar.set()
            amostra.join(timeout=2)
            try:
                os.killpg(proc.pid, signal.SIGTERM)
                proc.wait(timeout=10)
            except (ProcessLookupError, subprocess.TimeoutExpired):
                try:
                    os.killpg(proc.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
            log.close()
            if not chegou:
                saida = (Path(perfil) / "firefox.log").read_text(
                    encoding="utf-8", errors="replace")[-2000:]
                raise RuntimeError("Firefox não respondeu ao medidor:\n" + saida)
            with servidor.trava:
                dados = servidor.resultado
            if dados is None or "erro" in dados:
                raise RuntimeError(f"bench WebView falhou: {dados}")
            dados["pss_firefox_mb"] = pico_pss[0] / 1024.0
            dados["processos_firefox"] = pico_procs[0]
            execucoes.append(dados)
            shutil.rmtree(perfil, ignore_errors=True)
    finally:
        servidor.shutdown()
        servidor.server_close()

    def minimo(chave: str) -> float:
        return min(e[chave] for e in execucoes)

    return {
        "passo_ms_por_quadro": minimo("passo_ms_por_quadro"),
        "descricao_ms_por_quadro": minimo("descricao_ms_por_quadro"),
        "pintura_ms_por_quadro": minimo("pintura_ms_por_quadro"),
        "quadro_ms_por_quadro": minimo("quadro_ms"),
        "comandos_canvas": execucoes[0]["comandos_canvas"],
        "pss_firefox_mb": min(e["pss_firefox_mb"] for e in execucoes),
        "processos_firefox": execucoes[0].get("processos_firefox"),
        "memoria_js": execucoes[0].get("memoria_js"),
        "navegador": execucoes[0].get("navegador"),
        "execucoes": execucoes,
    }


def main() -> int:
    try:
        compilar()
        puro = medir_puro()
        janela = medir_janela()
        web = medir_web()
    except Exception as erro:
        print(f"bench falhou: {erro}", file=sys.stderr)
        return 1

    tudo = {"puro": puro, "janela": janela, "web": web}
    saida = RAIZ / "build" / "bench" / "resultado.json"
    saida.parent.mkdir(parents=True, exist_ok=True)
    saida.write_text(json.dumps(tudo, indent=2, ensure_ascii=False) + "\n")

    print("Il Engine — mínimo de", RUNS, "execuções")
    print()
    print("NATIVO (Linux/X11, 1024x768, 100 bolhas)")
    print(f"  passo puro ............ {puro['passo_ms_por_quadro']:.4f} ms/quadro"
          f"  ({puro['passo_n']} quadros)")
    print(f"  imagem + nós .......... {puro['imagem_ms_por_quadro']:.4f} ms/quadro"
          f"  ({puro['imagem_n']} imagens)")
    print(f"  nós da quadtree ....... {puro['nos_por_quadro']}")
    print(f"  janela: parede ........ {janela['parede_ms_por_quadro']:.4f} ms/quadro")
    print(f"  janela: CPU ........... {janela['cpu_ms_por_quadro']:.4f} ms/quadro"
          f"  (soma dos threads)")
    print(f"  janela: pico de RSS ... {janela['rss_mb']:.2f} MiB")
    print()
    print("WEBVIEW (Firefox headless, Canvas, 100 bolhas)")
    print(f"  passo (4 teclas) ...... {web['passo_ms_por_quadro']:.4f} ms/quadro")
    print(f"  descrição ............. {web['descricao_ms_por_quadro']:.4f} ms/quadro")
    print(f"  pintura Canvas ........ {web['pintura_ms_por_quadro']:.4f} ms/quadro")
    print(f"  quadro completo ....... {web['quadro_ms_por_quadro']:.4f} ms/quadro")
    print(f"  comandos de Canvas .... {web['comandos_canvas']}")
    print(f"  pico de PSS Firefox ... {web['pss_firefox_mb']:.2f} MiB"
          "  (árvore do navegador; inclui o Firefox)")
    print(f"  processos no pico ..... {web['processos_firefox']}")
    print()
    print("resultado JSON:", saida.relative_to(RAIZ))
    return 0


if __name__ == "__main__":
    sys.exit(main())
