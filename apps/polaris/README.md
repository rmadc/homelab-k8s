# Polaris

A report card for everything that runs in the cluster: which apps set no memory
or CPU requests, run as root, have a single copy, and so on.
https://polaris.clusterfuck.ra.mad, behind the Keycloak login (`apps/oauth2-proxy`).

The official Helm chart with `values.yaml`, registered by the root app from
`clusters/clusterfuck/polaris.yaml`.

## Know

- It only reports. The chart can also refuse a deploy that breaks a rule; that
  part (the webhook) is off.
- It reads the cluster's objects but not Secrets, and changes nothing.
- What an app should ask for is `krr`'s job (`apps/krr`).
