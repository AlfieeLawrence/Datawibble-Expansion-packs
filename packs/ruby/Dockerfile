# syntax=docker/dockerfile:1.7
# Ruby pack: Debian's Ruby + the IRuby kernel (ffi-rzmq backend) on the shared slim base.
FROM dwbase AS gems
USER root
RUN apt-get update && apt-get install -y --no-install-recommends ruby ruby-dev build-essential libffi-dev
COPY packs/ruby/gems.txt /tmp/gems.txt
RUN GEM_HOME=/opt/gems gem install --no-document --conservative --minimal-deps $(cat /tmp/gems.txt) \
 && GEM_HOME=/opt/gems gem list \
 && rm -rf /opt/gems/cache /opt/gems/doc /opt/gems/gems/*/ext /opt/gems/gems/*/spec /opt/gems/gems/*/test \
 && find /opt/gems -name '*.o' -delete

FROM dwbase
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends ruby libzmq5 \
 && ln -s "$(ls /usr/lib/*-linux-gnu/libzmq.so.5 | head -n1)" "$(dirname "$(ls /usr/lib/*-linux-gnu/libzmq.so.5 | head -n1)")/libzmq.so" \
 && dwpack-slim
COPY --from=gems /opt/gems /opt/gems
COPY packs/ruby/client/dw.rb /opt/dw/ruby/dw.rb
COPY packs/ruby/kernel/ /usr/local/share/jupyter/kernels/ruby/
COPY packs/ruby/pack.json /etc/dwpack/pack.json
COPY packs/ruby/THIRD_PARTY_NOTICES.md /usr/share/doc/dwpack/THIRD_PARTY_NOTICES.md
ENV GEM_HOME=/opt/gems GEM_PATH=/opt/gems RUBYLIB=/opt/dw/ruby
RUN ruby -e 'require "dw"; require "iruby"; require "ffi-rzmq"; puts RUBY_DESCRIPTION' \
 && jupyter kernelspec list | grep -qE '^\s+ruby\s' \
 && dwpack-slim
USER 1000:100
WORKDIR /home/jovyan/work
CMD ["python", "/usr/local/share/dwpack/start-kernel.py", "--kernel", "ruby", "--connection", "/home/jovyan/work/.dw/kernels/ruby/kernel.json"]
