# syntax=docker/dockerfile:1

# glibc on purpose: bundled SQLite and aws-lc-rs build fine on it, and
# distroless/cc brings the CA certificates needed to reach the OIDC provider.
FROM rust:1-trixie@sha256:df62ac7989cb1de3fe91497ed50fdb5148534baafcb75bdabef0a5f7b965f7a2 AS build
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY crates crates
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked -p mnemograph \
    && install -D target/release/mnemograph /out/mnemograph \
    && strip /out/mnemograph \
    && install -d -m 700 -o 65532 -g 65532 /out/data

FROM gcr.io/distroless/cc-debian13:nonroot@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd
COPY --from=build /out/mnemograph /usr/local/bin/mnemograph
COPY --from=build --chown=65532:65532 /out/data /data
ENV MNEMOGRAPH_DB=/data/mnemograph.db \
    MNEMOGRAPH_LISTEN=0.0.0.0:8080
VOLUME /data
WORKDIR /data
EXPOSE 8080
USER 65532:65532
ENTRYPOINT ["/usr/local/bin/mnemograph"]
CMD ["serve"]
