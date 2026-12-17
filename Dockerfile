# Build stage
FROM rust:1.85-bookworm AS builder
WORKDIR /app
ENV CARGO_BUILD_JOBS=2
COPY Cargo.toml ./
COPY src ./src
COPY migrations ./migrations
RUN cargo build --release

# Runtime stage
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libssl3 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 --create-home black
WORKDIR /app
COPY --from=builder /app/target/release/black-backend /usr/local/bin/black-backend
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/black-backend"]
