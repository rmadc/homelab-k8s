set -eu
# Every overlay must render: that is what Argo CD does with it.
git ls-files -- "apps/*/overlays/*/kustomization.yaml" | while read -r file; do
  echo "${file%/*}"
  kustomize build "${file%/*}" > /dev/null
done
