# Homepage

The start page of the homelab: <https://homepage.clusterfuck.ra.mad>.

Registered by the root app from `clusters/clusterfuck/homepage.yaml`. Every card
is in `base/config/services.yaml`; merging a change is enough.

It only shows status. It has no login, so anyone on the LAN can see it.

## Limits

- The log cards and Grafana are on INTELi7 and answer only while it is awake.
- The Grafana card only links: Grafana listens on INTELi7 itself, behind the
  gateway's login, so its status cannot be read from here.
