#!/bin/bash
set -euxo pipefail

# create the environment defined in compose.yml
# and leave it running in the background.
podman compose up --build -d

# show running containers.
podman compose ps

# execute command inside the containers.
podman compose exec -T hello ls -laF /
podman compose exec -T etcd etcd --version
podman compose exec -T etcd etcdctl version
podman compose exec -T etcd etcdctl endpoint health
podman compose exec -T etcd etcdctl put foo bar
podman compose exec -T etcd etcdctl get foo

# get the allocated hello port and create its endpoint url based in
# the CONTAINER_HOST environment variable host.
hello_endpoint="$(
python3 <<'EOF'
import os
import urllib.parse
import subprocess

p = subprocess.Popen(
    ['podman', 'compose', 'port', 'hello', '8888'],
    text=True,
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT)
stdout, stderr = p.communicate()
hello_port = stdout.strip()
if 'CONTAINER_HOST' in os.environ:
    container_host_ip_address = urllib.parse.urlparse(os.environ['CONTAINER_HOST']).netloc.split(':')[0]
    hello_endpoint = f'http://{container_host_ip_address}:{hello_port}'
else:
    hello_endpoint = f'http://127.0.0.1:{hello_port}'
print(hello_endpoint)
EOF
)"
# invoke the hello endpoint twice.
wget -qO- $hello_endpoint
wget -qO- $hello_endpoint

# show logs.
podman compose logs

# destroy the environment.
podman compose down --volumes
