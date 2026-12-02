FROM golang:1.27.4-alpine3.24@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280 AS build

WORKDIR /src
COPY go.mod ./
RUN go mod download && go mod verify

COPY cmd/ cmd/
COPY internal/ internal/

ARG TARGETOS=linux
ARG TARGETARCH=amd64

# One image, four binaries: every Deployment picks its service with `command`.
RUN for svc in frontend orders payments reports; do \
      CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
        go build -trimpath -buildvcs=false -ldflags="-s -w" -o "/out/${svc}" "./cmd/${svc}" || exit 1; \
    done

FROM gcr.io/distroless/static-debian13:nonroot@sha256:18f4cc26c9ffa7f20a359298be7deadac5c607c8e03a02b8119f1a5fc2f82c99

LABEL org.opencontainers.image.source="https://github.com/ahmedelgmal310/zero-trust-service-mesh" \
      org.opencontainers.image.title="zt-shop" \
      org.opencontainers.image.description="frontend, orders, payments and reports demo services for the zero-trust mesh" \
      org.opencontainers.image.licenses="MIT"

COPY --from=build /out/ /usr/local/bin/
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/frontend"]
