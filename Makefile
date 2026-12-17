.PHONY: up down run fmt check test lint verify
up:
	docker compose up -d

down:
	docker compose down

run:
	cargo run

fmt:
	cargo fmt --all

check:
	cargo check --all-targets

test:
	cargo test --all-targets

lint:
	cargo clippy --all-targets -- -D warnings

verify: fmt check test lint
