# Longhorn UI

https://longhorn.clusterfuck.ra.mad, behind a password. A stopgap until there is single
sign-on. Longhorn itself is `clusters/clusterfuck/longhorn.yaml`.

Registered by the root app from `clusters/clusterfuck/longhorn-ui.yaml`.

Create the password on the server (it asks twice):

```
h=$(openssl passwd -apr1) && kubectl -n longhorn-system create secret generic longhorn-ui-auth --from-literal=users="ra:$h"
```
