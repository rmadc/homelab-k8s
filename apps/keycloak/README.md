# Keycloak

One login for the lab's web pages: https://keycloak.clusterfuck.ra.mad

The server and its operator are in `base`; the realm is `home`. The first
administrator, `temp-admin`, is in the Secret `keycloak-initial-admin`: make
your own in the `master` realm, then delete it.

```powershell
ssh naked "sudo k3s kubectl -n keycloak get secret keycloak-initial-admin -o jsonpath='{.data.password}' | base64 -d"
```

## Database

`keycloak-db`, one PostgreSQL instance on a Longhorn volume, run by the
CloudNativePG operator (`clusters/clusterfuck/cloudnative-pg.yaml`). The
password is made by the operator and lives in the Secret `keycloak-db-app`.

```
kubectl -n keycloak get cluster.postgresql.cnpg.io keycloak-db
```

(Plain `cluster` means Rancher's type of the same name.)

## Backups

Every change is archived as it happens and a full copy is taken at 02:00, into
the bucket `keycloak-db-backups` of Garage on pitufa, kept for 30 days.

```
kubectl -n keycloak get backups.postgresql.cnpg.io
```

**Garage speaks plain HTTP**, so what is backed up crosses the network and
rests on pitufa unencrypted. Put TLS in front of it before real accounts exist.
