# Runbook: node pressure and pending pods

## Symptoms

- Pods `Pending` with `Insufficient cpu/memory`
- HPA at max replicas
- Cluster autoscaler events: `NotTriggerScaleUp` or `max node group size reached`

## Checks

1. `kubectl describe nodes` and `kubectl -n reference get hpa,po`.
2. Compare requests vs allocatable. The reference service requests 50m CPU / 64Mi.
3. Confirm the autoscaler max: AKS system pool max 3, GKE primary pool max 3 in the dev profile.
4. Look for a noisy neighbor or a missing resource request on another workload.

## Mitigations

- Delete completed Jobs or unused debug pods.
- Temporarily raise HPA max only if nodes can still scale.
- If the pool is at max, raise `node_max_count` in Terraform and apply from the private runner.
- For kind, add a worker or reduce replica count; kind is not a capacity environment.

## Escalate

If production-like load cannot schedule with the pool at max, treat it as a capacity incident and freeze non-essential rollouts.
