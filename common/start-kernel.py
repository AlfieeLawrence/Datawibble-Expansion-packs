import argparse, json, os, socket, time
from pathlib import Path
from jupyter_client.manager import KernelManager

p = argparse.ArgumentParser()
p.add_argument("--kernel", required=True)
p.add_argument("--connection", required=True)
args = p.parse_args()
path = Path(args.connection)
path.parent.mkdir(parents=True, exist_ok=True)
km = KernelManager(kernel_name=args.kernel)
km.ip = "0.0.0.0"
km.connection_file = str(path)
km.start_kernel()
cfg = json.loads(path.read_text())
cfg["ip"] = os.environ.get("DW_KERNEL_ADVERTISE_IP") or socket.gethostname()
path.write_text(json.dumps(cfg))
os.chmod(path, 0o600)
while True:
    time.sleep(30)
    if not km.is_alive():
        raise SystemExit("kernel died")
