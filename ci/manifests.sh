set -eu
# Every overlay must render: that is what Argo CD does with it.
git ls-files -- "apps/*/overlays/*/kustomization.yaml" | while read -r file; do
  echo "${file%/*}"
  rendered=$(kustomize build "${file%/*}")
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
