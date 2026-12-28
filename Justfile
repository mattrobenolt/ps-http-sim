# ps-http-sim tasks. just is a command runner, not a build system.

app := "ps-http-sim"
gomod := "github.com/mattrobenolt/" + app
bin := "bin"

TEST_FLAGS := "--packages=./... --format testname"

# Prefer goreleaser from the devShell; fall back to the pinned version.
goreleaser := ```

    if command -v goreleaser >/dev/null 2>&1; then
      echo goreleaser
    else
      echo "go run github.com/goreleaser/goreleaser/v2@v2.20.7"
    fi
    ```

default:
    @just --list

# Build ps-http-sim into bin/
build: _bin
    env GOBIN="{{ justfile_directory() }}/bin" go install -ldflags "-s -w" -trimpath {{ gomod }}

# Alias for build
all: build

# Create bin/
[private]
_bin:
    mkdir -p {{ bin }}

# Remove build output
clean: clean-bin clean-dist

# Remove bin/
clean-bin:
    rm -rf {{ bin }}

# Remove dist/
clean-dist:
    rm -rf dist

# Run ps-http-sim against a local MySQL with development flags
run: build
    {{ bin }}/{{ app }} \
        -listen-addr=127.0.0.1 \
        -listen-port=8080 \
        -log-level=debug \
        -mysql-addr=127.0.0.1 \
        -mysql-port=3306 \
        -mysql-idle-timeout=5s \
        -mysql-no-pass \
        -mysql-max-rows=1000 \
        -mysql-dbname=mysql \
        -mysql-listen-port=3309

# Build the local Docker image
docker:
    docker buildx build --target=local --rm -t {{ app }} .

# Run a local MySQL 8.0 container
run-mysql:
    docker run -it --rm --name {{ app }}-mysqld -e MYSQL_ALLOW_EMPTY_PASSWORD="true" -e MYSQL_ROOT_PASSWORD="" -p 127.0.0.1:3306:3306 mysql:8.0.46

# Publish a release with goreleaser. Set DRYRUN=1 for a local snapshot.
publish:
    #!/usr/bin/env bash
    set -euo pipefail
    args=(release --clean)
    if [[ -n "${DRYRUN:-}" ]]; then
      args+=(--snapshot)
    fi
    {{ goreleaser }} "${args[@]}"

# Format Go code
fmt: fmt-go

# Format Go code with golangci-lint
fmt-go:
    golangci-lint fmt

# Run linter
lint:
    golangci-lint run --show-stats

# Run tests
test:
    gotestsum {{ TEST_FLAGS }}

# Run tests with race detector
test-race:
    gotestsum {{ TEST_FLAGS }} -- -race

# Run tests in watch mode
test-watch:
    gotestsum --watch {{ TEST_FLAGS }}

# Start documentation server
docs:
    go doc -http
