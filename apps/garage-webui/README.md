# Garage web page

A look into Garage, the S3 store on pitufa: its health, buckets, keys and
objects. It runs in the cluster at `http://garage.clusterfuck.ra.mad` and keeps
nothing of its own. If the cluster is down, Garage still runs; only this page is
gone.

## Before it starts

1. Run Semaphore's `cluster` job, so that Garage's admin API is on.
2. Make the secret, once. It reads the admin token from pitufa and asks you to
   choose a password for the user `admin`. It needs Docker on this PC.

   ```powershell
   pwsh .\scripts\garage-webui-secret.ps1
   ```

Until then the pod waits in `CreateContainerConfigError`.

## Know

- The page can change and delete anything in Garage.
- It is served over plain HTTP, like the other apps: the password crosses the home
  network unencrypted.
