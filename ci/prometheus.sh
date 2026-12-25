set -eu
git ls-files -- "apps/prometheus/overlays/*/prometheus.yml" | while read -r file; do
  promtool check config "$file"
done
