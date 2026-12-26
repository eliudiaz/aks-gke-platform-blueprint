# Local kind profile

Zero-cost stand-in for AKS/GKE. Same GitOps manifests, same secure defaults.

## Prerequisites

- Docker
- [kind](https://kind.sigs.k8s.io/)
- kubectl

## Bootstrap

```bash
./local/kind/bootstrap.sh
```

The script creates a three-node kind cluster, installs metrics-server, applies the reference service, and loads Prometheus SLO rules.

Tear down:

```bash
kind delete cluster --name platform-blueprint
```
