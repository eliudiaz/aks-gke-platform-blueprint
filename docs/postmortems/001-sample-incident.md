# Postmortem 001: reference-api availability burn after a NetworkPolicy rollout

| Field | Value |
| --- | --- |
| Status | Final (fictional training incident) |
| Date | 2026-11-18 |
| Severity | SEV-2 |
| Duration | 47 minutes customer-visible, 1h 12m until error budget burn stopped |
| Authors | Platform on-call (sample) |
| Service | `reference-api` on the AKS dev profile |

This document is a **synthetic** postmortem for the portfolio blueprint. Names, clusters, and metrics are invented. The point is the method: timeline, impact, contributing factors, and blameless follow-up.

## Summary

A GitOps change tightened NetworkPolicy in the `reference` namespace and omitted kube-system DNS egress. Pods stayed `Running`, but readiness probes failed name resolution to in-cluster dependencies used by a sidecar check added in the same change. The Deployment rolled, ready replicas dropped from 2 to 0, and the 99.9% availability SLO burned at more than 14.4x. The page fired. Rolling back the Application restored service.

## Impact

- 47 minutes of elevated 5xx / failed probes on `reference-api`
- Availability SLI over the incident window: 96.4% (synthetic)
- Error budget consumed: ~18% of the 30-day budget
- No data loss. No cloud control-plane outage. GKE and kind were not in the rollout.

## Timeline (UTC)

| Time | Event |
| --- | --- |
| 14:02 | PR merged: NetworkPolicy default-deny plus a DNS egress rule that selected the wrong namespace label |
| 14:06 | Argo CD synced `reference-service` to AKS |
| 14:07 | New pods failed readiness; Service endpoints emptied |
| 14:09 | `ReferenceApiAvailabilityBurnRatePage` fired |
| 14:14 | On-call confirmed nodes Ready and API server healthy; issue was in-namespace |
| 14:21 | Compared previous NetworkPolicy; DNS egress selector used `name: kube-system` instead of `kubernetes.io/metadata.name` |
| 14:28 | Reverted the Application to the previous Git SHA |
| 14:33 | Ready replicas back to 2; 5xx rate falling |
| 14:49 | SLI recovered above 99.9% on the 5m window |
| 15:14 | Burn-rate alert resolved after the 1h window cooled |

## What went well

- Multi-window burn-rate paging caught the outage in minutes, not after a monthly SLO report
- PDB and replica count were irrelevant because **no** pod was Ready; the signal was accurate
- Rollback was a Git revert, not a live `kubectl edit`
- The private API path worked; this was not a cluster-unreachable incident

## What went poorly

- CI linted YAML and kubeconform schemas but did not evaluate NetworkPolicy connectivity
- The sidecar check was added without a staging soak on kind with the same policies
- The first 10 minutes were spent on node and cloud dashboards before looking at endpoints

## Root cause

The allow policy’s DNS egress peer used `namespaceSelector.matchLabels.name=kube-system`. The cluster labels namespaces with `kubernetes.io/metadata.name`. DNS was denied, probes failed, and the Service had no Ready backends.

## Contributing factors

- Default-deny made the missing DNS rule fail closed, which is the correct security posture and a sharp edge
- The change mixed a security tightening with an application probe change, so the blast radius was harder to read
- Policy tests were not in CI

## Where we got lucky

Traffic was synthetic. The same bug on a shared production edge would have been SEV-1.

## Action items

| ID | Action | Owner | Status |
| --- | --- | --- | --- |
| A1 | Add a CI check that DNS egress selects `kubernetes.io/metadata.name=kube-system` | Platform | Done in this blueprint’s policy script |
| A2 | Soak NetworkPolicy changes on kind before AKS/GKE sync | Platform | Open |
| A3 | Split security-policy PRs from application probe PRs | Platform | Open |
| A4 | Add Grafana panel for Ready endpoints vs desired replicas | Observability | Open |
| A5 | Extend the GitOps runbook with “check endpoints before nodes” | SRE | Done (`docs/runbooks/gitops-sync-failure.md`) |

## Lessons

Fail-closed networking is the right default. Pair it with a connectivity test and a rollback path. Blameless review: the author followed the existing PR template; the gap was missing automated policy coverage, not individual carelessness.
