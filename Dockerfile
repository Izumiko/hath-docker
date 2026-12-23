FROM eclipse-temurin:25-jdk-alpine AS jre-builder

RUN $JAVA_HOME/bin/jlink \
      --add-modules java.base,java.net.http,jdk.crypto.ec \
      --strip-debug \
      --no-header-files \
      --no-man-pages \
      --compress=zip-6 \
      --output /custom-jre

ARG HATH_VERSION=1.6.6
ARG HATH_SRC=https://upld.e-hentai.org/hath/HentaiAtHome_${HATH_VERSION}_src.zip

WORKDIR /root
COPY start.sh start.sh
COPY patches patches
COPY apply_patches.sh apply_patches.sh

RUN apk update && apk add --no-cache unzip wget patch && \
    wget ${HATH_SRC}  -O hath.zip && \
    mkdir -p hath && \
    unzip -q hath.zip -d ./hath && \
    sh apply_patches.sh

RUN cd ./hath && mkdir -p build && \
    cd src && find . -type f -name "*.java" -exec printf "%s/%s\n" "$PWD" "{}" \; > ../build/srcfiles.txt && \
    cd .. && javac -Xlint:deprecation,unchecked --release 25 -d ./build "@build/srcfiles.txt" && \
    cd build && jar cvfm HentaiAtHome.jar ../src/hath/base/HentaiAtHome.manifest hath/base && \
    chmod 755 /root/start.sh

FROM alpine:latest

ENV LANG=C.UTF-8 LC_ALL=C.UTF-8
ENV JAVA_HOME=/usr/lib/jvm/custom-jre
ENV PATH="$JAVA_HOME/bin:$PATH"

ENV CLIENT_ID=""
ENV CLIENT_KEY=""

VOLUME /hath

WORKDIR /root

COPY --from=jre-builder /custom-jre /usr/lib/jvm/custom-jre
COPY --from=jre-builder /root/hath/build/HentaiAtHome.jar /root/HentaiAtHome.jar
COPY --from=jre-builder /root/start.sh /root/start.sh

CMD ["/root/start.sh"]
