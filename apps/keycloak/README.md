# Keycloak

One login for the lab's web pages. So far only its database is here.

## Database

`keycloak-db`, one PostgreSQL instance on a Longhorn volume, run by the
CloudNativePG operator (`clusters/clusterfuck/cloudnative-pg.yaml`). The
password is made by the operator and lives in the Secret `keycloak-db-app`.

```
kubectl -n keycloak get cluster keycloak-db
```

**It has no backups yet.** Put nothing in it that you cannot make again.
