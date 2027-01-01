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

## Backups

Every change is archived as it happens and a full copy is taken at 02:00, into
the bucket `keycloak-db-backups` of Garage on pitufa, kept for 30 days.

```
kubectl -n keycloak get backups.postgresql.cnpg.io
```

They cross the network over HTTPS (port 3443; the Secret `keycloak-ca` holds the
home root that Garage's certificate comes from). On pitufa's disk they rest
unencrypted.
