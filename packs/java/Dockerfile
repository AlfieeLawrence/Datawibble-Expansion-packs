# syntax=docker/dockerfile:1.7
# Java pack: JJava (JShell-based Jupyter kernel) on a jlink-trimmed Temurin 21 runtime
# that keeps the compiler and JShell modules (needed for cells and `java File.java`).
# Temurin 21.0.13: the .1 respin is only published for amd64, so each arch pins its own
# build (the same pair the upstream 21-jdk-noble tag points at).
ARG JDK_IMAGE_AMD64=eclipse-temurin:21.0.13.1_2-jdk-noble
ARG JDK_IMAGE_ARM64=eclipse-temurin:21.0.13_9-jdk-noble
ARG JJAVA_VERSION=1.0-a8
ARG JJAVA_SHA256=1c58fd09720578aec57321d812f613f1a133634cee783b01a02acfac9497ee82

FROM ${JDK_IMAGE_AMD64} AS jdk-amd64
FROM ${JDK_IMAGE_ARM64} AS jdk-arm64
FROM jdk-${TARGETARCH} AS jdk
ARG JJAVA_VERSION
ARG JJAVA_SHA256
RUN jlink --add-modules java.se,jdk.jshell,jdk.compiler,jdk.jdi,jdk.jdwp.agent,jdk.unsupported,jdk.zipfs,jdk.crypto.ec,jdk.management,jdk.attach,jdk.httpserver,jdk.net \
      --strip-debug --no-man-pages --no-header-files --compress=zip-6 --output /opt/jre
COPY packs/java/client /src
RUN mkdir -p /out/classes /opt/dw/java \
 && javac --release 11 -d /out/classes /src/dwpack/Dw.java \
 && jar --create --file /opt/dw/java/dw.jar -C /out/classes . \
 && cp /src/dwpack/Dw.java /opt/dw/java/Dw.java
ADD --checksum=sha256:${JJAVA_SHA256} https://github.com/dflib/jjava/releases/download/${JJAVA_VERSION}/jjava-${JJAVA_VERSION}-kernelspec.zip /tmp/jjava.zip
RUN apt-get update && apt-get install -y --no-install-recommends unzip \
 && mkdir -p /out/kernel && unzip -q /tmp/jjava.zip -d /out/kernel

FROM dwbase
USER root
COPY --from=jdk /opt/jre /opt/java
COPY --from=jdk /opt/dw/java /opt/dw/java
COPY --from=jdk /out/kernel /usr/local/share/jupyter/kernels/java
COPY packs/java/pack.json /etc/dwpack/pack.json
COPY packs/java/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV JAVA_HOME=/opt/java \
    PATH=/opt/java/bin:$PATH \
    JJAVA_CLASSPATH=/opt/dw/java/dw.jar \
    CLASSPATH=/opt/dw/java/dw.jar \
    JJAVA_COMPILER_OPTS="-Xlint:none"
RUN python - <<'PY'
import json
p = "/usr/local/share/jupyter/kernels/java/kernel.json"
k = json.load(open(p))
k["argv"][0] = "/opt/java/bin/java"
k["display_name"] = "Java 21 (JJava)"
k.setdefault("env", {})["JJAVA_CLASSPATH"] = "/opt/dw/java/dw.jar"
json.dump(k, open(p, "w"), indent=2)
PY
RUN java -version \
 && printf 'public class T { public static void main(String[] a) { System.out.println(dwpack.Dw.class.getName()); } }\n' > /tmp/T.java \
 && java -cp /opt/dw/java/dw.jar /tmp/T.java && rm /tmp/T.java \
 && jupyter kernelspec list | grep -qE '^\s+java\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "java", "--connection", "/home/jovyan/work/.dw/kernels/java/kernel.json"]
