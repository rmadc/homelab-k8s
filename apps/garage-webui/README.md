# Garage web page

A look into Garage, the S3 store on pitufa: its health, buckets, keys and
objects. It runs in the cluster at `http://garage.clusterfuck.ra.mad` and keeps
nothing of its own. If the cluster is down, Garage still runs; only this page is
gone.

## Before it starts

1. Run Semaphore's `cluster` job, so that Garage's admin API is on.
2. Let apps read their own secrets (once per Vault, see apps/vault/README.md).
3. Put the values in Vault. It reads the admin token from pitufa and asks you to
   choose a password for the user `admin`. It needs Docker on this PC, and takes
   your own Vault token. Run it again to change the password.

   ```powershell
   pwsh .\scripts\garage-webui-secret.ps1
   ```

External Secrets then makes `garage-webui-secrets`, within five minutes. Until
then the pod waits in `CreateContainerConfigError`. A running page reads the
Secret only when it starts: after a change, restart it.

Both values are copies: the token's original is on pitufa, and a password can
be chosen anew. Losing Vault loses nothing here.

## Know

- The page can change and delete anything in Garage.
- It is served over plain HTTP, like the other apps: the password crosses the home
  network unencrypted.
