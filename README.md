# Spandana R S — Portfolio

A simple, responsive portfolio for Spandana R S, built from her supplied resume.
Professional navy and teal design focused on backend, cloud, and serverless
engineering; semantic HTML, CSS, and a little
JavaScript. No application framework, Node build step, database, or contact-form
service is required. Contact links open email, LinkedIn, and GitHub directly.

- **Website:** https://spandana-rs.com
- **Repository:** https://github.com/dheerajgajula02/spandanaPortfolio
- **Jenkins:** https://jenkins.dheerajgajula.com/job/websites/job/spandana/ (Build + release, Roll back, AI tests)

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
3. Push a branch: Jenkins builds it in a throwaway builder, runs the checks and
   the AI tests (`ai-tests/*.yml`) and puts up a preview at
   `https://spandana-<branch>-int.dhcp.win` (home network / NetBird only) + email.
4. Merge into `main` (pull request; the Jenkins check must be green): the same
   build, a staging copy, the AI tests, then the live container on the web
   server (CT 240, port 3002) is swapped (~2 s, automatic rollback) and
   https://spandana-rs.com is checked (`/version.json` = the commit).

Jenkins reads the root `Jenkinsfile` from Git, so pipeline changes travel with
the website. Shared pipeline steps: the private repo `jenkins-library`.
Roll back: Jenkins job `websites/spandana/rollback` (run it again to go forward).

## Deployment layout

```text
GitHub push (webhook)
  → Jenkins (home lab, CT 243) → throwaway builder → registry-int.dhcp.win/spandana-portfolio:<commit>
  → deploy API on the web server CT 240 → container spandana-portfolio, port 3002
  ← GCP Nginx (34.134.143.63) over NetBird
  ← https://spandana-rs.com (Cloudflare DNS/proxy)
```

The old pipeline (until 2026-12, built and deployed on boulderserver) is described in
[advancednetman/README.md](advancednetman/README.md) and [agentHandoff.md](agentHandoff.md);
its check scripts in `advancednetman/automation/` are still used by `ci/`.

## Content notes

Employment dates and qualifications follow the supplied resume. The current
Software Engineer title and recent Carrier contributions follow the user’s
October 2026 update; the downloadable resume remains the supplied PDF. The hero architecture is explicitly illustrative; project links lead to their
actual source repositories. The resume's visible
email address is used rather than its incorrect embedded `mailto` annotation.
The fonts are served by Google Fonts, with system fallbacks if unavailable.
