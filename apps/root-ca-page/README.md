# root-ca-page

<https://root.ra.mad>: the root certificate and how to trust it, for a
new device. Namespace `root-ca-page`.

A device that does not trust the root yet warns on this page; continue past the
warning, and compare the fingerprint before trusting the file.

`base/site/root.crt` is the certificate only. The key stays outside git. If the
root is replaced, copy the new certificate here and update the fingerprint in
`base/site/index.html`.

The name is outside `clusterfuck.ra.mad`, so that it can outlive the cluster. Its
DNS record is in homelab-ansible (`roles/dns/files/ra.mad.hosts`), and it has its
own certificate here.
