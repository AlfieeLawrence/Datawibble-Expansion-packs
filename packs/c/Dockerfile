# syntax=docker/dockerfile:1.7
# C pack: Tiny C Compiler (tcc) + glibc headers on the shared slim base.
# Each cell is compiled in memory and run (`tcc -run`), so there is no gcc/binutils.
FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends tcc libc6-dev \
 && dwpack-slim
COPY packs/c/client/dw.h /opt/dw/c/dw.h
COPY packs/c/runner.json /etc/dwpack/runner.json
COPY packs/c/kernel/ /usr/local/share/jupyter/kernels/c/
COPY packs/c/pack.json /etc/dwpack/pack.json
COPY packs/c/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
RUN printf '#include <dw.h>\nint main(void){ puts("tcc ok"); return 0; }\n' > /tmp/t.c \
 && tcc -I/opt/dw/c -lm -run /tmp/t.c && rm -f /tmp/t.c \
 && jupyter kernelspec list | grep -qE '^\s+c\s'
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "c", "--connection", "/home/jovyan/work/.dw/kernels/c/kernel.json"]
