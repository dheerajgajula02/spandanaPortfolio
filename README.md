# Spandana R S — Portfolio

A simple, responsive portfolio for Spandana R S, built from her supplied resume.
Professional navy and teal design focused on backend, cloud, and serverless
engineering; semantic HTML, CSS, and a little
JavaScript. No application framework, Node build step, database, or contact-form
service is required. Contact links open email, LinkedIn, and GitHub directly.

- **Website:** https://spandana-rs.com
- **Repository:** https://github.com/dheerajgajula02/spandanaPortfolio
- **Jenkins:** https://jenkins.dheerajgajula.com/job/others/job/spandana-portfolio-deploy/

## Preview locally

```sh
python3 -m http.server 3004 --bind 127.0.0.1
```

Open http://127.0.0.1:3004. This is a static preview; `/healthz` and
`/version.json` are provided by the production Docker image.

For an equivalent container preview:

```sh
docker compose up --build -d
```

Open http://127.0.0.1:3002. The compose file defaults to local access; production
Jenkins deploys to the server's Tailscale address with the deployment script.
Do not run compose against the production container while Jenkins is deploying.

## Update and publish

1. Edit `index.html` for content, `styles.css` for styling, or `script.js` for
   the mobile menu. Replace `assets/spandana-resume.pdf` to update the resume.
2. Run `python3 advancednetman/automation/validate.py`.
3. Commit and push to `main`.
4. GitHub's push webhook triggers Jenkins, which checks out `main`, validates
   content, builds a commit-tagged image, tests an isolated candidate, deploys,
   and checks both the Tailscale origin and public HTTPS URL.

Jenkins reads the root `Jenkinsfile` from Git, so pipeline changes travel with
the website. Five-minute SCM polling is a fallback for missed webhook events.
An unsuccessful promotion restores the previous container. Images are built
on the deployment host; no external image registry is required.

## Deployment layout

```text
GitHub main push
  → Jenkins /github-webhook/
  → others/spandana-portfolio-deploy
  → Docker on debian-12-server-boulder
  → 100.96.78.56:3002 (Tailscale only)
  ← GCP Nginx at 100.118.37.46 / 34.134.143.63
  ← https://spandana-rs.com (Cloudflare DNS/proxy)
```

See [advancednetman/README.md](advancednetman/README.md) for infrastructure
operations and [agentHandoff.md](agentHandoff.md) for the next agent's context.

## Content notes

Employment dates and qualifications follow the supplied resume. The current
Software Engineer title and recent Carrier contributions follow the user’s
October 2026 update; the downloadable resume remains the supplied PDF. The hero architecture is explicitly illustrative; project links lead to their
actual source repositories. The resume's visible
email address is used rather than its incorrect embedded `mailto` annotation.
The fonts are served by Google Fonts, with system fallbacks if unavailable.
