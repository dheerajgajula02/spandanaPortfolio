# Portfolio deployment operations

This folder follows the useful separation in the existing AdvancedNetman work:
versioned pipeline configuration, deployment automation, and explicit validation.
It is scoped to this portfolio and does not manage any lab network resources.

## Files and responsibilities

| Path | Purpose |
| --- | --- |
| `../Jenkinsfile` | Checkout, validation, Docker build, candidate test, deploy |
| `automation/validate.py` | Check internal anchors, asset paths, resume, safe external tabs |
| `automation/smoke.py` | Check real HTTP responses, assets, CSP, revision, missing-file handling |
| `automation/candidate.sh` | Start and test an isolated container on a random loopback port |
| `automation/deploy.sh` | Serialize promotion, retain prior container, restore on failure |
| `tests/verify-rollback.sh` | Verify a failed promotion restores an isolated test container |
| `jenkins/job.xml` | Reproducible Jenkins Pipeline-from-SCM job definition |
| `nginx/spandana-rs.http.conf` | First certificate bootstrap on the GCP VM |
| `nginx/spandana-rs.conf` | GCP HTTPS proxy to the Docker origin over Tailscale |

## Jenkins and webhook

The job is `others/spandana-portfolio-deploy` on the existing Jenkins server.
It uses the `built-in` node because Docker and the origin's Tailscale IP are
local to that host. It reads `Jenkinsfile` from `main`; no inline pipeline copy
or untracked fallback Dockerfile is needed. Builds cannot run concurrently.

Repository push webhook:

```text
https://jenkins.dheerajgajula.com/github-webhook/
```

Use JSON content type, push events, active, and TLS verification enabled.
The existing GitHub plugin handles the endpoint. Never put login credentials
in the webhook URL. GitHub repository Settings → Webhooks → Recent Deliveries
shows response status; Jenkins build causes distinguish a GitHub push from a
manual build or SCM polling fallback. Branches other than `main` do not deploy.

To recreate the job, use an authenticated Jenkins session to POST `jenkins/job.xml`
to `/job/others/createItem?name=spandana-portfolio-deploy`. Use the Jenkins CSRF
crumb when authenticating with a password. An initial build establishes the
GitHub plugin's repository polling baseline. Subsequent pushes trigger normally.

Required host tools: Docker CLI/daemon access, Git, Python 3, `flock`, and Tailscale.
The repo is public, so checkout needs no Git credential. Jenkins secrets belong
in Jenkins credentials, never this repository. Production browser testing is
performed separately; the routine pipeline has no npm/Python package dependencies.

## GCP Nginx and HTTPS

SSH: `ssh dheeraj@100.118.37.46` (host `instance-20260827-204955`).
The public VM IP is `34.134.143.63`. The domain is behind Cloudflare.
Only the new apex-domain vhost is managed here; `ai.spandana-rs.com` and all
existing vhosts remain separate.

Initial setup on the VM:

1. Install the HTTP bootstrap config as `/etc/nginx/sites-available/spandana-rs.conf`
   and link it from `/etc/nginx/sites-enabled/`.
2. Create `/var/www/acme`, run `sudo nginx -t`, then reload Nginx.
3. Issue the certificate:

   ```sh
   sudo certbot certonly --webroot -w /var/www/acme -d spandana-rs.com \
       --non-interactive --agree-tos --register-unsafely-without-email
   ```

4. Replace the bootstrap config with `nginx/spandana-rs.conf`, check configuration,
   and reload. Existing Certbot account settings are reused. Set an operator email
   in Certbot if certificate notices by email are desired.

The VM's `certbot.timer` handles renewal. The deploy hook at
`/etc/letsencrypt/renewal-hooks/deploy/reload-nginx` validates and reloads Nginx
after successful renewal. The HTTP ACME path stays open for future renewals.
Cloudflare's origin encryption must support HTTPS (Full/Full Strict).

To update this vhost, copy the checked-in config to a temporary path on the VM,
back up the existing vhost outside `sites-enabled`, install the new file, then
run `sudo nginx -t && sudo systemctl reload nginx`. Restore the backup if validation
fails. Do not restart Nginx or edit unrelated vhosts.

## Verification and troubleshooting

```sh
python3 advancednetman/automation/validate.py
python3 advancednetman/automation/smoke.py https://spandana-rs.com
docker ps --filter name=spandana-portfolio
docker logs --tail 50 spandana-portfolio
curl -fsS http://100.96.78.56:3002/healthz
curl -fsS https://spandana-rs.com/version.json
```

The image tag is `spandana-portfolio:<full Git SHA>`. The same SHA is embedded
in `/version.json` and the image's OCI revision label. Jenkins archives
`deployment.json` with the verified public revision and timestamp.

If the origin works but public requests fail, check Tailscale reachability
from the GCP VM, its Nginx vhost/error log, DNS, and TLS. If the push does not
trigger a build, inspect GitHub delivery and Jenkins SCM-polling logs before
changing global Jenkins settings. The SCM timer remains a fallback.

## Rollback

`spandana-portfolio-previous` is the stopped previous release. The promotion
script automatically restores it if container startup, origin checks, or
public verification fails. Candidate failure never touches production.
Promotion briefly stops the old container to reuse the fixed origin port;
this is not a zero-downtime deployment.

For a deliberate manual rollback, identify the desired immutable image:

```sh
docker inspect spandana-portfolio-previous --format '{{.Config.Image}}'
```

Then run `automation/deploy.sh` with that image and `PUBLIC_URL` set, using the
Jenkins user and the repository root as working directory. Use an authorized
Jenkins/operator shell; do not bypass access restrictions. The per-container
lock prevents overlap with a build. For future updates, prefer Jenkins.

There is no global Docker cleanup: other workloads and rollback images are
preserved. Retain the current and previous releases when managing disk usage.
