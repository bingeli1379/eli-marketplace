# Changelog

## [1.3.1] - 2026-12-07

### Fixed
- EF Core work now loads the EF Core skill even when the question looks familiar, so you get this pack's conventions (when a bulk change should use `ExecuteUpdateAsync`) and recent EF behaviour such as named query filters, instead of a generic answer from memory.
- Skills no longer describe themselves as .NET 10 only, so projects on other modern .NET versions reach them too. The .NET engineer now targets the C# version your project's SDK ships, instead of a fixed C# 12–13 range that was already out of date.

## [1.3.0] - 2026-12-04

### Changed
- The .NET engineer takes `(Backend)` tasks, including pages the server renders itself such as WebForms, and is found by sdd from its name; in a project that also has another backend pack, sdd picks it for the C# code.

## [1.2.5] - 2026-12-03

### Fixed
- The .NET skills no longer send the agent looking for companion skills and architecture decisions from their source project that are not bundled here; the agent follows your repo's own structure instead.

### Changed
- ASP.NET skills are updated to their latest upstream guidance, including new references for EF Core 10, API versioning and HttpClient resilience.

## [1.2.4] - 2026-11-15

### Fixed
- The agent now loads the NUnit, gRPC and upgrade skills when a task needs them, and uses HybridCache as the default cache for a new project, which also runs on .NET 8 and older frameworks.
- Rate limiting on your own endpoints now reaches the minimal-API guide instead of the outbound-resilience one.

## [1.2.3] - 2026-09-14

### Changed
- The agent no longer carries textbook code samples. They pulled it toward copying a typical shape instead of the one your repo already uses, which is the opposite of what it is told to do. It keeps what only it can supply: the signals that identify your stack, which skill to load for which job, and any place it overrides a bundled best-practice skill.
- It also keeps the two places it overrides `dotnet-best-practices`, on XML documentation and on the test stack, and the markers that identify a legacy ASP.NET project so Clean Architecture is not forced onto one.

## [1.2.2] - 2026-09-09

### Fixed
- The API standards still said "XML doc comments on all endpoints", contradicting the rule two sections above that limits them to a published API surface. Endpoints get XML docs only where the repo already documents its own.

## [1.2.1] - 2026-08-23

### Changed
- The .NET engineer now treats every concrete tool named by the always-loaded best-practices guide as a suggestion. That guide is mirrored from a general catalogue and had only been overridden on the question of comments, so its choice of test framework read as authoritative — and it disagrees with both this pack's own defaults and the projects it runs against. The test framework, assertion library and mocking library are taken from a test file already in the project, and sections covering stacks a project does not use are set aside the same way.

## [1.2.0] - 2026-08-05

### Changed
- The .NET engineer no longer adds XML documentation comments to ordinary internal service code. Two of the guides it always loads disagreed — one asked for full XML docs on every public member, the other says comments default to none — with nothing saying which wins. XML docs are now for a published API surface, where someone in another repo reads them; for internal code the project's own habit decides, and if its existing public members have none, yours do not get them either.

## [1.1.3] - 2026-08-04

### Fixed
- The gRPC guidance described what it covers instead of when it applies, so it competed with its neighbours for the same request. It now states the situation that should reach it, which is what decides whether the right one loads.

### Changed
- The pack carries a name in the plugin list and is described as a stack pack, so the sdd family reads as one set rather than separate entries.

## [1.1.2] - 2026-07-25

### Changed
- Refreshed the bundled .NET skills from upstream — authentication, minimal APIs, resilience, and gRPC guidance are all current again.

## [1.1.1] - 2026-06-24

### Changed
- The .NET engineer reasons more deeply (higher reasoning effort) for more thorough implementation and review.

## [1.1.0] - 2026-06-22

### Added
- The pack now bundles the error-handling, caching, resilience, and authentication skills (moved here from core), and the .NET engineer loads them automatically when designing an error strategy, adding caching or Polly resilience, or wiring JWT/Identity authorization.

## [1.0.0] - 2026-06-19

### Added
- Initial release. Bundles the ASP.NET / .NET backend engineer and its ASP.NET / .NET backend skills, extracted from the sdd core plugin. Install alongside sdd (pulled in automatically as a dependency) to add ASP.NET / .NET backend support to the spec-driven workflow.
