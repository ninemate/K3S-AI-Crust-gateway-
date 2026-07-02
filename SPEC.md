# Spec: Crust AI Gateway Stack

## Objective
Deployable AI gateway stack on a local k8s cluster (RPi4B / ARM64) that serves 1-10 OpenCode agents through a Crust security gateway, with automatic worker scaling, GitOps-style deployment via Ansible + Helm, and Prometheus metrics shipped to an existing LAN Grafana instance.

## Tech Stack
- **Security Gateway**: Crust (Go) — https://github.com/BakeLens/crust
- **Container Runtime**: containerd (managed by k3s)
- **Orchestration**: k3s (lightweight Kubernetes, CNCF conformant)
- **Autoscaling**: KEDA (HTTP Addon for Crust, queue-based for future workers)
- **Monitoring**: kube-prometheus-stack → Remote Write → existing LAN Grafana
- **Config Management**: Ansible (control node on local machine)
- **Packaging**: Helm chart for Crust gateway
- **CI/CD**: Git repo (public, secrets via ansible-vault + .gitignore)

## Commands
```
Bootstrap:   ansible-playbook ansible/playbooks/bootstrap.yml --ask-vault-pass
Deploy:      ansible-playbook ansible/playbooks/deploy.yml --ask-vault-pass
Upgrade:     ansible-playbook ansible/playbooks/upgrade.yml --ask-vault-pass
Helm lint:   helm lint helm/charts/crust/
Docker build: docker buildx build --platform linux/arm64,linux/amd64 -t crust:latest -f docker/Dockerfile.crust .
```

## Project Structure
```
cruststack/
├── ansible/
│   ├── ansible.cfg
│   ├── inventory/
│   │   ├── hosts.yaml.example
│   │   └── group_vars/all/
│   │       ├── vars.yaml
│   │       └── vault.yaml.example
│   ├── roles/
│   │   ├── k3s/tasks/main.yaml
│   │   ├── helm/tasks/main.yaml
│   │   ├── crust/tasks/main.yaml
│   │   └── monitoring/tasks/main.yaml
│   └── playbooks/
│       ├── bootstrap.yml
│       ├── deploy.yml
│       └── upgrade.yml
├── helm/charts/crust/
│   ├── Chart.yaml
│   ├── values.yaml
│   ├── values.local.yaml.example
│   └── templates/
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── ingress.yaml
│       ├── configmap.yaml
│       ├── _helpers.tpl
│       ├── servicemonitor.yaml
│       └── scaledobject.yaml
├── docker/
│   └── Dockerfile.crust
├── config/
│   ├── rules.yaml
│   └── provider.yaml.example
├── .gitignore
└── README.md
```

## Code Style
- YAML: 2-space indentation, comments above keys, no trailing whitespace
- Helm templates: follow standard _helpers.tpl naming conventions
- Ansible: one role per concern, idempotent tasks, use `changed_when`/`failed_when` explicitly

## Testing Strategy
- Helm chart: `helm lint` + `helm template --debug` for rendering checks
- Ansible: `ansible-playbook --syntax-check` + `--check` mode (dry-run)
- Integration: deploy to RPi4B test cluster, verify with `curl http://crust.lan:9090/v1/models`
- Load test: simulate 5-10 concurrent agent requests, verify HPA scales replicas

## Boundaries
- **Always**: lint before deploy, vault-encrypt secrets, example files for all secret-containing files
- **Ask first**: changing k8s distribution, adding new Helm repos, modifying Crust security rules
- **Never**: commit real secrets to git, modify Crust binary itself, run `k3s kubectl delete` on production without confirmation

## Success Criteria
- [ ] Ansible `bootstrap.yml` deploys k3s + Helm + Crust + Prometheus stack in one run
- [ ] Crust gateway responds to OpenAI-compatible requests on port 9090
- [ ] OpenCode agent can connect via `OPENAI_BASE_URL=http://crust.lan:9090/v1`
- [ ] KEDA auto-scales Crust replicas from 1→3 under load (10 concurrent agents)
- [ ] Prometheus scrapes Crust metrics; Remote Write delivers them to LAN Grafana
- [ ] `.gitignore` excludes all secret files; example templates are complete

## Open Questions
- Static IP or mDNS for `crust.lan` hostname resolution?
- TLS cert: self-signed or Let's Encrypt (via cert-manager)?
