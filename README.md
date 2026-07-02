# AI Gateway Stack

Kubernetes-native AI gateway for local networks. Serves 1–10+ OpenCode agents through a [Crust](https://github.com/BakeLens/crust) security gateway with automatic scaling, GitOps-style deployment via Ansible + Helm, and Prometheus metrics shipped to an existing LAN Grafana instance.

## Architecture

```mermaid
graph TB
    subgraph "Control Machine"
        A[Ansible] -->|SSH| B
    end

    subgraph "Remote Machine RPi4B"
        B[k3s Cluster]
        B --> C[Helm: Crust Gateway<br/>port 9090]
        B --> D[Helm: kube-prometheus-stack]
        B --> E[KEDA Autoscaler]
        C -->|metrics| D
        D -->|Remote Write| F[LAN Grafana]
    end

    G[OpenCode Agents] -->|HTTP| C
```

## Deployment Flow

```mermaid
sequenceDiagram
    participant C as Control Machine
    participant R as Remote Machine (RPi4B)

    C->>R: ansible-playbook bootstrap.yml
    R-->>C: Install k3s + Helm + KEDA
    C->>R: ansible-playbook deploy.yml
    R-->>C: Install Crust chart + Prometheus
    Note over R: Gateway ready on port 9090
    C->>R: ansible-playbook upgrade.yml
    R-->>C: Rolling update of Crust
```

## Quick Start

```bash
# Bootstrap k3s + deploy everything
ansible-playbook ansible/playbooks/bootstrap.yml --ask-vault-pass

# Verify the gateway
curl http://crust.lan:9090/v1/models

# Point your agent
export OPENAI_BASE_URL=http://crust.lan:9090/v1
```

## Project Structure

```
├── ansible/          # Deployment automation (k3s → Helm → config)
│   ├── playbooks/    # bootstrap, deploy, upgrade
│   ├── roles/        # k3s, helm, crust, monitoring
│   └── inventory/    # hosts + vault (gitignored)
├── helm/charts/crust/  # Helm chart for Crust gateway
├── docker/           # Multi-arch Dockerfile for Crust
├── config/           # Crust rules + provider config
├── gwrepo/           # Crust source clone (gitignored)
└── SPEC.md           # Full specification
```

## Secrets Management

All secrets are encrypted with `ansible-vault`. Git contains only `.example` stubs:

| Secret File | Git |
|-------------|-----|
| `vault.yaml` | `vault.yaml.example` |
| `hosts.yaml` | `hosts.yaml.example` |
| `values.local.yaml` | `values.local.yaml.example` |
| `config/*.local.yaml` | `provider.yaml.example` |

```bash
ansible-vault edit ansible/inventory/group_vars/all/vault.yaml
ansible-playbook ansible/playbooks/deploy.yml --ask-vault-pass
```

## Prerequisites

- Remote machine with ARM64 (RPi4B) or AMD64, minimal OS
- SSH access from control machine
- Existing Grafana instance on LAN (for metrics)
