FROM debian:bookworm-slim

WORKDIR /app

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        fortune-mod \
        cowsay \
        netcat-openbsd \
        dos2unix \
        ca-certificates && \
    rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}"

COPY wisecow.sh .

RUN dos2unix wisecow.sh && \
    chmod +x wisecow.sh

EXPOSE 4499

CMD ["./wisecow.sh"]   