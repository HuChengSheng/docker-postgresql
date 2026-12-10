IMAGE := huchengsheng/postgresql
VERSION := $(strip $(file <VERSION))

.PHONY: all build release

all: build

build:
	@docker build --tag=$(IMAGE):$(VERSION) .

release: build
