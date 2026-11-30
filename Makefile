.PHONY: build test test-race run docker-up docker-down docker-build docker-ps docker-logs

build:
	cd backend && mkdir -p bin && go build -o bin/enterprise-im-server ./cmd/server

test:
	cd backend && go test -v ./...

test-race:
	cd backend && go test -race -v ./...

run:
	cd backend && go run ./cmd/server

docker-up:
	docker compose up -d --build

docker-down:
	docker compose down

docker-build:
	docker compose build

docker-ps:
	docker compose ps

docker-logs:
	docker compose logs -f --tail=100
