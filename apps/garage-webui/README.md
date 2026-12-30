# Garage web page

A look into Garage, the S3 store on pitufa: its health, buckets, keys and
objects. It runs in the cluster at `https://garage.clusterfuck.ra.mad` and keeps
nothing of its own. If the cluster is down, Garage still runs; only this page is
gone.

## Its Secret

Semaphore's `cluster` job (homelab-ansible, role garage) turns on Garage's admin
API and writes the Secret with the admin token. It also writes the page's old
login, which is no longer used: the Keycloak login replaced it
(`apps/oauth2-proxy`).

Until the job has run, the pod waits in `CreateContainerConfigError`. After
rebuilding the cluster, run the job again.

## Know

- The page can change and delete anything in Garage. It has no login of its own,
  so a NetworkPolicy lets only Traefik reach it.
- Traefik sends http on to https (homelab-ansible), with the home CA's certificate.
