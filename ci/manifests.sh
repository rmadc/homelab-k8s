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
  # An ordinary apply keeps a copy of the object in an annotation of at most
  # 262144 bytes, so a larger ConfigMap has to be applied server-side.
  printf '%s\n' "$rendered" | LC_ALL=C awk '
    function close_doc() {
      if (configmap && size > 262144 && !server_side) { print "too large for an ordinary apply, needs ServerSideApply=true: " name; bad = 1 }
      configmap = 0; size = 0; server_side = 0; name = ""
    }
    /^---$/ { close_doc(); next }
    { size += length($0) + 1 }
    /^kind: ConfigMap$/ { configmap = 1 }
    /^  name: / && name == "" { name = $2 }
    /argocd.argoproj.io\/sync-options: .*ServerSideApply=true/ { server_side = 1 }
    END { close_doc(); exit bad }'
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
