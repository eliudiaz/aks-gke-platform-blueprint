# Runbook: SLO burn-rate page

## Alert

- `ReferenceApiAvailabilityBurnRatePage`
- `ReferenceApiLatencyBurnRatePage`

Ticket-level alerts use the same signals with a slower burn.

## Meaning

The sample `reference-api` is consuming error budget faster than the 30-day SLO allows. Page alerts fire on multi-window burn (14.4x over 1h+5m, or 6x over 6h+30m).

## Immediate checks

1. Confirm the alert is not a scrape gap: `up{job=~".*reference.*"}` and collector health on `:13133`.
2. Check replica readiness: `kubectl -n reference get deploy,po,hpa`.
3. Inspect recent deploys in Argo CD for `reference-service`.
4. Compare 5xx ratio and p95 latency on the Grafana dashboard `Reference API SLOs`.

## Mitigations

- Roll back the last GitOps change if the burn started with a sync.
- Scale the HPA max if CPU saturation is the cause and nodes have headroom.
- If NetworkPolicy or a mesh change dropped probes, restore the previous policy and re-test `/readyz`.

## Escalate

Page the platform on-call if the 1h availability SLI stays below 99% for 15 minutes, or if both AKS and GKE profiles show the same burn (shared config, not a single cloud).
