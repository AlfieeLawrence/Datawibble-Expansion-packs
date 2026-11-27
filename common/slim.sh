#!/bin/sh
# Strip caches and docs from an image layer. Keeps every /usr/share/doc/*/copyright
# file (Debian licence texts that must ship with the binaries).
set -eu
rm -rf /var/lib/apt/lists/* /var/cache/apt/* /var/cache/debconf/*-old /var/log/apt /var/log/dpkg.log \
       /root/.cache /root/.npm /root/.cargo/registry /tmp/* /usr/share/man/* /usr/share/info/* \
       /usr/share/lintian /usr/share/linda /usr/share/bug /usr/share/menu
if [ -d /usr/share/doc ]; then
  find /usr/share/doc -type f ! -name copyright ! -path '/usr/share/doc/dwpack/*' -delete
  find /usr/share/doc -type l -delete
  find /usr/share/doc -mindepth 1 -type d -empty -delete
fi
if [ -d /usr/share/locale ]; then
  find /usr/share/locale -mindepth 1 -maxdepth 1 ! -name 'locale.alias' -exec rm -rf {} +
fi
find / -xdev -depth -name '__pycache__' -type d -exec rm -rf {} + 2>/dev/null || true
