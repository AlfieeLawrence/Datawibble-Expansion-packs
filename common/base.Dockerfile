# syntax=docker/dockerfile:1.7
# Shared base for every pack: Python (the platform's starter and relay run
# `python` + jupyter_client inside the sidecar), duckdb for Parquet exchange,
# the dw-exchange tool, and the generic dwpack-kernel. Never FROM a DataWibble image.
ARG PYTHON_IMAGE=python:3.13.18-slim-trixie

FROM ${PYTHON_IMAGE} AS pydeps
COPY common/requirements.txt /tmp/requirements.txt
RUN python -m pip install --no-cache-dir --no-compile --no-deps --root-user-action=ignore \
      --prefix=/install -r /tmp/requirements.txt \
 && PYTHONPATH=$(echo /install/lib/python3*/site-packages) python -m pip check \
 && find /install -depth \( -name '__pycache__' -o -name 'tests' -o -name 'test' \) -type d -exec rm -rf {} + \
 && find /install -name '*.pyi' -delete

FROM ${PYTHON_IMAGE}
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HOME=/home/pack \
    JUPYTER_PATH=/usr/local/share/jupyter \
    JUPYTER_DATA_DIR=/home/pack/.local/share/jupyter \
    JUPYTER_RUNTIME_DIR=/tmp/jupyter-runtime \
    DW_WORKSPACE=/home/jovyan/work \
    LANG=C.UTF-8
COPY --from=pydeps /install /usr/local
COPY common/dwpack /usr/local/lib/python3.13/site-packages/dwpack
COPY --chmod=0755 common/bin/dw-exchange common/bin/dwpack-kernel /usr/local/bin/
COPY --chmod=0644 common/start-kernel.py /usr/local/share/dwpack/start-kernel.py
COPY --chmod=0755 common/slim.sh /usr/local/sbin/dwpack-slim
COPY common/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/BASE_THIRD_PARTY_NOTICES.md
COPY LICENSE /usr/share/doc/dwpack/LICENSE
# uid 1000 / gid 100 matches the notebook workspace volume's owner, so the sidecar can
# write its connection file and exchange tables there.
RUN useradd --uid 1000 --gid 100 --create-home --home-dir /home/pack --shell /bin/bash pack \
 && mkdir -p /home/jovyan/work /usr/local/share/jupyter/kernels /etc/dwpack \
 && chown -R 1000:100 /home/jovyan \
 && python -m pip uninstall -y --root-user-action=ignore pip setuptools wheel >/dev/null 2>&1 || true \
 && rm -rf /usr/local/lib/python3.13/ensurepip /usr/local/lib/python3.13/idlelib \
           /usr/local/lib/python3.13/pydoc_data /usr/local/lib/python3.13/turtledemo \
           /usr/local/lib/python3.13/lib2to3 /usr/local/lib/python3.13/unittest/test \
 && dwpack-slim \
 && python -c "import jupyter_client, zmq, duckdb, dwpack.exchange, dwpack.kernel" \
 && jupyter kernelspec list >/dev/null
WORKDIR /home/jovyan/work
USER 1000:100
