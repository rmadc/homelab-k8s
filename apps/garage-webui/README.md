# Garage web page

A look into Garage, the S3 store on pitufa: its health, buckets, keys and
objects. It runs in the cluster at `https://garage.clusterfuck.ra.mad` and keeps
nothing of its own. If the cluster is down, Garage still runs; only this page is
gone.

## Its Secret

Semaphore's `cluster` job (homelab-ansible, role garage) turns on Garage's admin
API and writes the Secret: the admin token, and a login for the user `admin`. It
makes the password up on the first run. Read it once and keep it in a password
manager:

```powershell
ssh pitufa 'sudo cat /etc/garage/webui.password'
```

Until the job has run, the pod waits in `CreateContainerConfigError`. After
rebuilding the cluster, run the job again: the login stays the same.

## Know

- The page can change and delete anything in Garage.
- Traefik sends http on to https (homelab-ansible), with the home CA's certificate.
