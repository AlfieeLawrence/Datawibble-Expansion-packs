"""dwpack-kernel: a small Jupyter kernel that runs each cell with a real toolchain.

Used for languages that have no maintained, slim Jupyter kernel (C, C++, PHP,
Swift, shell). Each cell is written to a file and run with the commands in a
JSON config, streaming stdout/stderr back as Jupyter ``stream`` messages.
Cells do not share variables (each cell is a whole program); share data
through ``dw-exchange`` / the language shim instead.

    dwpack-kernel --config /etc/dwpack/runner.json -f {connection_file}

Config keys:
    language, language_version, display_name, file_extension, mimetype,
    codemirror_mode, pygments_lexer   -> kernel_info language_info
    steps          list of argv lists; "{file}", "{dir}", "{exe}" are substituted
    transform      optional: "c-main", "cpp-main", "php-open-tag"
    prelude        optional file whose text is prepended to every cell
    default_includes  list of header lines added when "c-main"/"cpp-main" wraps a cell
    banner         text for kernel_info
    env            extra environment for the steps
"""

from __future__ import annotations

import argparse
import json
import os
import queue
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path
from typing import Any

import zmq
from jupyter_client.session import Session

PROTOCOL_VERSION = "5.3"
_MAIN = re.compile(r"\bmain\s*\(")


def _transform(code: str, cfg: dict[str, Any]) -> str:
    kind = cfg.get("transform")
    prelude = ""
    if cfg.get("prelude"):
        prelude = Path(cfg["prelude"]).read_text(encoding="utf-8") + "\n"
    if kind in ("c-main", "cpp-main") and not _MAIN.search(code):
        head, body = [], []
        for line in code.splitlines():
            (head if line.lstrip().startswith("#") or line.lstrip().startswith("using namespace") else body).append(line)
        includes = list(cfg.get("default_includes") or [])
        code = "\n".join(includes + head) + "\nint main(void) {\n" + "\n".join(body) + "\nreturn 0;\n}\n"
        if kind == "cpp-main":
            code = code.replace("int main(void)", "int main()")
    elif kind in ("c-main", "cpp-main"):
        code = "\n".join(list(cfg.get("default_includes") or [])) + "\n" + code
    elif kind == "php-open-tag" and not code.lstrip().startswith("<?"):
        code = "<?php\n" + code
    return prelude + code


class Kernel:
    def __init__(self, cfg: dict[str, Any], conn: dict[str, Any]):
        self.cfg = cfg
        self.conn = conn
        key = conn.get("key", "")
        self.session = Session(key=key.encode() if isinstance(key, str) else key,
                               signature_scheme=conn.get("signature_scheme", "hmac-sha256"),
                               username="kernel")
        self.ctx = zmq.Context.instance()
        transport, ip = conn.get("transport", "tcp"), conn.get("ip", "0.0.0.0")

        def bind(kind: int, port_key: str) -> zmq.Socket:
            s = self.ctx.socket(kind)
            s.linger = 1000
            s.bind(f"{transport}://{ip}:{conn[port_key]}")
            return s

        self.shell = bind(zmq.ROUTER, "shell_port")
        self.control = bind(zmq.ROUTER, "control_port")
        self.stdin = bind(zmq.ROUTER, "stdin_port")
        self.iopub = bind(zmq.PUB, "iopub_port")
        self.hb = bind(zmq.REP, "hb_port")
        threading.Thread(target=self._heartbeat, daemon=True).start()
        self.execution_count = 0
        self.proc: subprocess.Popen | None = None
        self.running = True
        self.workdir = Path(tempfile.mkdtemp(prefix="dwpack-kernel-"))

    def _heartbeat(self) -> None:
        while True:
            try:
                msg = self.hb.recv()
                self.hb.send(msg)
            except zmq.ZMQError:
                return

    # --- messaging helpers ---------------------------------------------------------------
    def pub(self, msg_type: str, content: dict[str, Any], parent: dict[str, Any] | None) -> None:
        self.session.send(self.iopub, msg_type, content, parent=parent, ident=f"kernel.{msg_type}".encode())

    def status(self, state: str, parent: dict[str, Any] | None) -> None:
        self.pub("status", {"execution_state": state}, parent)

    def language_info(self) -> dict[str, Any]:
        c = self.cfg
        return {
            "name": c["language"],
            "version": c.get("language_version", ""),
            "mimetype": c.get("mimetype", "text/plain"),
            "file_extension": c.get("file_extension", ".txt"),
            "pygments_lexer": c.get("pygments_lexer", c["language"]),
            "codemirror_mode": c.get("codemirror_mode", c["language"]),
        }

    # --- handlers --------------------------------------------------------------------------
    def kernel_info(self, msg: dict[str, Any]) -> dict[str, Any]:
        return {
            "status": "ok",
            "protocol_version": PROTOCOL_VERSION,
            "implementation": "dwpack-kernel",
            "implementation_version": "1.0.0",
            "language_info": self.language_info(),
            "banner": self.cfg.get("banner", self.cfg.get("display_name", "")),
            "help_links": [],
            "debugger": False,
        }

    def execute(self, sock: zmq.Socket, ident: list[bytes], msg: dict[str, Any]) -> dict[str, Any]:
        content = msg.get("content") or {}
        code = content.get("code", "")
        silent = bool(content.get("silent"))
        if not silent and content.get("store_history", True):
            self.execution_count += 1
        self.pub("execute_input", {"code": code, "execution_count": self.execution_count}, msg)
        if not code.strip():
            return {"status": "ok", "execution_count": self.execution_count, "payload": [], "user_expressions": {}}
        src = self.workdir / f"cell{self.cfg.get('file_extension', '.txt')}"
        exe = self.workdir / "cell.out"
        src.write_text(_transform(code, self.cfg), encoding="utf-8")
        env = {**os.environ, **{k: str(v) for k, v in (self.cfg.get("env") or {}).items()}}
        cwd = os.getenv("DW_WORKSPACE") or ("/home/jovyan/work" if Path("/home/jovyan/work").is_dir() else os.getcwd())
        for step in self.cfg["steps"]:
            argv = [a.replace("{file}", str(src)).replace("{dir}", str(self.workdir)).replace("{exe}", str(exe)) for a in step]
            code_rc, interrupted = self._run(argv, env, cwd, msg, silent)
            if interrupted:
                return self._error("KeyboardInterrupt", "interrupted", msg)
            if code_rc != 0:
                return self._error("ExitCode", f"{Path(argv[0]).name} exited with status {code_rc}", msg)
        return {"status": "ok", "execution_count": self.execution_count, "payload": [], "user_expressions": {}}

    def _error(self, ename: str, evalue: str, parent: dict[str, Any]) -> dict[str, Any]:
        self.pub("error", {"ename": ename, "evalue": evalue, "traceback": [f"{ename}: {evalue}"]}, parent)
        return {"status": "error", "execution_count": self.execution_count,
                "ename": ename, "evalue": evalue, "traceback": [f"{ename}: {evalue}"]}

    def _run(self, argv: list[str], env: dict[str, str], cwd: str, parent: dict[str, Any], silent: bool) -> tuple[int, bool]:
        try:
            proc = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE, stdin=subprocess.DEVNULL,
                                    env=env, cwd=cwd, start_new_session=True)
        except FileNotFoundError as exc:
            if not silent:
                self.pub("stream", {"name": "stderr", "text": f"{exc}\n"}, parent)
            return 127, False
        self.proc = proc
        out: queue.Queue = queue.Queue()

        def pump(stream, name: str) -> None:
            for chunk in iter(lambda: stream.readline(), b""):
                out.put((name, chunk.decode("utf-8", "replace")))
            out.put((name, None))

        threading.Thread(target=pump, args=(proc.stdout, "stdout"), daemon=True).start()
        threading.Thread(target=pump, args=(proc.stderr, "stderr"), daemon=True).start()
        open_streams, interrupted = 2, False
        poller = zmq.Poller()
        poller.register(self.control, zmq.POLLIN)
        while open_streams or proc.poll() is None:
            try:
                while True:
                    name, text = out.get_nowait()
                    if text is None:
                        open_streams -= 1
                    elif not silent:
                        self.pub("stream", {"name": name, "text": text}, parent)
            except queue.Empty:
                pass
            if dict(poller.poll(50)).get(self.control):
                if self._handle(self.control, during_execution=True) == "interrupt":
                    interrupted = True
                    self._kill(proc)
            if not self.running:
                self._kill(proc)
                break
        rc = proc.wait()
        self.proc = None
        return rc, interrupted

    @staticmethod
    def _kill(proc: subprocess.Popen) -> None:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass

    def _handle(self, sock: zmq.Socket, during_execution: bool = False) -> str | None:
        ident, msg = self.session.recv(sock, mode=0)
        if msg is None:
            return None
        mtype = msg["header"]["msg_type"]
        result = None
        if during_execution and sock is self.control and mtype not in ("interrupt_request", "shutdown_request", "kernel_info_request"):
            return None
        self.status("busy", msg)
        try:
            if mtype == "kernel_info_request":
                reply = self.kernel_info(msg)
            elif mtype == "execute_request":
                reply = self.execute(sock, ident, msg)
            elif mtype == "is_complete_request":
                reply = {"status": "complete"}
            elif mtype == "complete_request":
                pos = (msg.get("content") or {}).get("cursor_pos", 0)
                reply = {"status": "ok", "matches": [], "cursor_start": pos, "cursor_end": pos, "metadata": {}}
            elif mtype == "inspect_request":
                reply = {"status": "ok", "found": False, "data": {}, "metadata": {}}
            elif mtype == "history_request":
                reply = {"status": "ok", "history": []}
            elif mtype == "comm_info_request":
                reply = {"status": "ok", "comms": {}}
            elif mtype == "interrupt_request":
                reply = {"status": "ok"}
                result = "interrupt"
            elif mtype == "shutdown_request":
                reply = {"status": "ok", "restart": bool((msg.get("content") or {}).get("restart"))}
                self.running = False
            else:
                reply = None
            if reply is not None:
                self.session.send(sock, mtype.replace("_request", "_reply"), reply, parent=msg, ident=ident)
        finally:
            self.status("idle", msg)
        return result

    def serve(self) -> None:
        self.status("starting", None)
        poller = zmq.Poller()
        for s in (self.shell, self.control, self.stdin):
            poller.register(s, zmq.POLLIN)
        while self.running:
            for sock, _ in poller.poll(500):
                if sock is self.stdin:
                    sock.recv_multipart()  # no input_request support; drop
                    continue
                self._handle(sock)
        shutil.rmtree(self.workdir, ignore_errors=True)
        time.sleep(0.2)


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(prog="dwpack-kernel")
    p.add_argument("--config", required=True)
    p.add_argument("-f", "--connection-file", required=True)
    a = p.parse_args(argv)
    cfg = json.loads(Path(a.config).read_text(encoding="utf-8"))
    conn = json.loads(Path(a.connection_file).read_text(encoding="utf-8"))
    signal.signal(signal.SIGINT, signal.SIG_IGN)
    Kernel(cfg, conn).serve()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
