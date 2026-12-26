set -eu
# Every overlay must render: that is what Argo CD does with it.
git ls-files -- "apps/*/overlays/*/kustomization.yaml" | while read -r file; do
  echo "${file%/*}"
  rendered=$(kustomize build "${file%/*}")
  # A Helm app keeps its images in values.yaml: the chart's split into registry,
  # repository and tag, and any named whole inside the configuration.
  app=${file%/overlays/*}
  if [ -f "$app/values.yaml" ]; then
    rendered="$rendered
---
$(awk '/^ *registry: /{g=$2} /^ *repository: /{r=$2} /^ *tag: /{print "image: " g "/" r ":" $2} /^ *image: ghcr/{print "image: " $NF}' "$app/values.yaml")"
  fi
  # Where an app has a "prepull" DaemonSet, it must list the same images as the
  # app itself, including ones named inside configuration (Jenkins agents).
  printf '%s\n' "$rendered" | awk '
    function close_doc() {
      for (i = 1; i <= n; i++) if (ahead) { pulled[img[i]] = 1; any = 1 } else used[img[i]] = 1
      n = 0; ahead = 0; ds = 0
    }
    /^---$/ { close_doc(); next }
    /^kind: DaemonSet$/ { ds = 1 }
    /^  name: prepull$/ && ds { ahead = 1 }
    /^[ ]*(- )?image: / && !/mirrored-pause/ { img[++n] = $NF }
    END {
      close_doc()
      if (!any) exit 0
      for (i in used) if (!(i in pulled)) { print "not pre-pulled: " i; bad = 1 }
      for (i in pulled) if (!(i in used)) { print "pre-pulled but unused: " i; bad = 1 }
      exit bad
    }'
done
