# Goldilocks

A web page with the memory and CPU each app should ask for, ready to copy as YAML.
https://goldilocks.clusterfuck.ra.mad, behind the Keycloak login (`apps/oauth2-proxy`).

The official Helm chart with `values.yaml`, registered by the root app from
`clusters/clusterfuck/goldilocks.yaml`. It brings the Vertical Pod Autoscaler
(VPA), which does the measuring, and creates one `VerticalPodAutoscaler` object
per app in every namespace.

## Know

- It only advises. The parts of the VPA that would change or restart pods (the
  updater and the admission controller) are off. Keep them off: Argo CD would
  fight their changes.
- It measures on its own, not through Prometheus, and needs about a week.
- It shows two answers: "Guaranteed" (request equal to limit) and "Burstable"
  (a low request with room to grow). Burstable fits this cluster.
- `apps/krr` answers the same question from Prometheus. Where the two differ a
  lot, look at the dashboard "App resources" in Grafana.
- To leave a namespace out, label it `goldilocks.fairwinds.com/enabled=false`.
