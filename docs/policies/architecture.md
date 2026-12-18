# Architecture policy

## Boundaries

- The system follows hexagonal architecture. Each module has a domain, ports and adapters.
- The domain does not import adapters. Architecture tests in `tests/architecture/` verify it in CI.
- Modules use each other only through ports.

## Port changes

1. The module's specialist proposes the change.
2. Architecture reviews its effect on other modules and gives a verdict.
3. A person approves the pull request. `CODEOWNERS` enforces it on `src/*/ports/`.

## Contracts

- `contracts/` holds the API contracts that other repositories consume. Each version is published with a tag or release.
- A breaking change needs a person's approval and a ticket in each consumer's project.

## Documentation

- Architecture maintains `docs/`, except `docs/modules/`, where each specialist documents its module.
- Decisions that are costly to reverse are recorded in `docs/architecture/decisions/`, numbered, with context, decision and consequences.
