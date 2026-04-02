FROM golang:1.22-alpine AS builder

RUN apk add --no-cache gcc musl-dev linux-headers git

WORKDIR /build
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN go build -ldflags="-s -w" -o /chainforge ./cmd/chainforge

# Runtime image — ultra-lightweight
FROM alpine:3.19
RUN apk add --no-cache ca-certificates

COPY --from=builder /chainforge /usr/local/bin/chainforge

EXPOSE 8545 8546 30303 30303/udp

ENTRYPOINT ["chainforge"]
CMD ["run", "--config", "/config/chain.json", "--datadir", "/data"]
