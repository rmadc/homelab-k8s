set -eu
git ls-files -- "apps/prometheus/overlays/*/prometheus.yml" | while read -r file; do
  # Syntax only: the token and CA it names exist only inside the Prometheus pod.
  promtool check config --syntax-only "$file"
done
