# syntax=docker/dockerfile:1.7
# R pack: Debian's R (r-base-core) + IRkernel, on the shared slim base.
# R packages are compiled in a build stage (needs r-base-dev, libzmq headers)
# from a dated CRAN snapshot so the versions are fixed.
ARG CRAN_SNAPSHOT=https://packagemanager.posit.co/cran/2026-11-01

FROM dwbase AS rlibs
ARG CRAN_SNAPSHOT
ENV CRAN_SNAPSHOT=${CRAN_SNAPSHOT}
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends r-base-dev libzmq3-dev pkg-config
COPY packs/r/r-packages.txt /tmp/r-packages.txt
RUN mkdir -p /opt/rlib \
 && Rscript -e 'pk <- read.table("/tmp/r-packages.txt", col.names = c("pkg", "ver"), stringsAsFactors = FALSE); \
      options(repos = c(CRAN = Sys.getenv("CRAN_SNAPSHOT")), Ncpus = parallel::detectCores()); \
      install.packages(pk$pkg, lib = "/opt/rlib", INSTALL_opts = c("--no-docs", "--no-html", "--no-help", "--no-demo", "--strip")); \
      got <- installed.packages(lib.loc = "/opt/rlib")[, "Version"]; \
      bad <- pk$pkg[got[pk$pkg] != pk$ver | is.na(got[pk$pkg])]; \
      if (length(bad)) { print(got); stop("version drift: ", paste(bad, collapse = ", ")) }; \
      extra <- setdiff(names(got), pk$pkg); if (length(extra)) stop("unpinned dependency: ", paste(extra, collapse = ", "))' \
 && rm -rf /opt/rlib/*/doc /opt/rlib/*/help /opt/rlib/*/html /opt/rlib/*/tests /opt/rlib/*/examples


FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends r-base-core libzmq5 \
 && dwpack-slim
COPY --from=rlibs /opt/rlib /usr/local/lib/R/site-library
COPY packs/r/client/dw.R /opt/dw/r/dw.R
COPY packs/r/pack.json /etc/dwpack/pack.json
COPY packs/r/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
RUN printf '\n# DataWibble pack shim\nlocal({ e <- attach(NULL, name = "dw"); sys.source("/opt/dw/r/dw.R", envir = e) })\n' >> /etc/R/Rprofile.site \
 && Rscript -e 'IRkernel::installspec(name = "ir", displayname = "R", user = FALSE, prefix = "/usr/local")' \
 && Rscript -e 'stopifnot(exists("dw_read")); cat(R.version.string, "\n")' \
 && jupyter kernelspec list | grep -qE '^\s+ir\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "ir", "--connection", "/home/jovyan/work/.dw/kernels/r/kernel.json"]
