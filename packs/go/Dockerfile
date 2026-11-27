# syntax=docker/dockerfile:1.7
# Go pack: the Go toolchain + the GoNB kernel (and goimports + gopls, which GoNB uses).
# GOROOT tests/testdata/docs are removed. The dw shim is served from a local file
# module proxy, so `import "dwpack.dev/dw"` works offline.
ARG GO_VERSION=1.27.4
ARG GONB_VERSION=v0.11.5
ARG XTOOLS_VERSION=v0.53.0
ARG GOPLS_VERSION=v0.24.0

FROM golang:${GO_VERSION}-trixie AS gotools
ARG GONB_VERSION
ARG XTOOLS_VERSION
ARG GOPLS_VERSION
ENV CGO_ENABLED=0 GOFLAGS=-trimpath
RUN go install "github.com/janpfeifer/gonb@${GONB_VERSION}" \
 && go install "golang.org/x/tools/cmd/goimports@${XTOOLS_VERSION}" \
 && go install -ldflags="-s -w" "golang.org/x/tools/gopls@${GOPLS_VERSION}" \
 && cd /usr/local/go \
 && rm -rf test doc api misc/cgo misc/ios misc/wasm lib/wasm pkg/obj \
 && find src -type d -name testdata -prune -exec rm -rf {} + \
 && find src -name '*_test.go' -delete \
 && go version

FROM dwbase
USER root
COPY --from=gotools /usr/local/go /usr/local/go
COPY --from=gotools /go/bin/gonb /go/bin/goimports /go/bin/gopls /usr/local/bin/
COPY packs/go/client/dw /opt/dw/go/dw
COPY packs/go/mkproxy.py /tmp/mkproxy.py
COPY packs/go/pack.json /etc/dwpack/pack.json
COPY packs/go/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV PATH=/usr/local/go/bin:/home/pack/go/bin:$PATH \
    GOPATH=/home/pack/go \
    GOCACHE=/home/pack/.cache/go-build \
    GOTOOLCHAIN=local \
    GOTELEMETRY=off \
    GOPROXY=file:///opt/dw/go/proxy,https://proxy.golang.org,direct \
    GONOSUMDB=dwpack.dev \
    GOFLAGS=-mod=mod
RUN python /tmp/mkproxy.py /opt/dw/go/dw /opt/dw/go/proxy v1.0.0 && rm /tmp/mkproxy.py \
 && JUPYTER_DATA_DIR=/usr/local/share/jupyter gonb --install --logtostderr \
 && cat /usr/local/share/jupyter/kernels/gonb/kernel.json \
 && mkdir -p /tmp/gocheck && cd /tmp/gocheck \
 && printf 'package main\nimport ("fmt"; "dwpack.dev/dw")\nfunc main(){ _ = dw.Read; fmt.Println("go ok") }\n' > main.go \
 && go mod init gocheck >/dev/null 2>&1 && go get dwpack.dev/dw@v1.0.0 && go run . \
 && cd / && rm -rf /tmp/gocheck /home/pack/go /home/pack/.cache \
 && jupyter kernelspec list | grep -qE '^\s+gonb\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "gonb", "--connection", "/home/jovyan/work/.dw/kernels/go/kernel.json"]
