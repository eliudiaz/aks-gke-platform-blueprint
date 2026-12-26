.PHONY: validate kind-up kind-down fmt

validate:
	./scripts/validate.sh

fmt:
	terraform fmt -recursive terraform

kind-up:
	./local/kind/bootstrap.sh

kind-down:
	kind delete cluster --name platform-blueprint
