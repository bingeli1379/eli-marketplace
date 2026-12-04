<!-- Each group = one reviewable unit = one final commit after squash. -->
<!-- Each group contains a single agent type, and its tasks sit in one app (one language/framework). Group heading describes the concern, not the agent type. -->
<!-- Dependency annotation: `depends: N[, M...]` wrapped in an HTML comment on the heading line. Omit if no dependency. -->
<!-- Valid agent tags: references/agent-routing.md (core plugin) › Core roles and Stack packs — core tags, Known tags, and any tag an installed pack declares. -->
<!-- NOTE: Unit tests are included within implementation tasks (TDD). E2E tests get their own group. -->

<!-- Example: a "User Search" feature split into reviewable units -->

## 1. Search API and service layer

Reference: DB access → src/Api/Orders/OrderRepository.cs; DI → src/Api/Startup.cs; error handling → Result pattern in OrderService.cs

- [ ] 1.1 (Backend) Add SearchService with keyword filtering, test first
- [ ] 1.2 (Backend) Add SearchController endpoint with filtering and pagination

## 2. Search page and composables  <!-- depends: 1 -->

Reference: data fetching → app/composables/useOrders.ts; page layout → app/pages/orders/index.vue

- [ ] 2.1 (Frontend) Add useSearch composable, test first
- [ ] 2.2 (Frontend) Create SearchPage component with search input and result list

## 3. Search E2E acceptance tests  <!-- depends: 1, 2 -->

- [ ] 3.1 (E2E) Write E2E test for user searches by keyword
- [ ] 3.2 (E2E) Write E2E test for empty search results

<!-- Example: a refactoring change — each group = one type of mechanical operation -->

<!-- ## 1. Remove empty script setup blocks -->
<!-- - [ ] 1.1 (Frontend) Remove empty <script setup> blocks in all components -->

<!-- ## 2. Reorder SFC to script-template-style -->
<!-- - [ ] 2.1 (Frontend) Reorder SFC blocks to script-template-style in all components -->
