# syntax=docker/dockerfile:1.7
# C++ pack: GNU g++ (C++20) on the shared slim base. g++ is needed at run time
# because every cell is compiled; no recommends, docs or caches.
FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends g++ \
 && dwpack-slim
COPY packs/cpp/client/dw.hpp /opt/dw/cpp/dw.hpp
COPY packs/cpp/runner.json /etc/dwpack/runner.json
COPY packs/cpp/kernel/ /usr/local/share/jupyter/kernels/cpp/
COPY packs/cpp/pack.json /etc/dwpack/pack.json
COPY packs/cpp/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
RUN printf '#include <dw.hpp>\n#include <iostream>\nint main(){ dw::Table t; std::cout << "g++ ok\\n"; }\n' > /tmp/t.cpp \
 && g++ -std=c++20 -I/opt/dw/cpp -o /tmp/t /tmp/t.cpp && /tmp/t && rm -f /tmp/t /tmp/t.cpp \
 && jupyter kernelspec list | grep -qE '^\s+cpp\s'
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "cpp", "--connection", "/home/jovyan/work/.dw/kernels/cpp/kernel.json"]
