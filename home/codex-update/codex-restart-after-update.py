import json
import os
from pathlib import Path
import select
import shutil
import signal
import socket
import struct
import subprocess
import time

cli = shutil.which("codex")
daemon = [cli, "app-server", "daemon"]


def versions():
    return json.loads(subprocess.check_output([*daemon, "version"]))


def restart(info):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.connect(info["socketPath"])
        pid, uid, _ = struct.unpack("3i", connection.getsockopt(
            socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    with os.fdopen(os.pidfd_open(pid), "rb", buffering=0) as process:
        args = Path(f"/proc/{pid}/cmdline").read_bytes().decode().split("\0")[:-1]
        if uid != os.getuid() or Path(args[0]).name != "codex":
            raise SystemExit("Unexpected Codex socket owner")
        if args[0] == info.get("managedCodexPath"):
            subprocess.run([*daemon, "restart"], check=True)
            return
        if args[1:] not in (["app-server", "--listen", "unix://"],
                            ["-c", "features.code_mode_host=true", "app-server", "--listen", "unix://"]):
            raise SystemExit("Unknown app-server arguments. Restart manually.")
        poll = select.poll()
        poll.register(process, select.POLLIN)
        signal.pidfd_send_signal(process.fileno(), signal.SIGTERM)
        if not poll.poll(10000):
            signal.pidfd_send_signal(process.fileno(), signal.SIGKILL)
            if not poll.poll(5000):
                raise SystemExit("Old Codex server did not exit")
    log = Path(info["socketPath"]).parent / "app-server.log"
    with log.open("ab") as output:
        subprocess.Popen([cli, *args[1:]], cwd=Path.home(), start_new_session=True,
                         stdin=subprocess.DEVNULL, stdout=output, stderr=output)


info = versions()
if info.get("appServerVersion") and info["appServerVersion"] != info["cliVersion"]:
    print("Restarting Codex app-server...", flush=True)
    restart(info)
    for _ in range(30):
        time.sleep(0.3)
        try:
            if versions().get("appServerVersion") == info["cliVersion"]:
                print("Codex app-server", info["cliVersion"])
                break
        except subprocess.CalledProcessError:
            continue
    else:
        raise SystemExit("Could not verify updated Codex app-server")
