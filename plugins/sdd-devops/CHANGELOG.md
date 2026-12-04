# Changelog

## [1.2.0] - 2026-12-04

### Changed
- The DevOps engineer is found by sdd from its name and keeps taking `(DevOps)` tasks.

## [1.1.5] - 2026-12-03

### Changed
- DevOps, Docker, Kubernetes and GKE skills are updated to their latest upstream guidance, including new GitLab CI and container publishing references.

## [1.1.4] - 2026-11-15

### Fixed
- The agent now loads the Docker, Kubernetes, GKE and GitLab skills when the repo shows it needs them. Before, only the CI skills were ever loaded, and the .NET CI guide could be applied to a Node project.
- Skills that overlap now say which one applies, so the right guide loads for a pipeline or cluster question.

## [1.1.3] - 2026-10-09

### Removed
- The engineer's generic security checklist. Its repo-specific items (non-root images, pinned tags, secrets by reference, ingress TLS) remain in its conventions.

## [1.1.2] - 2026-09-14

### Changed
- The agent no longer carries textbook code samples. They pulled it toward copying a typical shape instead of the one your repo already uses, which is the opposite of what it is told to do. It keeps what only it can supply: the signals that identify your stack, which skill to load for which job, and any place it overrides a bundled best-practice skill.

## [1.1.1] - 2026-09-09

### Fixed
- The Dockerfile examples now state that their image tags (`sdk:8.0`, `node:20-alpine`, `postgres:17`) are illustrative and that the runtime the repo actually targets is the one to pin.

## [1.1.0] - 2026-08-22

### Added
- Diagnosing a GKE pod that will not start or keeps restarting — CrashLoopBackOff, OOMKilled, ImagePullBackOff, Pending — working from its logs and events to the cause.
- GKE workload autoscaling: horizontal and vertical autoscalers, and right-sizing a workload's CPU and memory requests, with example manifests you can copy.
- GKE workload reliability: disruption budgets, liveness / readiness / startup probes, graceful shutdown, spreading replicas across failure domains. Cluster-level topology stays with the existing Kubernetes guidance.

## [1.0.4] - 2026-08-04

### Fixed
- The GitLab CI guidance described what it covers instead of when it applies, so it competed with its neighbours for the same request. It now states the situation that should reach it, which is what decides whether the right one loads.

### Changed
- The pack carries a name in the plugin list and is described as a stack pack, so the sdd family reads as one set rather than separate entries.

## [1.0.3] - 2026-07-25

### Changed
- Refreshed the bundled Docker and CI/CD skills from upstream, including expanded Docker guidance.

## [1.0.2] - 2026-06-24

### Changed
- The DevOps engineer reasons more deeply (higher reasoning effort) for more thorough implementation and review.

## [1.0.1] - 2026-06-22

### Changed
- The DevOps engineer now loads GitLab CI guidance only when the project actually uses GitLab CI (and GitHub Actions guidance for GitHub projects), instead of always assuming GitLab.

## [1.0.0] - 2026-06-19

### Added
- Initial release. Bundles the DevOps engineer and its DevOps skills, extracted from the sdd core plugin. Install alongside sdd (pulled in automatically as a dependency) to add DevOps support to the spec-driven workflow.
