# SPDX-FileCopyrightText: Contributors to the Gardener project
#
# SPDX-License-Identifier: Apache-2.0

############# builder
FROM --platform=$BUILDPLATFORM golang:1.27.5@sha256:ccd523e6cd65ed286bca5101102192dae1e801ee758c6a9cc4fe2555664e460c AS builder

WORKDIR /go/src/github.com/gardener/gardener-extension-shoot-networking-problemdetector

# Copy go mod and sum files
COPY go.mod go.sum ./
# Download all dependencies. Dependencies will be cached if the go.mod and go.sum files are not changed
RUN go mod download

COPY . .

ARG EFFECTIVE_VERSION
ARG TARGETARCH
# Cross-compile natively on the build platform instead of running the toolchain under emulation.
# 'go install' places cross-compiled binaries in /go/bin/<goos>_<goarch>/ (and directly in /go/bin/ when
# target == host), so collect them in /out to get a stable path for the COPY steps below.
# GOOS/GOARCH are passed as make command-line variables because the Makefile sets 'GOARCH := amd64', which
# would override a GOARCH given only via the environment.
RUN make install GOOS=linux GOARCH=$TARGETARCH EFFECTIVE_VERSION=$EFFECTIVE_VERSION \
 && mkdir /out \
 && find /go/bin -type f -exec cp {} /out/ \;

############# gardener-extension-shoot-networking-problemdetector
FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS gardener-extension-shoot-networking-problemdetector

WORKDIR /
COPY charts /charts
COPY --from=builder /out/gardener-extension-shoot-networking-problemdetector /gardener-extension-shoot-networking-problemdetector
ENTRYPOINT ["/gardener-extension-shoot-networking-problemdetector"]

############# gardener-extension-shoot-networking-problemdetector-admission
FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS gardener-extension-shoot-networking-problemdetector-admission

WORKDIR /
COPY --from=builder /out/gardener-extension-shoot-networking-problemdetector-admission /gardener-extension-shoot-networking-problemdetector-admission
ENTRYPOINT ["/gardener-extension-shoot-networking-problemdetector-admission"]
