# Ascender

Runs Ansible playbooks from a web page, on a schedule or on request: CIQ's
maintained build of AWX. On trial beside Semaphore, with the same playbook jobs;
nothing depends on it.
https://ascender.clusterfuck.ra.mad

Registered by the root app from `clusters/clusterfuck/ascender.yaml`.

## Before it starts

In this order. Argo CD keeps trying until all of it is there.

1. External Secrets is in the cluster and `scripts/vault-app-secrets.ps1` has
   run, so that apps may read their own secrets from Vault.
2. homelab-ansible, `playbooks/site.yml` (tag `storage`): makes the bucket
   `ascender-db-backup-bucket` and its key, and puts the key in the cluster.
3. The secrets, once, with your own Vault login. They are made at random and
   never shown:

   ```powershell
   pwsh .\scripts\ascender-secret.ps1
   ```

## Log in

With Keycloak, the button on the login page. Only people with the client role
`admin` get in (the group `homelab-admins-group` has it), as superusers. The
client and its secret are made in homelab-terraform, `keycloak/`, which keeps
the secret in Vault at `secret/apps/ascender/oidc-client`: apply that folder
before Ascender can use it.

When Keycloak is down: user `admin`. The password is in Vault,
`secret/apps/ascender`, `admin-password`.

## Light theme

Every theme Ascender ships keeps the side bar dark. For a fully light page pick
`White` in the palette menu, once; your account remembers it. The login page
stays as it was.

## Parts

| Part | Made by |
|---|---|
| operator, namespace, types | the project's own files, at the version in `base/kustomization.yaml` |
| `ascender-db`, PostgreSQL | CloudNativePG |
| web, task, migration | Ascender's operator, from `base/server.yaml` |
| a pod for each job | Ascender itself, while the job runs |

Argo CD brings them up in waves: secrets, database, Ascender. **The order
matters.** If a Secret is missing the operator does not wait: it makes one of its
own, and a second database.

## Know

- `secret-key` in Vault encrypts the credentials stored in Ascender's database.
  A restored database is of no use without it.
- Neither it nor its job pods run on the control plane machines, which have no
  memory to spare. Two jobs run at a time (`base/server.yaml`); a change to that
  made in the web page is undone when Ascender restarts.
- Its credentials, project, inventory and job templates come from
  homelab-terraform (`ascender/`, applied by the Semaphore job `apply ascender`).
  The jobs are the ones in its `ansible-jobs.yaml`, as in Semaphore. What is
  made by hand in the web page lives only in the database.
- The inventory's variables are filled from homelab-ansible on each sync.
- Do not launch `cluster` or `site` here: they change the cluster Ascender runs
  on. Use Semaphore.
- To upgrade, change the version in `base/kustomization.yaml`, in both places.
  The operator then upgrades Ascender and its database tables.

## Backups

As Keycloak's (`apps/keycloak`): every change as it happens and a full copy at
03:00, into `ascender-db-backup-bucket` of Garage on pitufa, kept for 30 days.
