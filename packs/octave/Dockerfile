# syntax=docker/dockerfile:1.7
# Octave pack: Debian's GNU Octave (command-line use) + octave_kernel (metakernel).
# Python deps are pinned in requirements.txt and checked with pip check.
ARG PY_IMAGE=python:3.13.18-slim-trixie

FROM ${PY_IMAGE} AS pydeps
COPY common/requirements.txt /tmp/base.txt
COPY packs/octave/requirements.txt /tmp/octave.txt
RUN pip install --no-cache-dir --no-compile --no-deps -r /tmp/base.txt \
 && pip install --no-cache-dir --no-compile --no-deps --prefix=/install -r /tmp/octave.txt \
 && PYTHONPATH=/install/lib/python3.13/site-packages python -m pip check \
 && find /install -name __pycache__ -prune -exec rm -rf {} + \
 && rm -rf /install/lib/python3.13/site-packages/debugpy/_vendored/pydevd/pydevd_attach_to_process/*win* \
           /install/lib/python3.13/site-packages/debugpy/_vendored/pydevd/pydevd_attach_to_process/*mac*

FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends octave \
 && dwpack-slim
COPY --from=pydeps /install /usr/local
COPY packs/octave/client /opt/dw/octave
COPY packs/octave/kernel/kernel.json /usr/local/share/jupyter/kernels/octave/kernel.json
COPY packs/octave/pack.json /etc/dwpack/pack.json
COPY packs/octave/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV OCTAVE_PATH=/opt/dw/octave \
    OCTAVE_EXECUTABLE=octave-cli
RUN octave-cli --no-gui --quiet --eval 'disp(version()); assert(exist("dw_read") == 2)' \
 && python -c "import octave_kernel, metakernel, ipykernel; print('octave_kernel', octave_kernel.__version__)" \
 && jupyter kernelspec list | grep -qE '^\s+octave\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "octave", "--connection", "/home/jovyan/work/.dw/kernels/octave/kernel.json"]
