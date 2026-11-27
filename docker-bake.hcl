# docker buildx bake file. scripts/build.sh sets tags/platforms/cache per pack.
#   docker buildx bake -f docker-bake.hcl r --set r.tags=kernel-r:1.0.0 --load
# Every pack builds FROM the shared "dwbase" stage (Python + jupyter_client + dw-exchange),
# so all packs on a node share those layers.

variable "PACKS" {
  default = ["c", "cpp", "dotnet", "go", "java", "javascript", "julia", "octave", "php",
             "r", "ruby", "rust", "scala", "swift", "typescript", "webdev"]
}

target "base" {
  context    = "."
  dockerfile = "common/base.Dockerfile"
  tags       = ["dwpack-base:local"]
}

target "pack" {
  name       = id
  matrix     = { id = PACKS }
  context    = "."
  dockerfile = "packs/${id}/Dockerfile"
  contexts   = { dwbase = "target:base" }
  tags       = ["kernel-${id}:dev"]
  labels = {
    "org.opencontainers.image.title"    = "kernel-${id}"
    "org.opencontainers.image.licenses" = "MIT"
    "org.opencontainers.image.description" = "DataWibble language pack sidecar kernel (${id})"
  }
}

group "default" {
  targets = PACKS
}
