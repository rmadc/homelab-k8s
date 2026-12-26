# cloudflared

The inside end of a Cloudflare tunnel. It lets GitHub's webhooks reach Argo CD
and Jenkins without opening a port at home.

The tunnel, its DNS name and its two allowed paths are in homelab-terraform,
which also says how to put the tunnel's token in the `tunnel-token` Secret.
Until that Secret exists the pods do not start.

## Webhooks

`scripts/webhooks.ps1` makes a new secret, gives it to Jenkins and Argo CD and
creates or updates the GitHub webhooks. Run it again to change the secret:

```powershell
pwsh .\scripts\webhooks.ps1 -Url https://<the tunnel's hostname>
```

It needs `gh` signed in and SSH to a server node.

To undo: remove the GitHub webhooks, delete the tunnel with Terraform and remove
this app. Both tools still check for changes on their own schedule.
