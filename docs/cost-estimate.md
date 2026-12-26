# Monthly cost estimate (dev profiles)

List-price sketch for the cost-conscious **dev** sizing in this repository. Figures are USD, 730 hours, on-demand, before tax, discounts, and free-tier credits. Recheck the Azure and Google price lists before you spend money.

Assumptions:

- Azure: East US, AKS **Free** control plane, 1× `Standard_D2s_v5` most of the time (autoscaler 1–3)
- GCP: `us-central1-a` zonal GKE, 1× `e2-medium` most of the time (autoscaler 1–3)
- Local `kind`: $0 cloud spend

## Steady state (1 node)

| Component | Azure AKS dev | GCP GKE dev | Notes |
| --- | ---: | ---: | --- |
| Control plane | $0 | ~$73 | AKS Free has no cluster fee. GKE Standard is ~$0.10/hour; one zonal cluster may be covered by the monthly GKE credit. |
| Compute (1 node) | ~$70 | ~$24 | `Standard_D2s_v5` ~$0.096/h; `e2-medium` ~$0.0335/h. |
| Node disk | ~$5 | ~$5 | 64 GiB managed / 50 GiB pd-balanced, order-of-magnitude. |
| NAT / egress path | included in LB | ~$32 | GKE private nodes need Cloud NAT. AKS uses the standard load balancer outbound path. |
| Logs (30-day) | ~$5–15 | included baseline | Log Analytics ingestion varies with volume. |
| **Approx. monthly** | **~$80–95** | **~$60–135** | GCP range depends on whether the GKE management fee is credited. |

## Burst (3 nodes)

| Profile | Compute only | When it happens |
| --- | ---: | --- |
| AKS 3× D2s_v5 | ~$210 | HPA + cluster autoscaler during a load test |
| GKE 3× e2-medium | ~$73 | Same |

## Production deltas (not the default in this repo)

| Change | Extra monthly (order of magnitude) |
| --- | --- |
| AKS Standard SKU (uptime SLA) | +$73 |
| GKE regional cluster (3 zones) | control plane still one fee; nodes typically ×3 vs zonal min |
| Longer log retention, Defender, Premium tier | tens to hundreds |

## Cost controls encoded in the blueprint

- Dev node pools start at 1 and cap at 3
- AKS Free SKU and GKE zonal cluster for the `*-dev` environments
- 30-day log retention
- `kind` for day-to-day manifest work at zero cloud cost
- Destroy sandbox clusters when idle; `deletion_protection` is off in `gcp-dev` so teardown is possible
