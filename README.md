# CodeGuard sample repo (intentionally vulnerable)

Every folder contains **deliberately insecure code** so each scanner has something to find.
Never deploy it. The "secrets" are fake.

| Folder | Language | Planted problems | Scanner that reports them |
|---|---|---|---|
| `python/` | Python | SQL/command injection, eval, weak hash, old pinned libraries | Semgrep, Ruff, Trivy |
| `java/` | Java | SQL injection, MD5, exec, log4j 2.14.1 | Semgrep, PMD, Trivy |
| `dotnet/` | C# | SQL injection, MD5, hard-coded password, old NuGet | Roslyn analyzers, Semgrep, Trivy |
| `web/` | React/JS | eval, dangerouslySetInnerHTML, old lodash/axios | ESLint, Semgrep, Trivy |
| `infra/`, `Dockerfile` | Terraform / Docker | public bucket, open firewall, root container | Trivy |
| `infra/config.env` | secrets | fake passwords/keys | Gitleaks |

## Use it
1. Create an empty GitHub repo, then:
   ```bash
   git init -b main && git add -A && git commit -m "initial"
   git remote add origin https://github.com/<you>/<repo>.git && git push -u origin main
   ```
   If GitHub *push protection* blocks the push because of the fake secrets, use the link it shows to allow them for this demo repo.
2. Repo → Settings → Secrets and variables → Actions → add `CG_URL` (e.g. `http://<VM-IP>:8080`) and `CG_API_TOKEN`.
3. Install a self-hosted runner on your VM (Settings → Actions → Runners → New self-hosted runner) and install the scanners on it.
4. The first run on `main` becomes the baseline (gate passes). Then create a branch, add a new vulnerability, open a pull request: the gate fails and the check goes red.
