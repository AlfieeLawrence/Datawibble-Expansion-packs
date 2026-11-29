# syntax=docker/dockerfile:1.7
# Scala pack: the Almond kernel (Scala 2.13) installed with coursier, its artifacts
# pre-fetched into the user's coursier cache so it starts offline, on a jlink-trimmed
# Temurin 21 runtime. Shares the Java pack's dw shim (dwpack.Dw).
# Temurin 21.0.13: the .1 respin is only published for amd64, so each arch pins its own
# build (the same pair the upstream 21-jdk-noble tag points at).
ARG JDK_IMAGE_AMD64=eclipse-temurin:21.0.13.1_2-jdk-noble
ARG JDK_IMAGE_ARM64=eclipse-temurin:21.0.13_9-jdk-noble
ARG COURSIER_VERSION=v2.1.27
ARG COURSIER_SHA256=3ca246c74dd46225cc9c1e708a06a50529aa0b554cd5bff93324bf5e6fe065a6
ARG ALMOND_VERSION=0.14.5
ARG SCALA_VERSION=2.13.18

FROM ${JDK_IMAGE_AMD64} AS jdk-amd64
FROM ${JDK_IMAGE_ARM64} AS jdk-arm64
FROM jdk-${TARGETARCH} AS jdk
ARG COURSIER_VERSION
ARG COURSIER_SHA256
ARG ALMOND_VERSION
ARG SCALA_VERSION
RUN jlink --add-modules java.se,jdk.unsupported,jdk.zipfs,jdk.crypto.ec,jdk.management,jdk.jdi,jdk.httpserver,jdk.net \
      --strip-debug --no-man-pages --no-header-files --compress=zip-6 --output /opt/jre
COPY packs/java/client /src
RUN mkdir -p /out/classes /opt/dw/java \
 && javac --release 11 -d /out/classes /src/dwpack/Dw.java \
 && jar --create --file /opt/dw/java/dw.jar -C /out/classes .
ADD --checksum=sha256:${COURSIER_SHA256} --chmod=0755 https://github.com/coursier/coursier/releases/download/${COURSIER_VERSION}/coursier /usr/local/bin/coursier
# Same cache path the kernel uses at run time (HOME=/home/pack).
ENV COURSIER_CACHE=/home/pack/.cache/coursier/v1
RUN coursier launch --use-bootstrap "almond:${ALMOND_VERSION}" --scala "${SCALA_VERSION}" -- \
      --install --force --id scala --display-name "Scala ${SCALA_VERSION} (Almond)" \
      --jupyter-path /usr/local/share/jupyter/kernels \
 && mkdir -p /opt/dw/scala \
 && coursier fetch --classpath "org.scala-lang:scala-compiler:${SCALA_VERSION}" > /opt/dw/scala/compiler.classpath \
 && cat /usr/local/share/jupyter/kernels/scala/kernel.json
RUN (java -jar /usr/local/share/jupyter/kernels/scala/launcher.jar --help 2>&1 || true) | grep -iE 'class-path|predef|extra' || true

FROM dwbase
USER root
COPY --from=jdk /opt/jre /opt/java
COPY --from=jdk /opt/dw /opt/dw
COPY --from=jdk /usr/local/share/jupyter/kernels/scala /usr/local/share/jupyter/kernels/scala
COPY --from=jdk --chown=1000:100 /home/pack/.cache/coursier /home/pack/.cache/coursier
COPY --chmod=0755 packs/scala/client/dw-scala-run /usr/local/bin/dw-scala-run
COPY --chmod=0755 common/dw-kernel-hb /usr/local/bin/dw-kernel-hb
COPY packs/scala/pack.json /etc/dwpack/pack.json
COPY packs/scala/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV JAVA_HOME=/opt/java \
    PATH=/opt/java/bin:$PATH \
    COURSIER_CACHE=/home/pack/.cache/coursier/v1
RUN python - <<'PY'
import json
p = "/usr/local/share/jupyter/kernels/scala/kernel.json"
k = json.load(open(p))
argv = k["argv"]
argv[0] = "/opt/java/bin/java"
if "--extra-class-path" not in argv:
    argv += ["--extra-class-path", "/opt/dw/java/dw.jar"]
# Bind on 0.0.0.0 and answer the heartbeat while the JVM starts: see common/dw-kernel-hb.
k["argv"] = ["/usr/local/bin/dw-kernel-hb", "{connection_file}", "--"] + argv
json.dump(k, open(p, "w"), indent=2)
print(json.dumps(k))
PY
RUN printf 'println("scala run ok " + classOf[dwpack.Dw].getName)\n' > /tmp/t.scala \
 && su pack -s /bin/sh -c 'dw-scala-run /tmp/t.scala' && rm /tmp/t.scala \
 && chmod -R a+rX /usr/local/share/jupyter /opt/dw \
 && jupyter kernelspec list | grep -qE '^\s+scala\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "scala", "--connection", "/home/jovyan/work/.dw/kernels/scala/kernel.json"]
