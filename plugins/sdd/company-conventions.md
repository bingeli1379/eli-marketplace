# Company Conventions

Company-specific workflow overrides. These are **not** part of the core sdd methodology — they reflect internal team habits and can be removed entirely by deleting this file and its references.

## Pre-lint Skip Rules

| Condition | Action |
|---|---|
| Project tech stack includes ASP.NET / .NET (detected via `.csproj`, `.sln`, or `config.yaml` context) | Skip the .NET tooling only (e.g. `dotnet format`); lint for any other stack in the same repo still runs |

When a skip rule matches:
- **setup**: Do not generate `lint_commands` entries for the matched tooling (e.g., skip `dotnet format`)
- **apply / quick**: Drop the matched tooling's entries from the pre-lint step and from `lint_commands` in agent prompts. With nothing left, skip the pre-lint commit step entirely and agents commit without running lint.
