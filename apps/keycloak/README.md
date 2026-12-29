# Keycloak

One login for the lab's web pages. So far only its database is here.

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
