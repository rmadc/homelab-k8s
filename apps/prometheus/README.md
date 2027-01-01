# Prometheus

Metrics of the homelab machines. It runs in the cluster so that it keeps
collecting while INTELi7 sleeps. Namespace `monitoring`.

Registered by the root app from `clusters/clusterfuck/prometheus.yaml`.

## Add a machine

A cluster node is found by itself. For a machine outside the cluster, add it to
`overlays/clusterfuck/prometheus.yml` and merge. No restart is needed. Either
way the machine's firewall must let in every cluster node.

## Kubernetes objects

`base/kube-state-metrics.yaml` reports what Kubernetes knows about its own
objects: restarts, stuck pods, missing copies, volumes not bound,
and what each container asks for. Prometheus
keeps a short list of them, under the job `kubernetes`.

## What containers use

The kubelet on each node reports the memory and CPU of its containers. Prometheus
keeps those two numbers per container, under the job `kubelet`, plus the node's
total, the total of its pods, and the memory of k3s itself (service `k3s`, or
`k3s-agent` on a worker). What a node uses outside Kubernetes:

```
container_memory_working_set_bytes{id="/"}
  - on(host) container_memory_working_set_bytes{id=~"/kubepods(.slice)?"}
```

`process_exporter` on each node (homelab-ansible) splits the k3s service into
`k3s`, `containerd` and `pod helpers`, under the job `k3s-processes`.

How the k3s program uses its own memory comes from the kubelet's `/metrics`,
under the job `k3s-runtime`: four numbers per node.

## Collect something new

Only the metrics listed in `prometheus.yml` are kept, about 40 per machine, 10
per program and 2 per container. Add a rule there to keep more. What was not kept cannot be recovered.

## Look

It has no login, so it is reachable only inside the cluster for now. From a
machine with `kubectl`:

```
kubectl -n monitoring port-forward svc/prometheus 9090
```

Then open http://localhost:9090/targets.

## Limits

- Samples are kept for one year or 8 GB, whichever comes first.
- The volume has a copy on each node, but no backup.
- If the whole cluster is down, nothing here can report it.
