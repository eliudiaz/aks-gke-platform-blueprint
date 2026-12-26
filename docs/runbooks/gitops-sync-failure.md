# Runbook: GitOps sync failure

## Symptoms

- Argo CD Application `reference-service` is `OutOfSync` or `Degraded`
- New ReplicaSets are not created after a merge to `main`

## Checks

1. Argo CD UI or `kubectl -n argocd get application reference-service -o yaml`.
2. Validate locally: `kubectl apply -k gitops/argocd/manifests/reference-service --dry-run=server`.
3. Look for admission denials from Pod Security `restricted` (privileged, missing seccomp, writable root).
4. Confirm the Application `repoURL` and `targetRevision` still point at this repository.

## Mitigations

- Fix the manifest, merge, and sync. Avoid `kubectl edit` on live objects; self-heal will revert drift.
- If a CRD is missing (PrometheusRule, Application), install the operator first.
- Pause automated sync only while repairing a bad commit, then re-enable.

## Escalate

If sync fails across clusters after a shared manifest change, revert the commit and write a short incident note.
