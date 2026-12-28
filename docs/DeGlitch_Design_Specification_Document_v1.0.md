---
title: "DēGlitch — Design Specification Document"
subtitle: "System Architecture, Data Flow and User Experience Design"
author: "DēGlitch — Team E"
date: "25 November 2026"
lang: en-GB
---

\newpage

# Document Control

| Field | Value |
|---|---|
| Document ID | DG-DSD |
| Document title | DēGlitch — Design Specification Document |
| Version | 1.0 |
| Date | 25 November 2026 |
| Owner | DēGlitch — Team E |
| Status | Final controlled design baseline for the course-stage project; implementation and platform-specific release approval remain separately gated |
| Authority | Companion design to DēGlitch SRS v1.5 |
| Primary audience | Developers, testers, UI/UX designers, technical leads and project stakeholders |
| Supersedes | Version 0.1; does not replace DG-SRS v1.5 or the supporting DG-ARCH v1.5 design reference |

## Revision History

| Version | Date | Change |
|---|---|---|
| 0.1 | 19 Nov 2026 | Initial integrated design specification covering system architecture and user experience. |
| 1.0 | 25 Nov 2026 | Issued the controlled course-stage design baseline for DēGlitch — Team E. The specification defines system architecture, component responsibilities, data flows, runtime interactions, data design, external interfaces, security and privacy controls, user journeys, screen behaviour, accessibility, ethical engagement, implementation responsibilities and tester handoff. Open SRS decisions remain explicit and are not represented as implementation approvals. |

## Related Controlled Artefacts

| Artefact | Authority / purpose | Relationship to this document |
|---|---|---|
| DēGlitch Software Requirements Specification v1.5 (`DG-SRS`) | Authoritative product scope, normative requirements, use cases, acceptance criteria and open product decisions. | This design document explains how the requirements may be realized. It cannot add or override a requirement. |
| DēGlitch Architecture Description v1.5 (`DG-ARCH`) | Companion architecture reference containing the logical component model, trust boundaries, API concepts, conceptual entities and AI/data contracts. | Provides supporting design detail. Proposed technology choices and interfaces require technical-owner approval before implementation. |
| Complete Light-Mode UI Specification (36-page project reference; 48 screen concepts) | Earlier mobile-first screen inventory and visual concept reference. | Design input only. Every screen is allocated against the SRS v1.5 course scope in §16. |
| Responsive Desktop/Tablet Dashboard Prototype (HTML project reference) | Refined dashboard visual and interaction prototype with desktop/tablet/mobile responsive rules. | Visual and interaction reference only. Simulated actions and sample measurements are not live system behaviour. |

## Document Authority and Reading Rules

1. **The SRS controls scope.** A design element in this document, a screen mock-up or an older prototype does not make a capability a Core Release 1 requirement.
2. **Design proposals are not implementation evidence.** A component, API route, store, server region or platform adapter described as proposed is not considered deployed until a versioned implementation and verification record proves it.
3. **Open decisions stay open.** The SRS decisions D-01 through D-15 are not silently resolved by this design document. Where an open decision blocks a design detail, this document records the safe default and the required approval gate.
4. **Examples are illustrative.** Sample server names, flags, latency values, health scores, percentages, device names and activity profiles are examples unless a test fixture explicitly identifies them as test data.
5. **No payment design is included.** Subscription plans, checkout, billing, invoicing, refunds, payment-provider integration and entitlement enforcement are excluded from this course-stage design.
6. **Final document status is not product release status.** Version 1.0 is the final controlled design baseline for this course-stage handover. It does not certify that components are implemented, that any operating-system tunnel integration is verified, that endpoints/services are deployed, or that a release is approved. Those claims require separate implementation and test evidence under DG-SRS v1.5.
7. **Course presentation implementation expectation.** The Core Release 1 behaviours defined here are the intended course demonstration scope and are expected to be implemented and demonstrated before the final presentation. The implementation team must track actual progress and evidence separately; this document marks design presence, not current code status. If a feature cannot be completed, it must be disclosed clearly in the presentation and tracked for a later revision rather than represented as working.
8. **Decision traceability is mandatory.** D-01 to D-15 in DG-SRS remain open where the SRS says they are open. The additional design decisions in §21 refine design choices; they do not silently close SRS decisions or amend the SRS.

## How to Use This Document

**Developers and designers:** use Part I for component boundaries, contracts, data flows, runtime sequences and trust rules; use Part II for navigation, user journeys, screen behaviour, responsive layouts, accessibility and visual tokens. Use Part III for decisions, ownership and change handoff.

**Testers and QA specialists:** derive test scenarios from the documented states, errors and user journeys, then trace them to the SRS. The SRS test catalogue remains the pass/fail authority. Remote contributors should link every change to its requirements, design views and evidence; a screenshot or prototype interaction is not proof of implemented behaviour.

\newpage

# Contents

The chapter index below provides a structured guide to the document. The Word and PDF editions also provide navigable heading structure.

| Section | Design content | Page |
|---|---|---:|
| — | **Executive Summary** | **6** |
| — | **Part I — System Design Description** | **7–51** |
| 1 | Purpose, Scope and Design Basis | 7 |
| 2 | Stakeholders, Users and Concerns | 10 |
| 3 | System Context and Boundaries | 15 |
| 4 | Architecture Overview | 16 |
| 5 | Data-Flow Design | 24 |
| 6 | Runtime Interaction and Sequence Design | 30 |
| 7 | Connection State Model and Error Handling | 37 |
| 8 | Data Design and Logical Model | 40 |
| 9 | External Interfaces and Contracts | 45 |
| 10 | Security, Privacy and Safety Design | 48 |
| 11 | Deployment and Environment Design | 51 |
| — | **Part II — User Experience and Interface Design** | **52–69** |
| 12 | Experience Strategy and Information Architecture | 52 |
| 13 | User Journeys and Interaction Patterns | 54 |
| 14 | Screen Design Specification | 56 |
| 15 | Visual and Responsive Design System | 62 |
| 16 | Screen Inventory and Course Scope Allocation | 64 |
| — | **Part III — Quality, Engagement and Handover** | **70–82** |
| 17 | Ethical Engagement and User Retention Strategy | 70 |
| 18 | Accessibility, Localization and Content Design | 72 |
| 19 | Design Verification and Handoff | 72 |
| 20 | Distributed-Team Working Agreement | 74 |
| 21 | Design Decision and Open-Issue Register | 76 |
| 22 | Risks and Design Safeguards | 80 |
| 23 | Course Implementation and Delivery Boundary | 80 |
| — | **Appendices A–C** | **83–85** |

\newpage

# Executive Summary

DēGlitch is a client application for user-controlled VPN connectivity and connection awareness. Its core value is not a collection of independent screens; it is a coherent loop in which the application obtains permitted network context, reports the connection state confirmed by the operating-system/tunnel adapter, helps the user select an authorized endpoint, provides explainable recommendations when evidence is sufficient, supports on-demand diagnostics and offers user-controlled Lite Mode.

The design separates three important paths:

1. **User-interface and application-control path:** user actions move through the Flutter presentation and application-coordination layers to domain services.
2. **Control/metadata path:** only approved endpoint metadata or other explicitly enabled metadata services may communicate with the application through an authenticated interface. These services do not carry VPN user payload traffic.
3. **VPN data path:** user traffic passes through the platform tunnel adapter to the authorized VPN endpoint. It does not pass through the application metadata API, the AI provider or support services.

The system must always report uncertainty honestly. The adapter is authoritative for tunnel lifecycle state. A user tapping Connect, a pending request, a green design mock-up or a sample metric does not prove that a tunnel is connected. Missing, stale, unsupported or fixture-only measurements must be identified as such.

The document integrates the technical design and user-experience design because developers and testers may be geographically separated. It is structured into distinct parts so each discipline can find its required detail while using the same identifiers, data contracts and release boundaries.

# Part I — System Design Description

# 1. Purpose, Scope and Design Basis

## 1.1 Purpose

This document is the engineering and interaction blueprint for DēGlitch. It describes the intended system structure, principal responsibilities, data movement, component interactions, user-facing behaviour, failure handling, privacy/security boundaries and handoff evidence needed for distributed implementation and testing.

It is deliberately more detailed than a product overview. A developer should be able to identify which component owns a behaviour, what information it receives, what it returns, which component is authoritative, what happens when a dependency fails and which SRS requirement governs the behaviour. A tester should be able to derive normal, alternate and failure scenarios without guessing what a screen or service is intended to do.

## 1.2 Scope Baseline

The controlling baseline is DēGlitch SRS v1.5. The SRS defines Core Release 1 as the release baseline around UC-01 through UC-09 plus UC-11 and UC-12 only when the account-service decision and approval conditions are satisfied. UC-10 is a build/install/release-verification procedure, not an end-user product use case.

| Capability area | Design disposition | Design boundary |
|---|---|---|
| Onboarding and permission explanation | Core Release 1 | Explain what the application does and why permissions are needed. Declining a permission must produce a safe, understandable limitation. |
| Connect/disconnect and visible connection state | Core Release 1 | User-requested actions; the selected platform adapter is the authoritative source of resulting state. |
| Local connection-profile import and management | Core Release 1 | Validate profile structure and keep secret material in platform-protected storage. |
| Browse/select configured endpoints | Core Release 1 | Only authorized entries with a valid profile mapping may be used. Search/filter/favourites are deferred. |
| Explainable recommendation | Core Release 1 | Versioned rule-based baseline first; use approved, fresh inputs; return insufficient-data or no-candidate results honestly. |
| On-demand diagnostics | Core Release 1 | Only supported measurements; show source, time and units; do not inspect browsing content or packet payloads. |
| DēGlitch Lite | Core Release 1 | The parent toggle applies exactly three child controls: pause scheduled catalogue refresh while preserving manual refresh; defer non-essential background synchronization while preserving authentication, security, configuration integrity and adapter connection state; and reduce non-essential interface animation without hiding information or controls. These are REQ-LITE-001/002/003. |
| Optional local connection history | Core Release 1 | Local-only by default; user can view and clear it. Cloud sync is not implied. |
| Interruption and failure recovery | Core Release 1 | Refresh from adapter state; do not leave a stale Connected indicator. |
| Optional-service outage handling | Core Release 1 where an optional service is configured | Keep unrelated local features usable; do not fabricate remote data. |
| Registration, sign-in, recovery and account session | Conditional | Only after D-02 selects and approves the identity/account service and security contract. |
| AI chat, predictive preference inference and remote chat history | Deferred | Requires separate provider, consent, privacy, retention, governance and verification decisions. |
| Push notifications and support-ticket submission | Deferred | Not a Core Release 1 dependency. In-app state must remain available independently. |
| Search/favourite endpoint directory, Network Boost and production operations portal | Deferred | Requires separate service and operational design. |
| Automatic failover, automatic endpoint switching, split tunnelling, always-on VPN and kill switch | Excluded unless separately specified and approved | Platform-specific behaviour and acceptance evidence would be required before enabling any of these. |
| Subscription, payment, billing and entitlements | Out of scope | Explicitly excluded from this course-stage design. |

## 1.3 Design Goals

- Make the system understandable to a developer who has not participated in previous design discussions.
- Make normal, alternate and failure behaviour explicit enough for remote testers to write repeatable tests.
- Preserve a clear separation between requirements, design proposals, implemented code and verified release behaviour.
- Minimize data collection and keep tunnel secrets out of ordinary application storage, logs, repositories, analytics and AI prompts.
- Make connectivity decisions explainable and user-controlled.
- Support constrained devices and unstable networks without promising unmeasured speed, battery or data savings.
- Maintain a coherent user experience across screen sizes without implying that all target platforms have verified VPN support.
- Make component ownership, API/data contracts, event ordering and error semantics sufficiently explicit for remote contributors to work without relying on undocumented verbal decisions.
- Encourage continued use through reliable connectivity, useful explanations and controllable alerts rather than attention-maximizing or coercive mechanics.

## 1.4 Design Principles

1. **Truthful state over optimistic presentation.** The adapter's reported state wins over a button animation or cached UI value.
2. **Local-first for sensitive connection material.** The device owns profile secrets and the tunnel lifecycle.
3. **Separate control plane from VPN data plane.** Metadata APIs must not become a path for user tunnel payload traffic.
4. **User confirmation for consequential actions.** A recommendation is not permission to connect, disconnect, switch endpoint or change OS network settings.
5. **Evidence-aware intelligence.** Recommendations may use only approved, sufficiently fresh data. Missing data means unknown, not a guessed value.
6. **Graceful degradation.** A remote metadata outage must not disable unrelated local functions.
7. **Privacy by purpose.** Every collected field must have a defined purpose, source, retention rule and owner.
8. **Accessibility and localization are design inputs.** They are not a final cosmetic pass.
9. **Progressive disclosure.** Show a useful default view first; provide technical detail when the user requests it.
10. **Low-attention utility.** DēGlitch should work reliably in the background. The design must not optimize for unnecessary screen time.

# 2. Stakeholders, Users and Concerns

## 2.1 Stakeholder Register

A stakeholder is any person, group or external system with an interest in the system's behaviour or quality. The table distinguishes product users from people responsible for building, operating or evaluating the product.

| Stakeholder | Concern and information needed | Main design view |
| --- | --- | --- |
| End user | Stable, understandable and user-controlled connectivity; privacy; low resource overhead. Handoff information: Screens, actions, explanations, state/error behaviour, settings and data controls | User experience and task-flow view |
| User on a constrained network/device | Clarity when metrics are absent, low data/resource use, predictable recovery. Handoff information: Lite Mode behaviour, unsupported metrics, offline states, recovery path | Context and resilience view |
| Product owner | Scope, priorities, risk, change control and evidence. Handoff information: Release boundaries, stakeholder concerns, decision gates and traceability | Governance and scope view |
| Client/UI developer | Component boundaries, state ownership, navigation, layouts and interface contracts. Handoff information: Component design, screen contracts, responsive behaviour and data states | Logical component and UX view |
| Network/tunnel developer | Platform APIs, profile handling, permissions and authoritative tunnel state. Handoff information: Adapter contract, secret boundary, connection sequence and platform qualification | Runtime and trust-boundary view |
| Backend/API developer (only if service enabled) | Auth, API schema, catalogue freshness, data ownership and failure handling. Handoff information: External interface contracts, service trust boundary and decision register | Interface and deployment view |
| QA/test engineer | Deterministic test cases, expected outcomes and test evidence. Handoff information: Preconditions, sample inputs, state transitions, error cases and requirement mapping | Scenario and verification view |
| Security/privacy specialist | Secret handling, access control, telemetry minimization and consent. Handoff information: Data classification, trust boundaries, threat controls and retention | Security/data-flow view |
| Accessibility/localization specialist | Discoverability, readable content, assistive technology and translation quality. Handoff information: Navigation, control names, text scaling, focus order, reduced motion and locale fallback | UX quality view |
| Operations/support roles | Future observability, support evidence and service ownership. Handoff information: Deferred-service boundary, audit and incident assumptions | Future operational view; not Core Release 1 runtime scope |
| Course supervisor | Completeness, design reasoning, diagrams and professional communication. Handoff information: Stakeholder analysis, data flow, interaction, usability and verification | Document overview and traceability view |

## 2.2 User Profiles (Design Hypotheses)

The following are design personas for evaluating interface choices. They are hypotheses derived from the product context, not results of completed user research. They should be validated with representative users before a public launch.

| Design persona | Context, goal and likely difficulty | Design response |
| --- | --- | --- |
| The everyday mobile user | Wants to connect quickly and know whether the tunnel is active. Likely difficulty: Technical terms and confusing connection states | One prominent connection control; plain-language status; details on demand |
| The user on unstable mobile data | Moves between Wi-Fi and mobile networks and may experience dropped connectivity. Likely difficulty: Stale metrics, interrupted requests and limited data | Clear network-change state, source/freshness labels, safe retry and Lite Mode |
| The privacy-conscious user | Wants to know what is protected and what data leaves the device. Likely difficulty: Unclear telemetry and overbroad permissions | Purpose explanations, visible privacy controls and no secret/browsing-content collection |
| The technically curious user | Wants diagnostics, server detail and reasons behind recommendations. Likely difficulty: A simplified dashboard may hide useful technical detail | Expandable diagnostic detail, units, timestamps and recommendation reasons |
| The low-resource device user | Uses an older device, limited memory or low battery. Likely difficulty: Heavy dashboards, frequent polling and unnecessary animation | Reduced motion, lightweight rendering, controlled monitoring frequency and Lite Mode |
| The user with accessibility needs | Uses text scaling, keyboard, screen reader or reduced motion. Likely difficulty: Icon-only controls, poor contrast and focus loss | Semantic labels, visible focus, scalable layout, contrast and motion preferences |

## 2.3 Stakeholder-to-View Mapping

This document uses a small set of views to prevent one diagram from becoming overloaded:

- **Context view:** system boundary and external actors.
- **Logical component view:** responsibilities inside the DēGlitch client and optional services.
- **Data-flow view:** where information originates, moves, is transformed and is stored.
- **Runtime sequence view:** ordered interactions for connect, recommendation and interruption.
- **Information-architecture view:** navigation and screen grouping.
- **Interaction view:** what the user does and what the interface returns.
- **Security view:** trust boundaries, secrets and allowed data flows.
- **Verification view:** SRS requirements mapped to design elements and test evidence.

# 3. System Context and Boundaries

## 3.1 Context Diagram

![DēGlitch context diagram showing the end user, Flutter client, operating-system/tunnel adapter, authorized endpoint, optional metadata/account services and the separate VPN data path.](DeGlitch_DSD_Assets_v1.0/system_context.png)

The client interacts with the user and the selected operating system. A platform-specific tunnel adapter mediates VPN lifecycle requests and reports authoritative state. An authorized endpoint/configuration source provides permitted endpoint metadata or profile configuration. Optional identity, metadata, AI, notification, support and operations services are conditional or deferred; they are not assumed to be deployed.

## 3.2 Trust and Traffic Boundaries

| Boundary | Contents | Design rule |
|---|---|---|
| Device/application boundary | Flutter UI, application coordinator, profile manager, local settings/history and diagnostic presentation | Client components use only approved local data and platform interfaces. |
| Platform-protected secret boundary | Private keys, raw tunnel configuration, credentials and tokens required by the tunnel/provider | Use OS/platform protected facilities. Do not copy secrets into general-purpose local stores, Firestore, API payloads, AI prompts, logs, screenshots or source control. |
| Control/metadata boundary | Optional authenticated API, endpoint catalogue metadata, account/consent metadata and approved operational information | Use explicit schemas, authentication and authorization. Do not route tunnel payload traffic through this boundary. |
| VPN data-plane boundary | Encrypted user traffic between device tunnel and authorized VPN endpoint | Data path is through the selected tunnel adapter to the authorized endpoint. It is separate from application metadata requests. |
| Third-party processing boundary | Optional AI provider, identity provider or notification/support provider | Disabled until purpose, provider, minimum data, consent, retention, security and failure behaviour are approved. |

## 3.3 Explicit Non-Goals

The Core Release 1 system is not designed to inspect users' browsing content, capture packet payloads for diagnostics, infer exact location, promise a fixed speed improvement, automatically switch endpoints, bypass platform permissions or silently change operating-system network settings. The document does not define production server procurement, a global endpoint fleet, subscription business logic or a public service-level availability guarantee.

# 4. Architecture Overview

## 4.1 Architectural Style

The recommended logical structure is a layered client with explicit ports/adapters around platform and remote dependencies. This is a design pattern, not a mandate to use a particular package structure or backend framework. The architecture is organized around responsibilities and stable interfaces so that a platform adapter or optional service can be replaced without rewriting the entire presentation layer.

![Layered DēGlitch logical architecture separating presentation, application coordination, domain services, adapters, local data, optional control plane and VPN data plane.](DeGlitch_DSD_Assets_v1.0/logical_architecture.png)

## 4.2 Logical Components

| Component | Responsibility and interface contract | Release status |
| --- | --- | --- |
| C-UI — Presentation layer | Screens, navigation, forms, accessible controls, state and error presentation Inputs: User actions, view state. Outputs: User commands, visual feedback. | Core |
| C-APP — Application/use-case coordinator | Orchestrates workflows, validates intent and coordinates domain services Inputs: UI commands, lifecycle events. Outputs: Service calls and view-state updates. | Core |
| C-CONN — Connection coordinator | Serializes connect/disconnect requests and reconciles adapter state Inputs: User request, profile reference, adapter events. Outputs: Normalized connection state. | Core |
| C-PROFILE — Local profile manager | Imports, validates, labels and references authorized local profiles Inputs: User-selected profile file, endpoint mapping. Outputs: Validated non-secret profile reference. | Core |
| C-ADAPTER — Platform network/tunnel adapter | Requests OS permission, initiates/stops tunnel and reports lifecycle events Inputs: Profile reference, connect/disconnect request. Outputs: Adapter-confirmed status and supported measurements. | Core, platform-qualified |
| C-CONTEXT — Context collector | Reads permitted OS/network indicators with source and timestamp Inputs: OS-exposed indicators, approved local context. Outputs: Normalized context snapshot. | Core, approved fields only |
| C-ENDPOINT — Endpoint catalogue adapter | Loads configured authorized endpoint metadata and freshness Inputs: Local catalogue or approved metadata source. Outputs: Eligible endpoint list and metadata. | Core, source-dependent |
| C-RECOMMEND — Recommendation service | Applies versioned rule-based ranking and produces reason codes or insufficiency Inputs: Approved context, eligible candidates, declared defaults. Outputs: Recommendation result. | Core; D-13 pending |
| C-DIAG — Diagnostics service | Runs explicitly requested supported diagnostics Inputs: User request, platform/probe measurements. Outputs: Timestamped diagnostic result. | Core |
| C-LITE — Lite Mode controller | Applies only approved non-essential activity reductions Inputs: User setting, platform capability. Outputs: Active setting and effective behaviour. | Core |
| C-HISTORY — Local history service | Stores and retrieves minimal local session summaries when enabled Inputs: Adapter session events. Outputs: Local history entries. | Optional Core |
| C-LOCAL — Local data boundary | Stores non-secret settings, metadata and optional local history Inputs: Domain data. Outputs: Persisted local records. | Core; exact store pending D-03 |
| C-IDENTITY — Identity adapter | Registration, sign-in, recovery and session integration Inputs: Credentials/tokens handled through approved provider flow. Outputs: Authenticated session result. | Conditional; D-02 |
| C-API — Control-plane API adapter | Calls approved metadata/account interfaces with typed errors and bounded retries Inputs: Approved request envelope. Outputs: Validated response or unavailable state. | Conditional; D-03/D-04/D-15 |
| C-AI — AI assistant gateway | Filters context, obtains grounded answer and safe fallback Inputs: Allowlisted context and consent. Outputs: Assistant response. | Deferred; D-05/D-06 |
| C-OPS — Operations and model governance | Endpoint operations, audit, model release and monitoring Inputs: Approved service metadata. Outputs: Operational state and audit evidence. | Deferred |

## 4.3 Component Ownership Rules

- The UI does not open a tunnel directly. It sends a use-case command to the application coordinator.
- The connection coordinator is the single client-side owner of connect/disconnect orchestration. It must prevent conflicting simultaneous requests and reconcile events from the adapter.
- The platform adapter is authoritative for actual tunnel state. The UI may show a local request-pending indicator, but it must not convert that into Connected.
- The profile manager owns validation and non-secret profile metadata. The secret itself remains within the protected platform storage boundary.
- The recommendation service must not perform a connection action. It returns an explanation and candidate reference; the user decides whether to proceed.
- The diagnostics service must not gather browsing content or packet payloads.
- Optional remote services must be accessed through adapters with explicit schemas, timeout/retry policies and unavailable states.

## 4.4 Technology Decision Boundary

Flutter is the current UI technology used in the project and the responsive HTML file is a web/tablet prototype. Neither establishes which production tunnel implementation or operating-system API will be approved. The project uses Firebase-related code in its current development context, but the authoritative production identity provider, data stores, API topology and retention design remain decision-controlled under D-02 and D-03. The earlier architecture description discusses PostgreSQL and Firestore as options; neither is declared the final authoritative production store by this document.

## 4.5 Component command and result contracts

The contracts below are technology-neutral logical interfaces. They define the minimum interaction shape, not Dart class names, package names or a final backend API. A platform or service adapter may add implementation-specific fields, but it must not weaken the invariants below.

| Contract | Request / input | Result / output | Owner and invariant |
|---|---|---|---|
| `ConnectionCommand` | `operation_id`; `action` (`connect` / `disconnect` / `refresh_state`); `profile_handle` for connect; request timestamp; source UI action | `operation_id`; accepted/rejected result; rejection reason code; current adapter-reported tunnel state; state observation time | C-CONN. Connect requires a validated non-secret handle and an approved adapter. A command acceptance is not a connected-state assertion. |
| `AdapterStateEvent` | Adapter/OS source; platform state; event time; optional monotonic sequence/version; platform error code | Normalized lifecycle state; source; event time; optional sequence; safe diagnostic code | C-ADAPTER/C-CONN. Adapter state is authoritative. Ignore or reconcile stale/out-of-order events. |
| `ProfileValidationResult` | Non-secret file handle/reference; detected format; validation request ID | `valid` / `invalid` / `unsupported`; safe reason codes; non-secret metadata; protected-store handle only on successful secure persistence | C-PROFILE. Raw configuration and secret fields must not be returned to C-UI or C-LOCAL. |
| `EndpointCatalogueResult` | Request time; source/configuration reference; optional cache policy | Eligible records; source and observed/refreshed time; freshness state; authorization/profile-mapping state; unavailable/error state | C-ENDPOINT. An endpoint without an authorized profile mapping is not connectable. |
| `ContextSnapshot` | Approved measurement field set; observation request ID | Per-field value/null, unit, method/source, observation time, availability and freshness status | C-CONTEXT. Unsupported or missing data remains unavailable, not a fabricated default. D-13 approves the subset required for recommendation. |
| `RecommendationResult` | Schema version; approved context; eligible candidate set; declared user priority or neutral default; method version | `ranked` / `insufficient_data` / `no_available_candidate`; candidate IDs; supported reason codes; input/method version; generated time | C-RECOMMEND. It is read/compute/explain only and cannot call C-CONN. |
| `DiagnosticReport` | User request ID; supported checks; platform capability snapshot | Overall partial/complete result; per-check outcome, source, method, value, unit, time and safe reason code | C-DIAG. Unsupported, unavailable, failed and timed-out checks must be distinguishable. |
| `LiteModePolicy` | User setting; platform capability; scheduled job registry, where configured | Effective child-control states; unsupported controls; resume/deferred-work indication | C-LITE. Never disables required authentication, security, configuration integrity or adapter-state work. |

### 4.5.1 Common result envelope

Every asynchronous domain result should carry a correlation/request ID, operation status, safe reason code where applicable, source/version metadata, observation or completion time and an optional retryability hint. UI text is authored from the safe reason code and localized catalogue; raw stack traces, secret values, provider response bodies and internal paths are not surfaced to users. Result status uses the following vocabulary where applicable: `success`, `pending`, `rejected`, `invalid`, `unavailable`, `unsupported`, `insufficient_data`, `no_available_candidate`, `failed`, `timed_out`, `cancelled`.

## 4.6 Component ownership and dependency direction

- C-UI depends on C-APP view-state/command contracts; it does not call C-ADAPTER, C-LOCAL or remote APIs directly.
- C-APP orchestrates use cases and owns request correlation, precondition evaluation and policy checks; it does not own raw profile secrets.
- C-CONN serializes connection operations and consumes C-ADAPTER events. C-ADAPTER is the only authority for tunnel lifecycle state.
- C-PROFILE owns format validation and the mapping from a user-visible local profile to an opaque protected handle. D2 is accessed through an approved protected-store API.
- C-CONTEXT owns measurement provenance and field availability; C-ENDPOINT owns catalogue eligibility/source/freshness; C-RECOMMEND consumes only their approved, typed outputs.
- C-DIAG performs only user-requested supported checks; C-LITE changes only its enumerated non-essential jobs/animation; C-HISTORY persists only optional approved non-secret summaries.
- C-LOCAL is not a secret vault. It stores ordinary settings and safe metadata only. D2 is a separate platform-protected security boundary.
- Optional control-plane adapters are accessed through a versioned service boundary and remain disabled until their SRS decisions are approved.

## 4.7 Platform qualification matrix

This matrix mirrors DG-SRS v1.5 §2.3. “Not verified” is the current documented evidence state, not a claim that a platform is technically incapable. The design does not advertise a VPN-capable platform until the exact device/OS/build/adapter row has release evidence.

| Platform family | UI launch | Tunnel lifecycle | Protected secret storage | Release claim |
|---|---|---|---|---|
| Android | Not verified in DG-SRS v1.5 | Not verified | Not verified | Not approved |
| iOS | Not verified in DG-SRS v1.5 | Not verified | Not verified | Not approved |
| macOS | Not verified in DG-SRS v1.5 | Not verified | Not verified | Not approved |
| Windows | Not verified in DG-SRS v1.5 | Not verified | Not verified | Not approved |
| Linux | Not verified in DG-SRS v1.5 | Not verified | Not verified | Not approved |

A platform qualification record must include exact model, OS version, app build, tunnel implementation/version, permission result, secure-storage mechanism, connect/disconnect result, adapter event evidence, interruption/error results and the applicable SRS test IDs.

# 5. Data-Flow Design

## 5.1 Level 0 — System Data Flow

![Level 0 data-flow view showing user requests, client processing, operating-system/tunnel adapter, authorized endpoint source, separate protected and non-secret stores, and VPN traffic.](DeGlitch_DSD_Assets_v1.0/dfd_level0.png)

| Flow ID | Source → destination | Data exchanged | Constraint |
|---|---|---|---|
| F-01 | E1 User → P0 DēGlitch client | User commands, profile selection, diagnostic request, Lite Mode setting and feedback | User intent must be explicit for network-changing actions. |
| F-02 | P0 client → E2 OS/tunnel adapter | Permission/connect/disconnect/state-query request and an opaque profile handle where required | The adapter resolves protected material through the platform-protected mechanism; the client does not pass raw secrets through the UI. |
| F-03 | E2 OS/tunnel adapter → P0 client | Adapter-confirmed lifecycle state, operation result, supported platform indicators | Preserve source/time; Unknown remains Unknown. |
| F-04 | E3 authorized endpoint source → P0 client | Endpoint metadata, authorization/profile mapping, catalogue state and freshness | Source/freshness must be shown; catalogue data is not live health unless measured and timestamped. |
| F-05 | P0 client → D1 local non-secret store | Settings, safe profile metadata, optional local history | No credentials, raw profile configuration or private key material. |
| F-06 | P0 client ↔ D2 protected secret store | Protected profile create/read/delete through platform-protected APIs; opaque handle returned | D2 is separate from D1; raw secret content is not exposed to UI, logs or general app persistence. |
| F-07 | E2 tunnel adapter → E4 authorized VPN endpoint | Encrypted user payload through the VPN data plane | Must not pass through P0 metadata API, AI provider, support or analytics. |
| F-08 | P0 client ↔ optional control plane | Approved metadata/account requests and typed responses | Disabled until relevant provider, purpose, authorization, privacy and interface decisions are approved. |

## 5.2 Level 1 — Independent Core Workflow Lanes

![Level 1 DFD showing separate profile, context/recommendation, diagnostics, tunnel-control and optional-history workflow lanes.](DeGlitch_DSD_Assets_v1.0/dfd_level1.png)

The lanes in the figure are independent use-case flows, not a single linear execution pipeline. The numbered processes are:

| Process | Inputs | Outputs | Persistent data / external dependency |
|---|---|---|---|
| P1 — Validate command (shared entry) | Typed user action, current capability and preconditions | Accepted/rejected command envelope and a routed use-case request | No secret persistence. |
| P2 — Import and validate profile | User-selected file handle/source, approved format rules | Validation status, safe metadata and opaque protected handle when valid | Raw profile/private-key material to D2 only; non-secret metadata to D1. |
| P3 — Collect context and endpoints | OS-exposed indicators, local context and authorized catalogue records | Provenanced ContextSnapshot and eligible endpoint candidates | Reads E2/E3; does not create unsupported data. |
| P4 — Generate recommendation | D-13-approved mandatory inputs, eligible candidates, declared or neutral preference and method version | Ranked candidates with reason codes, insufficient-data or no-eligible-candidate | No tunnel action; optional approved result persistence only. |
| P5 — Run diagnostics | User-initiated diagnostic command and supported measurements/probes | Per-check results, source, method, units, timestamps and limitations | No browsing content, packet payload or secret collection. |
| P6 — Control tunnel | Explicit user request, validated profile handle and adapter capability | Adapter request, operation result and adapter-confirmed state | Uses E2 and D2 protected handle; encrypted payload flows to E4. |
| P7 — Present result and optional history | Domain result and current authoritative adapter state | View state, safe next action and optional minimal session summary | D1 only when history is enabled. |

Data stores are not interchangeable. D1 is an ordinary non-secret persistence boundary. D2 is a platform-protected secret boundary. E2 supplies authoritative tunnel state; the UI cannot manufacture that state from a button event or request acknowledgement. E3 provides endpoint metadata; it does not itself prove tunnel connectivity.

## 5.3 Recommendation Data Flow

The following path is the intended Core Release 1 design. It remains subject to D-13 approval of the recommendation input schema and D-09 approval of the response-time objective. D-13 governs which measurements are mandatory for recommendation; it does not define every measurement collected by the platform adapter or every field in a diagnostic record.

- **Request:** the user opens or refreshes the recommendation view.
- **Context:** the client obtains permitted network indicators. Unsupported/denied fields are marked unavailable.
- **Eligibility:** endpoint candidates are filtered to those with an authorized profile mapping and acceptable catalogue status/freshness.
- **Validation:** mandatory input fields and freshness are checked before ranking.
- **Decision:** a versioned, deterministic, explainable rule-based baseline is used; a trained custom model is not assumed to be active. The intended comparator order is: (1) eligibility/authorization gate; (2) lower current, supported latency; (3) lower packet loss; (4) lower jitter; (5) lower server load only when that field is approved, current and comparable; (6) stable endpoint identifier as the final tie-breaker. A metric is omitted from ranking if the selected schema does not expose it. No opaque weighted score or synthetic health score is introduced. This ordering is recorded as design decision DD-01 and must be approved against the D-13 schema before implementation is treated as baselined.
- **Response:** return `ranked`, `insufficient_data` or `no_available_candidate`, candidate references, schema/method version and supported reason codes.
- **User control:** user examines, accepts, ignores or declines. Accepting a suggestion is not itself permission to connect; the normal Connect action and adapter confirmation still apply.

### 5.3.1 Candidate Input Groups (Decision-Controlled)

| Group | Fields (only if approved and exposed) | Required treatment |
|---|---|---|
| Request metadata | Schema version, request time, app build, platform/OS version | Used for reproducibility; not a user profile. |
| Connection context | Adapter state, access-network type, non-secret active-profile reference, selected endpoint reference | Accept only source-confirmed values. |
| Measurements | Latency, packet loss, jitter, throughput or signal values where exposed | Include units, method/source, observation time and availability. |
| Candidate eligibility | Endpoint ID, authorization/profile mapping, catalogue status and freshness | Ineligible or unauthorized endpoints are not ranked. |
| User preference | Declared preference or approved neutral default | Inferred preferences are excluded unless a later consent/release gate allows them. |

### 5.3.2 Recommendation eligibility, ordering and tie handling

1. Exclude any endpoint that is disabled, unauthorized, lacks an authorized profile mapping or has a catalogue state that fails the approved eligibility rule.
2. Confirm that every D-13 mandatory field is present, supported, associated with the correct candidate/context and within the approved freshness limit. If not, return `insufficient_data` rather than estimating.
3. Apply only the approved comparison fields. The lexicographic order above is a design proposal; its exact mandatory field set and freshness criteria remain blocked by D-13 until approved.
4. Do not compare values with different units, methods or observation windows as if they were equivalent. Record measurement method and source in the result explanation.
5. Use a stable endpoint identifier as a final deterministic tie-breaker. Do not use country flag, display order, user location or inferred activity as an undisclosed ranking feature.
6. A ranked result remains a suggestion. A user must initiate a separate Connect action; C-RECOMMEND has no call path to C-CONN.

## 5.4 Diagnostic Data Flow

Diagnostics start only after a user requests them. The service determines which checks are supported by the current platform/build, performs those checks, records method/time/duration/result and presents units and limitations. Per-check outcomes are `measured`, `unavailable`, `unsupported`, `failed` or `timed_out`. A numeric zero is a measurement only when the method actually measured zero; otherwise the field remains unavailable. `Passed`, `Warning` or `Problem` labels may be used only after a check method and threshold have been approved for the named platform/build. Until thresholds are approved, present the measured value and method without asserting a pass/fail diagnosis. Diagnostics must not inspect browsing content, packet payloads, raw tunnel configurations or private keys. The UI should show partial results when some checks are unsupported, rather than failing the whole diagnostic page without explanation. DD-02 records the detailed check-method/threshold design gate.

## 5.5 Local Profile Import Flow

1. User selects a file through an approved file-picker or profile-source mechanism.
2. Client checks file type, structure and required fields without logging or displaying secret contents.
3. Invalid input is rejected; the previously valid profile remains intact.
4. The validated secret material is placed or referenced in platform-protected storage.
5. The local metadata store keeps only a non-secret profile identifier, user-visible label and safe metadata.
6. The profile manager returns a non-secret profile reference to the connection coordinator.
7. Logs and diagnostic evidence record only result/status and safe correlation metadata.

## 5.6 Data-Flow Invariants

- The VPN payload path and the control/metadata path remain distinct.
- No private key, raw configuration, password or access token enters ordinary application persistence, analytics, logs or screenshots.
- Every measurement has source, timestamp, unit where relevant and availability status.
- Missing data is not replaced by a plausible-looking default.
- Cached and fixture data are visibly distinguished from live measurements.
- No recommendation result changes connection state without a separate user action.

# 6. Runtime Interaction and Sequence Design

The diagrams in this chapter are UML-style message sequences with participants, lifelines, ordered requests and responses. They describe logical behaviour, not exact Flutter classes or OS API method names. Platform-specific message details are added only after D-01 is resolved.

## 6.1 Connect / Disconnect Sequence

![Sequence — user-requested VPN connection, showing the UI, coordinator, protected profile boundary, tunnel adapter and endpoint interaction.](DeGlitch_DSD_Assets_v1.0/sequence_connect.png){width=90%}

| Step | Interaction | Required result |
|---|---|---|
| 1 | UI requests a fresh adapter state | Display the confirmed state or Unknown. |
| 2 | User taps Connect or Disconnect | Create a correlated operation ID and send one typed command to C-APP/C-CONN. |
| 3 | C-CONN validates platform capability and preconditions | Unsupported adapter or missing/invalid profile is rejected before a tunnel request. |
| 4 | C-PROFILE resolves an opaque protected profile handle | Raw profile bytes/private key do not enter C-UI or D1. |
| 5 | C-ADAPTER obtains OS permission when required and issues the request | Permission denial/rejection is an operation outcome, not a tunnel lifecycle state. |
| 6 | Adapter emits state events and/or the coordinator queries current state | Connecting/Connected/Disconnecting/Disconnected appear only when reported by the adapter. |
| 7 | UI displays authoritative state plus separate operation status | A pending request or timeout never becomes a false Connected/Disconnected claim. |
| 8 | Optional local history is updated | Only if enabled; store minimal non-secret facts. |

## 6.2 Recommendation Sequence

![Sequence — recommendation request, context/endpoint collection, ranking and user decision.](DeGlitch_DSD_Assets_v1.0/sequence_recommendation.png){width=90%}

The recommendation flow reads permitted context and eligible endpoint metadata, checks the D-13 schema/freshness requirements, applies a versioned deterministic rule set and returns either an explained ranking or an explicit insufficiency/no-candidate result. It must not call the tunnel adapter or change a setting. The user's later Connect action starts a separate UC-01 flow.

## 6.3 Profile Import and Protected Storage Sequence

![Sequence — importing a local tunnel profile while separating protected secret material from ordinary metadata.](DeGlitch_DSD_Assets_v1.0/sequence_profile_import.png){width=90%}

1. The user selects a profile through the approved file-selection mechanism.
2. C-PROFILE validates structure and required fields within a controlled parsing boundary; diagnostic output contains only safe reason codes.
3. If validation fails, the import is rejected and the prior valid profile remains unchanged.
4. If valid, raw profile/secret material is written through D2's platform-protected API. C-PROFILE receives an opaque handle.
5. D1 receives only profile ID, label, source, non-secret metadata and opaque protected handle reference.
6. If metadata persistence fails after protected storage succeeds, the workflow performs safe cleanup where supported; it does not delete or overwrite the prior working profile. Any inability to clean up is logged as a safe internal status requiring recovery, without exposing the secret.
7. The UI reports success only after the required protected and metadata operations have completed.

## 6.4 On-Demand Diagnostics Sequence

![Sequence — user-requested diagnostics, capability discovery, measurements and per-check result presentation.](DeGlitch_DSD_Assets_v1.0/sequence_diagnostics.png){width=90%}

1. User explicitly starts a diagnostic run; the client records a request ID and time.
2. C-DIAG discovers checks supported by the current platform/build and presents unsupported checks as unavailable/unsupported rather than trying them.
3. Supported probes collect only documented measures and carry method, source, unit, timestamp and observation window where applicable.
4. Each check independently returns measured, unavailable, unsupported, failed or timed_out.
5. The UI presents partial results and explains limitations. It does not label values Pass/Warning/Problem unless approved thresholds exist.
6. Remote transmission is not part of this Core Release 1 flow.

## 6.5 Lite Mode Application Sequence

![Sequence — applying the three Lite Mode child controls while preserving required security and tunnel work.](DeGlitch_DSD_Assets_v1.0/sequence_lite_mode.png){width=90%}

1. User changes the single Lite Mode parent setting.
2. C-LITE persists the setting and computes effective child-control states for the current platform/build.
3. If a scheduled catalogue refresh job exists, REQ-LITE-001 pauses scheduled execution; a user-requested refresh remains available.
4. REQ-LITE-002 defers only non-essential background synchronization. Authentication, security, configuration-integrity checks, adapter connection-state processing and user-requested tasks continue.
5. REQ-LITE-003 reduces only documented non-essential interface animation; information, controls, critical state transitions and accessibility behaviour remain available.
6. When Lite Mode is disabled, deferred work resumes according to the configured/approved scheduler policy. Do not launch a burst of stale queued work without a bounded scheduling policy.
7. The UI reports the parent state and each effective/unsupported child control. Lite Mode must not modify tunnel profile, tunnel security, kill-switch or routing behaviour.

## 6.6 Network/Tunnel Interruption Sequence

1. OS/tunnel adapter emits a loss, stop, error or unknown-state event.
2. C-CONN checks event source and ordering. If the event is stale, duplicated or ambiguous, the coordinator re-queries the adapter.
3. UI updates only to the state confirmed by the adapter; unsupported metrics become unavailable/stale.
4. A reconnect option may be offered where supported, but it remains a new user-confirmed request. No automatic failover or unattended endpoint switch is implied.
5. A safe diagnostic event may be retained without profile secrets, credentials, browsing content or packet payloads.

## 6.7 Optional-Service Outage Sequence

- A remote service is called only when explicitly configured and approved for that build.
- The adapter uses the service-specific timeout/retry profile approved under SRS D-15.
- Timeout, authentication failure or unavailable response becomes a typed result with a safe reason code.
- UI explains the affected remote capability and labels any permitted cache by source and freshness.
- Unrelated local workflows remain available. No uncontrolled retry loop, fabricated success or false service-health indicator is allowed.

# 7. Connection State Model and Error Handling

## 7.1 Normalized State Model

![Tunnel lifecycle state model showing adapter-confirmed states and a separate operation-status dimension.](DeGlitch_DSD_Assets_v1.0/connection_state_machine.png)

Tunnel lifecycle and command/permission progress are deliberately separate. The UI must not introduce `PermissionRequired`, `RequestPending` or `TimedOut` as tunnel lifecycle states. Those values describe the operation, not whether a VPN tunnel is active.

| Tunnel lifecycle state | Authoritative condition | UI behaviour |
|---|---|---|
| `Unknown` | Current adapter state cannot be confirmed or adapter is unavailable | Never show Connected/Protected; explain that current state cannot be confirmed and offer Refresh/Help where supported. |
| `Disconnected` | Adapter confirms no active tunnel | Offer Connect only if platform capability and a valid profile are available. |
| `Connecting` | Adapter reports connection transition | Show progress; do not show Connected. |
| `Connected` | Adapter explicitly confirms active tunnel | Show Connected; show only supported metrics with source/time/freshness. |
| `Disconnecting` | Adapter reports disconnection transition | Show progress; do not assert a stable Connected state if the adapter no longer confirms it. |
| `Error` | Adapter reports failure or current-state query returns a defined adapter error | Show safe reason and supported recovery; do not infer that the tunnel is disconnected unless adapter confirms it. |

| Operation status (separate dimension) | Meaning | User-facing treatment |
|---|---|---|
| `Idle` | No current request | Normal controls available. |
| `Validating` | Profile/capability/preconditions being checked | Show local progress; do not alter displayed tunnel state. |
| `AwaitingPermission` | OS permission/consent flow is open | Explain the permission and respect denial/cancellation. |
| `RequestPending` | Adapter accepted the request but final state is not yet confirmed | Show a pending operation indicator alongside the last authoritative lifecycle state. |
| `Rejected` | Validation, permission or adapter rejected the request | Show safe reason; preserve the last confirmed tunnel state. |
| `TimedOut` | Operation deadline elapsed without a terminal result | Re-query adapter; if still unconfirmed, lifecycle state is Unknown. |

Permission denial is an operation result. It does not itself prove Disconnected; query the adapter and preserve Unknown where necessary.

## 7.2 Event ordering, duplicate commands and lifecycle reconciliation

- C-CONN permits at most one connection-changing operation in flight per tunnel/profile context. The UI disables or safely ignores duplicate Connect/Disconnect taps until the operation is resolved or timed out.
- Each request has a unique operation ID. The ID is used to correlate the command, adapter result and safe diagnostic record; it does not become a secret or user credential.
- Where the platform supplies a monotonic event sequence/version, C-CONN rejects an older event than the most recently accepted sequence. Where it does not, ambiguous or apparently out-of-order events trigger a fresh adapter query before the view state is changed.
- A request acknowledgement is not a lifecycle event. A timeout leads to a fresh adapter query; if the state still cannot be confirmed, show Unknown and keep the operation status TimedOut.
- On app resume/foreground, after process restoration or after a known adapter event gap, query the adapter before presenting a current-state claim. Cached state may be shown only as last-known with its timestamp and must not be presented as current Connected.
- No automatic reconnect, automatic failover, split-tunnel change or endpoint switch is permitted by this design baseline.
- If the OS reports a terminal state while a local operation is pending, the adapter state takes precedence; the operation record is then closed with a correlated success/failure/cancelled outcome.

## 7.3 Error Catalogue

| Error / condition | User-facing behaviour | Technical / test evidence |
| --- | --- | --- |
| E-CONN-01 — VPN permission denied | Explain permission purpose; remain disconnected/unknown as reported. | Permission result, OS version, adapter event; no false Connected. |
| E-CONN-02 — Missing or invalid profile | Block Connect and direct user to profile validation. | Profile validation result; prove adapter was not invoked. |
| E-CONN-03 — Adapter unsupported/unavailable | Explain that VPN control is unavailable on this platform/build. | Platform matrix and adapter capability record. |
| E-CONN-04 — Tunnel/endpoint failure | Show actual adapter error/state and safe retry guidance. | Adapter event, error code, build and timestamp without secrets. |
| E-CTX-01 — Measurement missing/stale | Display unavailable/stale label; recommendation may return insufficient-data. | Source/time/freshness record. |
| E-ENDPT-01 — No eligible endpoints | Show empty state and explain that no authorized candidate is available. | Catalogue response and eligibility result. |
| E-SVC-01 — Optional service timeout/outage | Disable only dependent action; preserve local functions. | Service ID, timeout profile, retry count and normalized outcome. |
| E-DIAG-01 — Diagnostic probe timeout | Mark the individual check timed out; allow a controlled retry. | Probe method and duration. |
| E-STORE-01 — Local profile storage failure | Do not claim import success; preserve previous profile. | Storage operation result and safe error code. |

## 7.4 Observability

Core diagnostic evidence should include only what is needed to understand a user-visible result: build, platform, OS version, adapter state/event, non-secret profile reference, endpoint reference, measurement source/time, diagnostic method and error code. It must not include raw profile data, private keys, passwords, tokens, browsing content or packet payloads. Any future remote log transmission requires its own purpose, access, retention, consent and security approval.

# 8. Data Design and Logical Model

## 8.1 Data Design Authority

The existing DG-ARCH v1.5 defines a conceptual relational model and notes that implementation could be relational or document-oriented. This integrated design retains that model as a logical reference only. It does not select PostgreSQL, Firestore or another production store. D-03 must identify the authoritative store per data class, interface schemas, access rules, backup and lifecycle behaviour before implementation.

## 8.2 Core Logical Entities

| Entity | Purpose | Key design constraint |
|---|---|---|
| APP_SETTINGS | Non-secret application settings | Typed values; no credentials or private keys. |
| CONNECTION_PROFILE | Local connection profile metadata | Store safe label/source/reference only; secret material is protected separately. |
| ENDPOINT | Authorized endpoint metadata | Include source, authorization/profile mapping, status and freshness. |
| CONNECTION_SESSION | Minimal session summary | Profile reference required; endpoint mapping may be unavailable. |
| NETWORK_OBSERVATION | Supported network measurements | Source, time, units and availability recorded. |
| DIAGNOSTIC_RUN | One on-demand diagnostic execution | Method, start time, duration and overall status. |
| DIAGNOSTIC_RESULT | Individual check result | Belongs to a diagnostic run; failed/unsupported checks are explicit. |
| METHOD_VERSION | Rule or approved model version | Version and configuration digest support reproducibility. |
| RECOMMENDATION | Recommendation result | Status, reason codes, method version and user decision. |
| RECOMMENDATION_CANDIDATE | Ranked endpoint candidate | Must reference an eligible endpoint and a recommendation. |
| RECOMMENDATION_INPUT | Inputs supporting a recommendation | Only approved observation references; no secret material. |

### 8.2.1 Logical keys and relationship rules

These are logical identifiers and cardinalities, not a decision to use SQL foreign keys or a specific persistence engine. The final mapping is subject to D-03.

| Entity | Logical primary key | Relationship / integrity rule |
|---|---|---|
| `APP_SETTINGS` | `setting_key` | One record per setting key in the selected scope; values are typed and non-secret. |
| `CONNECTION_PROFILE` | `profile_id` | A profile may be referenced by zero or many sessions. Secret material is not a column/document field in D1; the protected reference is non-secret and scoped to D2. |
| `ENDPOINT` | `endpoint_id` | A catalogue endpoint may be referenced by zero or many sessions and recommendation candidates; authorization and profile mapping are separate eligibility attributes. |
| `CONNECTION_SESSION` | `session_id` | Requires one `profile_id`; `endpoint_id` is nullable if there is no reliable catalogue mapping. Session start/end/status are recorded separately. |
| `NETWORK_OBSERVATION` | `observation_id` | May reference zero or one session; each observation has source/time/unit/availability. |
| `DIAGNOSTIC_RUN` | `diagnostic_id` | May reference zero or one session; one run has zero or many `DIAGNOSTIC_RESULT` records. |
| `DIAGNOSTIC_RESULT` | `result_id` | Requires one `diagnostic_id`; check type, outcome, method, optional value/unit and safe reason code. |
| `METHOD_VERSION` | `method_version_id` | One version may be used by many recommendations; rule/model identity and configuration digest are immutable after release. |
| `RECOMMENDATION` | `recommendation_id` | May reference one method version; one recommendation may have zero or many candidates and zero or many input observations. |
| `RECOMMENDATION_CANDIDATE` | `candidate_id` | Requires one recommendation and one endpoint; unique `(recommendation_id, endpoint_id)` pair; rank is unique within a recommendation. |
| `RECOMMENDATION_INPUT` | Composite `(recommendation_id, observation_id)` | Links each recommendation to the observations used; duplicate pairs are not permitted. |

All logical IDs are immutable after creation. Timestamps are stored with timezone (UTC canonical for cross-system correlation). Unavailable measurements are represented with null value plus explicit availability/source state, never a fabricated measurement. D1-to-D2 references are opaque and must not be dereferenceable by ordinary UI logging/analytics code.

## 8.3 Deferred/Future Logical Entities

Account, consent, inferred preference, activity signal, chat, notification preference, data request, support case, model registry and administrator audit entities may be required by later capabilities. Their existence in DG-ARCH v1.5 is a forward-looking conceptual model, not permission to create or collect these records in Core Release 1. They require approved ownership, purpose, data lifecycle and access control before implementation.

## 8.4 Measurement Record Contract

A normalized measurement carries the common provenance contract below. The platform adapter contract defines which fields the platform can provide. SRS D-13 specifically approves the mandatory subset, units, freshness rules and missing-value behaviour consumed by recommendations; it does not control every diagnostic measurement or redefine the common measurement envelope.

| Attribute | Description | Example/constraint |
|---|---|---|
| measurement_id | Stable observation identifier | Non-secret string/UUID; unique in the selected logical store. |
| metric_name | Latency, packet loss, jitter, throughput, signal or other approved metric | Controlled metric enum; unsupported metric is not created. |
| value | Numeric result or null | Null when unavailable; no sentinel such as zero or -1 unless a separately documented raw protocol uses it. |
| unit | Measurement unit | Controlled unit such as `ms`, `%`, `Mbps`, or explicit unitless; unit required when the metric is dimensional. |
| source | OS adapter, local probe, authorized endpoint telemetry or fixture | Source ID/type required; fixture must be labelled non-live and cannot be shown as current telemetry. |
| observed_at | Timestamp of measurement | UTC timestamp with timezone; preserve the original observation time, not the UI render time. |
| freshness_state | Current, cached, stale or unknown | Derived from an approved source-specific freshness policy. D-13 defines recommendation freshness, not all other diagnostic retention. |
| availability | Available, unavailable, unsupported, failed or timed_out | Distinguishes missing data from a measured zero and a method failure. |

## 8.5 Recommendation Result Contract

| Field | Meaning |
|---|---|
| status | `ranked`, `insufficient_data` or `no_available_candidate` |
| ranked_endpoint_ids | Ordered eligible endpoint references; empty for no candidate/insufficient data |
| method | `rule_based` in Core Release 1 unless a later model is approved |
| method_version | Stable rule/model version |
| reason_codes | Supported explanation codes, not free-form unsupported claims |
| generated_at | Result generation time |
| accepted_by_user | Optional user decision; not an automatic connection permission |

### 8.5.1 Recommendation reason-code baseline

The implementation must maintain a versioned reason-code catalogue. Candidate reasons may state only facts supported by the input snapshot, for example: `LOWER_OBSERVED_LATENCY`, `LOWER_OBSERVED_PACKET_LOSS`, `LOWER_OBSERVED_JITTER`, `LOWER_OBSERVED_LOAD`, `CANDIDATE_AUTHORIZED`, `INPUT_STALE`, `INPUT_MISSING`, `NO_ELIGIBLE_CANDIDATE`. Each reason carries the relevant measurement reference, units and observation time when displayed. Do not claim a server is “fastest”, “best” or “healthiest” beyond the measured candidate set and approved comparison method.

## 8.6 Retention and Storage Rules

- Connection-profile secrets remain in D2/platform-protected storage. D1 stores only non-secret labels, provenance, IDs and opaque handles.
- Local profile metadata and settings use the selected local mechanism after D-03 approval. Replacing/removing a profile does not silently delete a separate session-history record.
- Optional local connection history is **off by default** until its retention rule is approved. When explicitly enabled, only the approved session-summary fields are stored; the user can clear one entry or all entries. No cloud sync, export or remote history is implied.
- No automatic time-to-live/expiry period is invented. If history is enabled before D-05 approves a retention period, the UI must state that the user can clear it manually and the feature owner must record the approved interim policy; otherwise history remains disabled.
- Diagnostic results are session-local/in-memory for presentation unless a separate approved local retention decision is made. Remote diagnostic transmission is disabled in Core Release 1.
- Any later account-linked, AI/chat, support, activity or remote operations data needs a field-level inventory, purpose, role/access policy, retention, deletion/backup propagation and consent basis before collection.

# 9. External Interfaces and Contracts

## 9.1 Platform Tunnel Adapter

The adapter is an abstraction around the platform's supported VPN/tunnel APIs. Its logical contract must provide:

- capability discovery for the current platform/build;
- permission/consent request outcome where applicable;
- connect request with a non-secret profile reference;
- disconnect request;
- current state query;
- state-change events with source/time and platform error information;
- supported metrics and capability flags.

The contract must not expose raw private keys to presentation code. The adapter must not return Connected until platform/tunnel confirmation exists. Each platform implementation needs its own capability and failure tests.

### 9.1.1 Required adapter operations and events

| Operation/event | Required logical fields | Failure/consistency rule |
|---|---|---|
| `getCapabilities()` | Platform ID, app build, tunnel support, permission capability, supported metric/check IDs, secure-store capability | Unsupported capability is explicit; no fallback that claims tunnel support. |
| `getCurrentState()` | Normalized state, native state code, observation time, source | A failed query returns unavailable/Unknown, not a guessed previous state. |
| `requestPermission()` | Operation ID, permission purpose, result | `granted`, `denied`, `cancelled`, `not_required`, `unsupported` are distinct operation outcomes. |
| `connect(profileHandle, operationId)` | Opaque handle, operation ID | Reject invalid/unauthorized handle before tunnel call; return acceptance separately from state. |
| `disconnect(operationId)` | Operation ID | Return request result and later adapter state separately. |
| `stateChanged(event)` | Native/normalized state, event time, optional sequence/version, error code | Apply event-ordering rules in §7.2. |
| `getSupportedMeasurements()` | Metric IDs, method, units, capability flags | A declared capability does not guarantee a measurement is available at runtime. |

The UI never receives raw native secret payloads. A `profileHandle` is an opaque, non-secret reference whose scope/lifetime is controlled by the platform adapter and protected store.

## 9.2 Authorized Endpoint Source

An endpoint record should expose only the fields required for display, eligibility and recommendation: stable `endpoint_id`, user-facing label/region where configured, authorization state, profile-mapping state, catalogue enabled/disabled state, source ID, observed/refreshed time, freshness and supported health measurements. It must not expose secrets or raw profile text. A catalogue record alone does not prove that an endpoint is healthy or reachable now.

Minimum response states: `available`, `empty`, `unavailable`, `stale`, `unauthorized`, `mapping_missing`, `unsupported`. A cached result must retain its source and original observed time. The client must not silently convert an unavailable live source into a live-looking empty list.

## 9.3 Optional Control-Plane Interface

The architecture may later use versioned HTTPS APIs for endpoint metadata, account operations or approved support functions. Before implementation, the interface must define request/response schemas, authentication, authorization, error codes, version compatibility, rate limits, timeouts, retry profile, idempotency for mutations and audit fields. Example route names in DG-ARCH v1.5 are proposals only; this document does not establish deployed API paths.

## 9.4 Identity and Account Interface

Registration, sign-in, recovery and session support remain conditional under D-02. If enabled, the identity provider authenticates users, while protected backend operations still enforce authorization and ownership server-side. Client-side route hiding is not a security control. The design must define token refresh/expiry, sign-out, revocation, recovery and safe error handling before enabling account-backed screens.

## 9.5 AI and Notification Interfaces

AI and push notification integrations are deferred from Core Release 1. A future design must specify allowed context fields, consent, provider processing, retention, fallback, abuse controls and user notification categories. The AI provider must never receive tunnel secrets, raw configuration or browsing payloads. AI output cannot replace adapter-authoritative connection state.

# 10. Security, Privacy and Safety Design

## 10.1 Secret Boundary

Private keys, raw tunnel configuration, access tokens, passwords and credentials are secret material. They must remain in approved platform-protected facilities or the identity/tunnel provider's protected mechanism. They must not be stored in plain application preferences, general Firestore documents, source repositories, screenshots, crash reports, analytics or AI prompts.

## 10.2 Least-Data Diagnostics

Diagnostics collect only the approved fields required to explain connection quality or a supported feature. No browsing content or packet payload is required for the SRS-defined core diagnostics. If a future support package is introduced, the user must preview the exact fields and explicitly consent before transmission; that workflow is deferred.

## 10.3 User-Controlled Network Actions

A recommendation, assistant response, health alert or prototype button is not authority to change network settings. Core Release 1 connect/disconnect is explicitly user-requested. Automatic failover, split tunnelling, kill switch and unattended endpoint changes remain excluded unless a new approved requirement and platform design is created.

## 10.4 Threat and Misuse Analysis

This is a design-level threat inventory, not a completed penetration test or formal security assessment. The security owner must refine it when D-01/D-03 and the platform/API choices are approved.

| Threat / misuse case | Potential impact | Design control and verification evidence |
|---|---|---|
| Tunnel profile/private key leaks into logs, analytics, screenshots, D1, repository or support payload | Account/network compromise and credential exposure | Separate D2 vault; safe reason codes; no secret in UI model; inspect logs/repository/storage in TC-06/08. |
| Malformed or malicious profile file | Parser crash, unsafe configuration or accidental replacement | Validate structure/size/format, reject malformed input, preserve prior valid profile; TC-07. Fuzzing/size limits are implementation gates. |
| Unauthorized or tampered endpoint entry | Connection to an unapproved endpoint | Require authorization + valid profile mapping; verify source and freshness; TC-09/11. |
| Stale, duplicated or reordered adapter event | UI displays false Connected/Disconnected | Separate operation status; event-order/re-query policy in §7.2; TC-01/05/23/24. |
| Remote metadata/API response spoofing or replay | Incorrect catalogue/recommendation state | Authenticated/versioned interfaces, schema validation, freshness and object authorization under D-03/D-04; no unapproved remote source. |
| Local data exposure on shared/lost device | Disclosure of session/settings data | Minimize D1 fields, platform storage protections, optional history off by default and clear controls; exact protection depends on D-01/D-03. |
| Diagnostic or observability over-collection | User privacy leakage | Allowlisted measurements, no payload/browsing content, purpose-bound retention; TC-17. |
| Optional service exhaustion / retry storm | Resource drain and app unavailability | Service-specific timeout/retry/circuit-breaker profile under D-15; bounded retries and local fallback. |
| Future AI prompt injection or context exfiltration | Unsafe advice/action, private data exposure | AI deferred; future provider gateway allowlists context, filters secrets, treats retrieved/user content as untrusted, and never directly executes actions. D-05/D-06 gate. |
| Misleading “Protected”, health or savings badge | User believes traffic is safe or optimized without evidence | Show exact adapter-confirmed Connected state and only measured/qualified safeguards; no composite score or savings claim without evidence. |

## 10.5 Data and Trust-Boundary Controls

Every proposed data flow must answer: what field is sent, who receives it, for what purpose, under whose authority, where it is stored, how long it remains, how it is deleted and how failure is handled. If any answer is unknown, the flow remains disabled or local-only until the relevant SRS decision is approved.

| Data class | Allowed path in Core Release 1 | Prohibited destination |
|---|---|---|
| Raw tunnel profile/private key | User-selected import → protected parser/storage flow → D2/platform vault → adapter via protected reference | D1, UI view model, Firestore, analytics, API, AI, support, logs, source control, screenshots |
| Profile label/ID/source/non-secret metadata | C-PROFILE → D1 | Any field containing raw profile or key material |
| Network measurement | Approved OS/local probe → C-CONTEXT/C-DIAG → user-facing local result; recommendation subset only under D-13 | AI/remote service/analytics unless a later consent + provider + retention decision permits it |
| Endpoint metadata | Authorized source/cache → C-ENDPOINT → local screen and recommendation | Any representation that claims live reachability without fresh measurement |
| Session history | C-CONN → C-HISTORY → D1 only when user enabled it | Cloud sync/remote history/support export in Core Release 1 |
| Account/consent/AI/support | Disabled or conditional | No collection/transmission before relevant approvals |


# 11. Deployment and Environment Design

## 11.1 Environment Model

The following environment separation is recommended for repeatable development and testing. It is conceptual until the hosting/toolchain decisions are formally approved.

| Environment | Purpose and data handling | Release rule |
| --- | --- | --- |
| Local development | Developer builds and component tests. Data/credentials: Synthetic fixtures and developer-only secrets supplied outside source control | Never use shared production profiles or keys. |
| Integration/test | Adapter, API and workflow tests. Data/credentials: Authorized test endpoints, synthetic accounts and labelled fixtures | Test identities and test endpoints only; evidence tied to build/device/OS. |
| Staging/release candidate | Final pre-release integration and acceptance. Data/credentials: Release-like configuration with restricted access and non-production secrets | Must match the named platform and configuration under verification. |
| Production (future) | Real users and authorized endpoint services. Data/credentials: Production-managed secrets, access, backups and retention | Not assumed deployed; requires infrastructure, security and operations approvals. |

## 11.2 Build and Configuration Handoff

A reproducible build record should contain source commit, app version/build number, Flutter/Dart toolchain, OS/toolchain versions, dependency lock state, platform build settings and a list of required non-secret configuration keys. Secret values must be supplied through protected local or managed secret facilities and never committed. Testers must be able to reproduce the named build without receiving another developer's private keys or account credentials.

## 11.3 Platform Qualification

Android, iOS, macOS, Windows and Linux remain intended platform families, not automatically approved release targets. All five are currently recorded as Not verified / Not approved in the SRS design baseline. For each claimed platform record exact device model, OS version, app build, tunnel implementation/version, protected-store mechanism, permission behaviour, connect/disconnect result, state-event evidence, interruption/failure tests and the linked TC evidence. A successful Flutter UI launch does not prove VPN lifecycle support.

### 11.3.1 Platform evidence template

| Field | Required evidence |
|---|---|
| Platform / device / OS | Exact family, model and OS version/build |
| App/toolchain | App version/build, source commit, Flutter/Dart/toolchain version |
| Tunnel adapter | Provider/API/implementation version and capability result |
| Secure storage | Platform facility and test evidence that secret material is absent from D1/logs |
| Lifecycle | Permission, connect, Connected confirmation, disconnect, interrupted tunnel and error-state results |
| Measurements | Supported metric/check IDs, source/method, unit, availability and freshness behaviour |
| Outcome | Pass/Fail/Blocked/Not run by linked SRS test IDs; release claim only after approved evidence |


# Part II — User Experience and Interface Design

# 12. Experience Strategy and Information Architecture

## 12.1 Experience Promise

DēGlitch should make connection status understandable, help users make informed connection choices and reduce unnecessary troubleshooting. It should not demand constant attention. The best experience may be one in which the user sets the connection up, understands its status at a glance and returns to other tasks.

## 12.2 Navigation Model

The baseline mobile primary navigation is **Home, Servers, Diagnostics, Profiles and More**. More contains secondary items such as History and Settings. For wider layouts, the same information architecture is represented as a labelled desktop sidebar or a compact tablet navigation rail/drawer. The destination set remains consistent; only the navigation presentation changes. The HTML prototype's sidebar and bottom-navigation patterns are visual references, not a final Flutter widget or a tested platform implementation.

![DēGlitch information architecture showing onboarding, conditional authentication, core navigation, detail screens and deferred feature areas.](DeGlitch_DSD_Assets_v1.0/information_architecture.png)

| Navigation area | Core Release 1 content | Deferred/conditional content |
|---|---|---|
| Home | Connection state/control, current endpoint/profile reference, supported status and quick access to core tasks | AI assistant card and advanced adaptive strategy recommendations must remain hidden or clearly marked preview if not enabled. |
| Servers | Authorized configured endpoint list, details, selection and freshness | Search, advanced filters and favourites are deferred. |
| Diagnostics | Run diagnostics, partial results, source/time/units and limitations | Continuous historical monitoring dashboards require separate scope. |
| Profiles | Local connection-profile import, validation, select/replace/remove | User activity preference profiles and predictive profiles are deferred and must not be confused with tunnel profiles. |
| More / Settings | Language, accessibility, Lite Mode controls, privacy/security information and optional local history | Push notification settings, AI chat, support cases, account data rights and premium/payment sections are unavailable unless later approved. |

## 12.3 Naming and Terminology Rules

The UI must distinguish the following terms consistently:

- **Tunnel connection profile:** the configuration used to establish the VPN tunnel.
- **Endpoint:** an authorized destination entry that must map to a valid connection profile before it can be used.
- **Network profile:** a time-bounded summary of measured network context; it is not the tunnel profile.
- **User preference profile:** declared user choices; it is not a measured network profile.
- **Connection state:** the state confirmed by the platform/tunnel adapter.
- **Network health:** an explanatory assessment based on documented measurements; it is not the same as VPN connection state.

# 13. User Journeys and Interaction Patterns

## 13.1 First-Run Journey

1. User opens DēGlitch for the first time.
2. Splash/initialization screen presents branding while the client loads local settings and determines what the current platform supports.
3. Onboarding explains the value of the application in plain language.
4. Permission explanation appears immediately before a permission is requested, where practical.
5. User can continue, skip non-essential introductory slides or decline a permission.
6. The application shows which capability is unavailable if a permission or platform capability is missing.
7. If an account service is conditionally enabled, authentication appears only under the approved D-02 configuration; otherwise local core workflows must not imply that an account is mandatory.

## 13.2 Connect Journey

1. Home shows the adapter-reported state and selected profile reference.
2. User chooses Connect.
3. If profile/permission preconditions fail, show the exact blocker and route to the appropriate task.
4. The UI presents a pending state only while the adapter reports or the coordinator awaits a request outcome.
5. When the adapter confirms Connected, show Connected and only supported measurements.
6. If the adapter reports Error/Disconnected/Unknown, display that actual state and safe next steps.

## 13.3 Choose Endpoint Journey

1. User opens Servers.
2. Application obtains configured authorized entries.
3. UI labels source and freshness where relevant.
4. User opens an endpoint detail view.
5. User selects the endpoint.
6. Application checks valid profile mapping and saves the non-secret selection reference.
7. The UI confirms selection. The tunnel does not change until the user separately initiates Connect or a later approved action.

## 13.4 Recommendation Decision Journey

1. User opens recommendation view.
2. App gathers approved context and endpoint metadata.
3. App validates completeness, freshness and eligibility.
4. If sufficient, UI explains the supported reasons for the ranked suggestion.
5. If insufficient, UI says which category of input is unavailable without blaming an unverified cause.
6. User may accept, ignore or decline.
7. A connect action remains a separate user-confirmed step.

## 13.5 Diagnostics Journey

1. User opens Diagnostics and taps Run Diagnostics.
2. The application identifies supported checks for this build/platform.
3. Each result shows status, value/unit if available, source and observation time.
4. Unsupported checks are shown as Not supported or Unavailable, not as zero.
5. A failed check includes a reason and safe retry option if appropriate.
6. No raw profile secret or browsing content appears in the result or exported evidence.

## 13.6 Lite Mode Journey

1. User opens Lite Mode settings.
2. UI explains exactly which non-essential activities will be reduced in the current build.
3. User toggles Lite Mode.
4. Client persists the user preference if persistence is supported.
5. Components apply only the enumerated changes.
6. UI displays active/inactive status. Any battery or data-saving percentage is shown only if measured under a controlled comparison.

## 13.7 Interruption and Recovery Journey

1. Adapter or OS reports network/tunnel interruption.
2. Home changes to Disconnected, Error or Unknown as appropriate.
3. UI explains that the previous state is no longer confirmed.
4. User may open diagnostics or retry a supported action.
5. Application must not silently reconnect or switch endpoint under the current baseline.

# 14. Screen Design Specification

## 14.1 Screen-State Contract

Every implemented screen must define at least:

- purpose and user goal;
- entry point and navigation destination;
- primary and secondary actions;
- required input and data source;
- loading, success, empty, unavailable, stale, permission-denied and error states that apply;
- accessibility names, focus order, text scaling and reduced-motion behaviour;
- related SRS use cases and requirements;
- testable expected outcomes.

A screen is not complete merely because the happy-path mock-up exists. Each important screen must define its failure and no-data behaviour.

## 14.2 Core Screen Contracts

The ten UX IDs below define the Core Release 1 screen set. UX-11 is conditional and included only if D-02 is approved. A screen contract describes visible behaviour and component expectations; it does not assert that the screen or API is already implemented.

### 14.2.1 UX-01 — Home / Connection Dashboard

**User goal:** understand the current tunnel state and reach the next core task without guessing whether the VPN is active.

**Entry:** app launch after onboarding; return from other core screens; app resume after backgrounding. **Primary actions:** Connect, Disconnect, Refresh state, open Servers, Diagnostics, Profiles, Lite Mode and optional History. **Required data:** adapter lifecycle state + observation time; separate operation status; selected non-secret profile/endpoint labels; supported current measurements with source, unit and freshness; current Lite Mode setting. **States:** Unknown, Disconnected, Connecting, Connected, Disconnecting, Error; unsupported adapter; no profile; no eligible endpoint; measurements unavailable/stale; history disabled. **Microcopy examples:** “Connection status unavailable — checking device state”; “Connection request sent; waiting for device confirmation”; “Disconnected — no active tunnel is reported by this device.” Do not use a generic “Protected” badge unless every safeguard implied by that label is independently confirmed and approved. **Trace:** UC-01/UC-08; REQ-FUNC-001..003, REQ-REL-001, REQ-OBS-001; TC-01..05, TC-23/24.

### 14.2.2 UX-02 — Local Profile Manager

**User goal:** import, inspect non-secret metadata for, select, replace or remove a local tunnel profile.

**Entry:** Profiles navigation. **Inputs:** user-selected file/source; profile display label; selection/replace/remove command. **Validation:** approved file format, size/structure and required-field rules; validation must not display raw secret data. **Outputs:** safe profile ID, label, source, validation result and opaque protected handle (never raw profile content). **States:** empty; selecting; parsing; valid; invalid/unsupported; protected-store failure; metadata-store failure; active profile in use; remove/replace success/failure. **Rules:** invalid import preserves the previous valid profile; profile deletion is distinct from local-history deletion; if active, use the safe disconnect/replace sequence. **Trace:** UC-02; REQ-INT-003, REQ-FUNC-010, REQ-SEC-001/002, REQ-OBS-001; TC-06..08.

### 14.2.3 UX-03 — Servers / Endpoint List

**User goal:** browse authorized configured endpoint entries and select one for a later connection.

**Entry:** Servers navigation or a recommendation detail link. **Required fields:** endpoint label/region when configured; configured/eligible state; authorization/profile mapping; source and freshness; health measurements only when actually exposed. **Actions:** open details; select endpoint; refresh where supported. Search, filters and favourites are deferred. **States:** loading; eligible entries; empty; source unavailable; cached/stale entries; unauthorized; mapping missing; partial measurements. **Rules:** no placeholder endpoint can be selected; no unverified country/flag/region inference; no “best server” claim. **Trace:** UC-03; REQ-FUNC-004, REQ-ENDPT-001/002, REQ-SEC-002; TC-09..11.

### 14.2.4 UX-04 — Endpoint Details

**User goal:** understand the metadata and limitations of one selected endpoint.

**Required fields:** endpoint ID internally; configured label/region; authorization and profile-mapping status; catalogue source/time; health metric, unit, source/time/freshness where available; compatibility only when sourced from a verified platform/endpoint contract. **Actions:** select as current endpoint reference; return to list. **States:** current/cached/stale/unknown/unavailable/not authorized/no profile mapping. **Rule:** details view does not itself connect, switch, or claim reachability. **Trace:** UC-03; REQ-FUNC-004, REQ-ENDPT-001/002, REQ-SEC-002; TC-09..11.

### 14.2.5 UX-05 — Recommendation View

**User goal:** examine a recommendation, understand its supporting evidence and decide whether to act.

**Required fields:** status (`ranked`, `insufficient_data`, `no_available_candidate`); method/schema version; candidate labels/IDs; reason codes; measurement values/units/source/age; missing/stale field explanation. **Actions:** inspect explanation; request refresh where supported; start a separate Connect flow after explicit user choice. **States:** loading; ranked; insufficient data; no eligible candidate; endpoint source unavailable; stale inputs; recommendation service unavailable. **Rules:** no composite score, guaranteed speed statement, automatic connect/switch, hidden inferred preference or unapproved ranking weight. **Trace:** UC-04; REQ-FUNC-005..007, REQ-PERF-001, REQ-SEC-003; TC-12..15, TC-32.

### 14.2.6 UX-06 — Diagnostics and Results

**User goal:** run a bounded diagnostic on demand and understand what each check did or could not do.

**Required fields:** run ID/time; check identifier/method; per-check outcome; value/unit/source/observation time/window if measured; safe error reason; supported/unsupported indication. **Per-check outcomes:** measured, unavailable, unsupported, failed, timed_out. **Actions:** Run; view details; retry only the affected check where the method allows it. **States:** idle; running; partial; complete; unsupported; timeout; network unavailable; permission unavailable. **Rules:** Pass/Warning/Problem only with approved per-platform thresholds; never inspect traffic payload or browsing content; preserve partial results. **Trace:** UC-05; REQ-FUNC-009, REQ-SEC-003, REQ-OBS-001; TC-16..18, TC-17.

### 14.2.7 UX-07 — DēGlitch Lite Mode

**User goal:** reduce non-essential background/UI work while preserving core connectivity and security behaviour.

**Parent control:** one user-controlled Lite Mode switch (REQ-FUNC-008), with persisted visible state. **Three child controls, matching the SRS exactly:**

1. **REQ-LITE-001 — Scheduled catalogue refresh:** when a scheduled endpoint-catalogue refresh job exists, pause scheduled refresh while Lite Mode is on. Preserve user-initiated refresh. If no scheduler/catalogue refresh is configured in the selected release, show the control as not applicable/unsupported rather than imply a job exists.
2. **REQ-LITE-002 — Non-essential background synchronization:** defer only synchronization not required for authentication, security, configuration integrity or adapter connection state. Security, connection-state processing and user-requested work continue. Deferred work resumes according to the approved scheduler policy when Lite Mode is disabled.
3. **REQ-LITE-003 — Non-essential interface animation:** reduce or disable documented non-essential motion. Never remove information or controls, obscure a critical state transition, impair screen-reader/keyboard operation or override the user's OS reduced-motion preference.

**States:** off; enabling; active with child controls; partial/unsupported; disabling/resuming; failure applying a child setting. **Must not:** alter tunnel profile/security/routing; turn off authentication or adapter-state handling; promise battery/data savings without controlled measurement. **Trace:** UC-06; REQ-FUNC-008, REQ-LITE-001..003, REQ-PERF-002; TC-19/20, TC-78..80.

### 14.2.8 UX-08 — Local Connection History

**User goal:** inspect or clear optional local session summaries.

**Default:** history is off until the user explicitly enables it under the approved interim retention policy. **Fields if enabled:** session ID; start/end time; duration; non-secret profile/endpoint labels where available; final adapter-confirmed state; approved measurements with provenance if captured. **Actions:** open session details; clear one record; clear all records; disable further history writes. **States:** disabled; empty; populated; partial fields unavailable; clear confirmation; clearing; clear failure. **Rules:** no browsing history/payload/secret fields; no remote sync; deleting a tunnel profile does not silently delete history. No TTL is claimed until approved. **Trace:** UC-07; REQ-FUNC-011, REQ-INT-003, REQ-SEC-001/003; TC-21/22.

### 14.2.9 UX-09 — Onboarding and Permission Explanation

**User goal:** understand DēGlitch's core purpose and make an informed permission choice.

**Required content:** product purpose; what VPN permission enables; what data is/is not inspected; platform support limitations; Continue/Skip where safe; permission rationale before OS prompt; decline/cancel path. **States:** first launch; returning; permission not requested; awaiting OS prompt; granted; denied; unavailable on platform. **Rules:** no coercion or fake permission dialog; declining permission must not be described as account failure; do not claim a tunnel is established by completing onboarding. **Trace:** UC-11; REQ-ONB-001, REQ-I18N-001..003, REQ-UX-001..004; TC-36, TC-51/52, TC-69..73 as applicable.

### 14.2.10 UX-10 — Settings, Language, Accessibility and Privacy

**User goal:** locate core preferences and understand data/security controls.

**Core entries:** language (only release-approved locales); accessibility; Lite Mode; privacy/security explanation; optional local history toggle/clear; app version/build. **States:** saved; saving; save failed; locale not approved; platform-dependent accessibility control unsupported; history disabled. **Accessibility:** text scaling; screen-reader names/roles; keyboard order and visible focus; reduced-motion respect. **Conditional:** account/profile/sign-out/recovery only after D-02 approval. **Deferred:** push categories, AI preferences, support tickets, cloud data-rights requests and payment/plan screens. **Trace:** UC-11/UC-18 (core language/accessibility subset); REQ-I18N-001..003, REQ-UX-001..004; TC-51/52/69..73.

### 14.2.11 UX-11 — Account and Session Screens (Conditional)

**Status:** not active in Core Release 1 unless D-02 is approved. **Scope when enabled:** registration, sign-in, recovery, session expiry and sign-out; provider-specific validation, password/credential policy and error messages must be defined by the identity contract. The client must not store provider passwords in D1 or log tokens. Server-side authorization remains authoritative; hiding a route is not access control. **Trace:** UC-12; REQ-AUTH-001..003; account tests only after D-02 approval (TC-33..36 where applicable).

### 14.2.12 UX Screen-to-SRS/Test Map

| Screen ID | UC coverage | Principal requirements | SRS test IDs |
|---|---|---|---|
| UX-01 Home | UC-01, UC-08 | REQ-FUNC-001..003, REQ-REL-001 | TC-01..05, TC-23/24 |
| UX-02 Profiles | UC-02 | REQ-INT-003, REQ-FUNC-010, REQ-SEC-001/002 | TC-06..08 |
| UX-03/04 Servers + details | UC-03 | REQ-FUNC-004, REQ-ENDPT-001/002, REQ-SEC-002 | TC-09..11 |
| UX-05 Recommendation | UC-04 | REQ-FUNC-005..007, REQ-PERF-001 | TC-12..15, TC-32 |
| UX-06 Diagnostics | UC-05 | REQ-FUNC-009, REQ-SEC-003, REQ-OBS-001 | TC-16..18 |
| UX-07 Lite Mode | UC-06 | REQ-FUNC-008, REQ-LITE-001..003, REQ-PERF-002 | TC-19/20, TC-78..80 |
| UX-08 History | UC-07 | REQ-FUNC-011, REQ-SEC-001/003 | TC-21/22 |
| UX-09 Onboarding | UC-11 | REQ-ONB-001, REQ-I18N, REQ-UX | TC-36, TC-51/52, TC-69..73 as applicable |
| UX-10 Settings | UC-11/UC-18 subset | REQ-I18N-001..003, REQ-UX-001..004 | TC-51/52, TC-69..73 |
| UX-11 Account (conditional) | UC-12 | REQ-AUTH-001..003 | TC-33..36 where applicable after D-02 |

The test catalogue in DG-SRS v1.5 remains the pass/fail authority. This map is a navigation aid; it does not amend any test procedure or extend the release scope.

# 15. Visual and Responsive Design System

## 15.1 Visual Direction

The responsive HTML prototype establishes a light, technical, calm visual direction: white/light-blue surfaces, deep navy structure, clear blue actions, cyan accents and restrained success/warning/error colours. The older PDF also proposes a light-mode design with rounded cards and a minimal technical appearance. This is the current design reference, not a locked production brand specification.

## 15.2 Candidate Design Tokens

The following values are read from the refined HTML dashboard CSS and should be treated as candidate tokens pending design-owner approval.

| Token | Candidate value | Intended use |
|---|---|---|
| Navy | `#202F68` | Primary headings, navigation identity and high-emphasis text |
| Deep navy | `#14275B` | Deep surfaces and selected high-contrast regions |
| Primary blue | `#087CF0` | Primary actions and interactive emphasis |
| Sky blue | `#48B7F2` | Secondary accent, focus and informational emphasis |
| Light sky | `#9ADFFF` | Decorative or low-emphasis accent only |
| Ice | `#EAF4FF` | Selected states and soft informational surfaces |
| Page background | `#F5F9FE` | Main page background |
| Primary text | `#273861` | Body text and high-emphasis labels |
| Muted text | `#7889A8` | Secondary labels and timestamps |
| Border | `#DFE9F5` | Card and control boundaries |
| Success | `#18A66A` | Positive state, with text/icon label as well as colour |
| Warning | `#E9A43A` | Caution or degraded state, with text/icon label |
| Error | `#D9515B` | Failure state, with text/icon label |
| Font family | Segoe UI / Tahoma / Arial fallback | UI text; platform rendering must be verified |

Colour alone must never be the only indicator of success, warning, error or selected state. Text contrast and focus styles must meet the SRS accessibility criteria.

## 15.3 Responsive Behaviour in the HTML Reference

The supplied HTML prototype contains three broad layout behaviours:

- **Wide desktop:** a full-width left sidebar, top bar and multi-column dashboard.
- **Tablet/narrow desktop:** a compact 76-pixel icon rail, denser content and fewer columns.
- **Mobile-width browser:** bottom navigation, single-column content and stacked hero/dashboard regions.

The prototype CSS uses a breakpoint around 1160 pixels to compact the side rail and adjust dashboard columns, and a breakpoint around 820 pixels to move navigation to the bottom and stack the content. These are HTML prototype CSS thresholds only; they are not approved Flutter breakpoints or promises of browser-platform support. The v1.0 responsive design intent is:

- **Narrow/mobile layout:** five-destination bottom navigation; single-column screen content; sticky critical connection state; controls sized and spaced for touch; no horizontal scrolling for core tasks.
- **Tablet layout:** compact navigation rail or drawer with labels available on demand; two-column content only where it remains readable; details may use master/detail panes.
- **Desktop/web layout:** labelled left navigation; content max-width for readable line lengths; dashboard cards can use multiple columns; keyboard navigation and visible focus are mandatory.
- **Responsive reflow:** at every width, priority order remains connection state/action, current profile/endpoint, key measurements, then secondary tasks. Cards may stack; functionality must not disappear merely because the width is narrow.
- **Platform adaptation:** native mobile navigation conventions, keyboard/mouse affordances and OS accessibility settings take precedence over copying the web prototype pixel-for-pixel.

## 15.4 Interaction Feedback

- Buttons show a clear pressed/focus/disabled state.
- Long-running operations show progress and prevent duplicate submissions where needed.
- Errors explain what happened and what can be done next, without displaying stack traces or secret values.
- Destructive operations are reversible where possible or require confirmation when not.
- Focus is not lost after dialogs, navigation or error messages.
- Motion is restrained and respects reduced-motion settings.

# 16. Screen Inventory and Course Scope Allocation

The 48-screen UI concept inventory is retained as a design reference, but it is not the Core Release 1 implementation backlog. The course-scope allocation below maps each concept to SRS v1.5. Where a screen mixes in-scope and deferred behaviour, the screen is split or limited rather than silently expanding the release.

| Screen concept | Course scope allocation | Core design treatment / boundary |
| --- | --- | --- |
| 1. Splash Screen | Core | Branding and initialization feedback; do not imply that remote services have initialized if not configured. |
| 2. Onboarding Screen 1 | Core | Explain purpose and user value in plain language. |
| 3. Onboarding Screen 2 | Core | Explain network-context variation; avoid claims that every network type is supported equally. |
| 4. Onboarding Screen 3 | Core concept, content simplified | Explain that user needs differ; do not imply automated activity detection or preference inference. |
| 5. Onboarding Screen 4 | Core concept, claims constrained | Explain that DēGlitch uses available context to support recommendations; do not claim a trained custom AI/ML model is running. |
| 6. Sign Up | Conditional | Only if D-02 selects and approves an identity service. |
| 7. Login | Conditional | Only if D-02 selects and approves an identity service. |
| 8. Forgot Password | Conditional | Must follow the approved identity-provider recovery contract. |
| 9. Home / Dashboard | Core | Connection state, supported metrics, current profile/endpoint reference and quick access to core tasks. |
| 10. Server Recommendation | Core | Explainable rule-based recommendation, source/freshness and user decision. |
| 11. Server List | Core, limited | Browse configured authorized endpoints; advanced search/filter/favourites are deferred. |
| 12. Server Details | Core, limited | Show approved metadata, mapping, freshness and supported measurements only. |
| 13. Activity Profiles | Deferred | Declared activity preference workflow is outside the Core Release 1 UC baseline. |
| 14. Activity Profile Details | Deferred | Do not introduce automatic activity detection or infer user intent. |
| 15. Network Monitoring | Limited Core | Core supports on-demand diagnostics; continuous monitoring dashboard/history is not implied. |
| 16. Network Health Details | Limited Core | Show only a transparent breakdown of supported current diagnostic/measurement inputs; no fabricated composite score. |
| 17. Diagnostics | Core | User-initiated supported tests with partial/unavailable states. |
| 18. Diagnostic Results | Core | Results, source, time, units, limitations and safe actions. |
| 19. AI Connection Assistant | Deferred | No Core Release 1 AI chat or remote prompt transmission. |
| 20. Connection Strategy | Deferred/limited information | Do not show a strategy engine or automation that has not been approved; a simple current mode/status may be shown if grounded. |
| 21. Adaptive Network Optimization | Deferred | Automatic optimization based on 2G/3G/4G/5G/Wi-Fi requires separate design and platform evidence. |
| 22. DēGlitch Lite Mode | Core | User-controlled Lite Mode with explicitly enumerated non-essential activity changes. |
| 23. Lite Mode Settings | Core | User controls only the Lite Mode activities actually supported by the current build. |
| 24. Device Optimization | Deferred | Hardware capability/battery-based auto-selection is not part of the Core Release 1 baseline. |
| 25. Network Switching | Deferred | Automatic response to network transitions is not implied; the app must refresh truthful state. |
| 26. Intelligent Failover | Excluded unless separately specified | Do not auto-switch endpoints or advertise intelligent failover. |
| 27. Data Saver | Deferred | Separate data-management feature, not part of Lite Mode unless explicitly enumerated in its requirements. |
| 28. Battery Saver | Deferred | Separate feature; no battery-saving claim without measured evidence. |
| 29. Adaptive Split Tunneling | Excluded unless separately specified | Requires platform-specific routing/security design and acceptance. |
| 30. Connection History | Core, optional/local | Local history only; user can view/clear it; no cloud sync implied. |
| 31. Network Profiles | Deferred/terminology-sensitive | Must not be confused with tunnel connection profiles or measured network context. |
| 32. Create Custom Network Profile | Deferred | Requires separate profile-preference use cases and data/consent design. |
| 33. Settings | Core, limited | Core settings include language, accessibility, Lite Mode and relevant local/privacy controls. Deferred settings are hidden or clearly unavailable. |
| 34. Profile | Conditional | Account profile is shown only when D-02 enables account-backed features. |
| 35. Language | Core | Only release-approved locales are offered; use the SRS locale matrix and fallback rules. |
| 36. Notifications | Deferred | Push categories remain out of Core Release 1. In-app status remains authoritative. |
| 37. Security & Privacy | Core, informational | Show truthful security/privacy explanations and available controls; do not claim unverified protections. |
| 38. Kill Switch | Excluded unless separately specified | Platform-specific kill-switch behaviour cannot be implied by a generic Protected badge. |
| 39. AI Model Details | Deferred | No model information screen for an unapproved or undeployed model. |
| 40. AI Recommendation Explanation | Core, narrowed | Explain rule-based reasons and source values; avoid black-box or model-accuracy claims. |
| 41. About DēGlitch | Core | Product description, app build/version and support/legal links as approved. No premium/payment section. |
| 42. Help & Support | Limited / deferred service workflow | Static help content may be designed separately; ticket submission and diagnostic upload are deferred. |
| 43. Connection Detail Screen | Core | Detail view for adapter-confirmed state, current profile/endpoint and supported measurements. |
| 44. Connection Reconfiguration Screen | Core, constrained | May show genuine progress for an explicitly requested operation; no fake optimization stages or automatic configuration changes. |
| 45. Server Recommendation Notification | Deferred | Push notification is not part of Core Release 1. An in-app recommendation card is permitted within the recommendation flow. |
| 46. Network Degradation Alert | Limited Core | May show a measured degraded state and safe next steps; no automatic switch. Must identify metric source/time. |
| 47. Network Recovery Screen | Core, constrained | Show recovery only after the adapter confirms a recovered/connected state. |
| 48. Main Navigation Map | Design artefact | Rebuild the navigation map from the approved Core Release 1 screen set; keep deferred routes out of the active navigation. |

## 16.1 Prototype Fidelity and Limitations

The responsive HTML dashboard is a visual/interaction prototype. Its JavaScript simulates connect/disconnect display changes, gateway selection, activity selection, diagnostics toast messages and an assistant preview. It explicitly labels the displayed measurements, gateways and activity as illustrative. It does not call a real tunnel adapter, authenticate against a production control plane, measure live latency or perform a real endpoint switch. Testers must not use it as evidence that these behaviours are implemented or verified.

The older PDF is a conceptual screen inventory. Example values such as 42 ms, 87/100, 420 MB and `XX%` are examples or placeholders, not baseline acceptance values. The UI design must replace placeholders only when a real supported measurement and its units/source are available.

# Part III — Quality, Engagement and Handover

# 17. Ethical Engagement and User Retention Strategy

## 17.1 Product-Specific Interpretation of Engagement

A gaming platform often benefits when users remain active for long sessions. DēGlitch is a connectivity and privacy utility, so the same objective would be inappropriate. The goal is **continued trust and repeated usefulness**, not maximum screen time. A successful VPN utility may require little daily interaction because the connection is working as expected.

The engagement design should help users understand value, return when there is a genuine need and trust recommendations. It should not create anxiety, unnecessary alerts or artificial reasons to keep the application open.

## 17.2 Ethical Value Loop

![DēGlitch engagement loop: observe permitted context, explain status, offer a relevant user-controlled action, show the measured outcome and reinforce trust.](DeGlitch_DSD_Assets_v1.0/engagement_loop.png)

| Stage and user value | Design mechanism | Guardrail |
| --- | --- | --- |
| Understand — User knows whether the tunnel is connected and what is currently known | Clear dashboard state and source-labelled measurements | Never use a green badge to hide Unknown or stale state. |
| Learn — User understands why a result or recommendation appears | Plain-language reasons and diagnostic explanations | Explain evidence and limitation, not a made-up cause. |
| Act — User can make an informed decision | Explicit Connect, Disconnect, select endpoint and Lite Mode actions | No hidden automatic changes. |
| Confirm — User can see what happened | Adapter-confirmed state and measured post-action result | Do not claim improvement without comparison evidence. |
| Trust — User sees predictable, respectful behaviour | Stable settings, privacy clarity, optional history and accurate alerts | No dark patterns, forced prompts or unnecessary notification pressure. |

## 17.3 Appropriate Retention Mechanisms

- **Reliable background utility:** make the app useful without requiring it to be open continuously.
- **Clear connection status:** one glance should answer whether the tunnel is confirmed active, disconnected or unknown.
- **Actionable diagnostics:** when there is a real problem, help the user understand it and choose a next step.
- **Useful recommendation explanations:** show why a candidate is suggested and what evidence is missing.
- **User-controlled Lite Mode:** help constrained-device/network users manage non-essential background activity.
- **Optional local history:** let users view their own sessions when troubleshooting or comparing experience.
- **Progressive onboarding:** explain a feature when it becomes relevant rather than overwhelming the user with a long feature tour.

## 17.4 Practices to Avoid

- Streaks or rewards for keeping a VPN connected when there is no user benefit.
- Artificial countdowns, false urgency or “a better server is waiting” messages without evidence.
- Repeated prompts after the user declines an optional recommendation.
- Notifications for every minor metric fluctuation.
- Gamified leaderboards for connection time, data volume or server switching.
- Hiding disconnect, history deletion, privacy or permission controls.
- Claiming that a user is unsafe or unprotected when the application cannot confirm the relevant platform state.

## 17.5 Future Engagement Features (Not Core Release 1)

Weekly summaries, opt-in degradation alerts, personalized tips, notification preferences and contextual learning content may be considered later. They require a defined purpose, notification controls, frequency limits, retention policy, consent and evidence that the message helps the user. Push notification delivery remains deferred under the SRS.

# 18. Accessibility, Localization and Content Design

## 18.1 Accessibility

The design must align with REQ-UX-001 through REQ-UX-004 in SRS v1.5. Critical flows need scalable text, accessible names for controls, logical keyboard/screen-reader order where supported and reduced-motion behaviour. The SRS includes WCAG 2.2 AA contrast thresholds of at least 4.5:1 for normal text and 3:1 for large text and essential non-text controls. Contrast checks must be performed on actual component states, not only the base palette.

## 18.2 Localization

The prior UI concept lists English, Chinese, Spanish, French, Russian and Krio. The final selectable locale set must follow the approved SRS locale matrix and evidence. Do not mark a language fully supported because a language option appears in a mock-up. Critical flows, truncation, date/number formats, fallback disclosures and translated error messages must be validated for each approved locale.

## 18.3 Content Style

- Prefer direct language: “Connection not confirmed” rather than vague “Something went wrong”.
- Distinguish “Unavailable”, “Unsupported”, “Stale”, “Failed” and “Unknown”.
- Explain the next safe step without blaming an ISP, server or device unless evidence supports that cause.
- Use a consistent vocabulary for profile, endpoint, adapter state, network measurement and recommendation.
- Avoid unsupported claims such as “10% faster”, “zero lag”, “fully anonymous” or guaranteed battery/data savings.

# 19. Design Verification and Handoff

## 19.1 Design-to-Requirement Traceability

| Design area | Primary SRS use cases | Representative requirement groups |
|---|---|---|
| Connection dashboard and lifecycle | UC-01, UC-08 | REQ-FUNC-001..003, REQ-INT-002, REQ-REL-001 |
| Local profile manager | UC-02 | REQ-INT-003, REQ-FUNC-010, REQ-SEC-001/002 |
| Endpoint list/detail | UC-03 | REQ-FUNC-004, REQ-INT-004, REQ-ENDPT-001/002, REQ-SEC-002 |
| Recommendation view | UC-04 | REQ-FUNC-005..007, REQ-PERF-001, REQ-SEC-003 |
| Diagnostics | UC-05 | REQ-FUNC-009, REQ-INT-001, REQ-SEC-003, REQ-OBS-001 |
| Lite Mode | UC-06 | REQ-FUNC-008, REQ-PERF-002, REQ-OBS-001 |
| Local history | UC-07 | REQ-FUNC-011, REQ-INT-003, REQ-SEC-001/003 |
| Outage/recovery states | UC-08, UC-09 | REQ-REL-001, REQ-AVAIL-001/002, REQ-OBS-001 |
| Onboarding and permissions | UC-11 | REQ-ONB-001, REQ-I18N-001..003, REQ-UX-001..004 |
| Account screens | UC-12 | REQ-AUTH-001..003; conditional on D-02 |
| Core build/release handoff | UC-10 (procedure) | REQ-COMP-001/002, REQ-INST-001, REQ-BUILD-001, REQ-PORT-001, REQ-POC-001 |

The SRS remains the complete source for individual requirement IDs, use-case allocations and TC-01 through TC-80. The screen mapping in §14.2 links the primary test IDs. The detailed procedures, inputs and pass criteria in the SRS remain unchanged; a design diagram or UX screenshot cannot replace them.

## 19.2 Minimum Evidence for a Design Handoff

A developer-to-tester handoff for a feature shall include:

- SRS version and requirement IDs;
- use-case ID and the applicable main/alternate flow;
- source commit and build identifier;
- platform/device/OS and adapter implementation/version;
- non-secret configuration reference;
- screen/component entry point;
- expected normal, loading, empty, unavailable, stale and error states;
- input fixture or authorized test endpoint reference;
- expected outcome and observable evidence;
- known limitations and open decisions;
- privacy/secret-leakage check.

## 19.3 Design Handoff Readiness

A component or screen is ready for implementation handoff when its responsibilities, input/output contracts, state ownership, event ordering, user-visible behaviour, no-data/error cases, data classifications, accessibility behaviour and linked requirements are defined. It is ready for test handoff when its expected outcomes are measurable and the test environment/fixtures are reproducible. Design completion, implementation, test execution and release verification are separate project states.

### 19.3.1 Handoff artefact checklist

For each increment, hand over: (1) SRS version and requirement/UC IDs; (2) design/component/screen IDs; (3) sequence and data-flow changes; (4) request/response/error contract version; (5) source commit/build/configuration reference with no secrets; (6) platform/device/OS/adapter capability; (7) fixture/test endpoint references; (8) expected normal/alternate/failure results; (9) accessibility and locale coverage; (10) known decision gates and blocked conditions; (11) test ID and evidence link; (12) rollback or safe-disable procedure for remote integrations.

# 20. Distributed-Team Working Agreement

## 20.1 Shared Source of Truth

The team must keep the SRS, system/user design document, architecture diagrams, UI reference assets and test evidence under version control. The latest approved revision must be identifiable by version and commit. Screenshots sent through chat are supporting discussion artefacts, not the authoritative design source.

## 20.2 Handoff and Change Workflow

1. A developer or designer identifies the SRS use case and requirement IDs before changing behaviour.
2. The proposed change is recorded in an issue or change request with rationale and affected components/screens/data flows.
3. Architecture or interaction diagrams are updated when boundaries or message flows change.
4. The interface contract and failure behaviour are updated before parallel teams implement against it.
5. A pull request links the change request and includes tests/evidence appropriate to the change.
6. A tester verifies the named build on the named platform/device using the documented fixture/configuration.
7. Any mismatch between the SRS and a design proposal is escalated; the SRS is not silently overridden.

## 20.3 Component Ownership (Role-Based)

| Work area | Ownership and collaboration | Required handoff |
| --- | --- | --- |
| Product scope and design baseline | Accountable: DēGlitch — Team E. Collaborators: product owner, engineering, QA and supervisor | Approved decision/change record and affected SRS/design IDs |
| Flutter presentation | Accountable: Client/UI owner. Collaborators: UX designer, QA | Screen contract, component states and responsive behaviour |
| Tunnel adapter/profile security | Accountable: Network/platform owner. Collaborators: Security/privacy specialist, QA | Adapter contract, secret boundary and platform test evidence |
| Context/diagnostics/recommendation | Accountable: Client/domain owner. Collaborators: Network engineer, QA | Input/output schema, measurement provenance and reason codes |
| Optional API and stores | Accountable: Service/data owner. Collaborators: Security/privacy, client owner | Approved API/data contract and lifecycle policy |
| Test plan/evidence | Accountable: QA owner. Collaborators: All technical owners | Test IDs, fixtures, device matrix and evidence record |
| Accessibility/localization | Accountable: UX/accessibility owner. Collaborators: Client owner, translators/locale specialists | Localization conformance checklist and approved locale/platform matrix |

DēGlitch — Team E is the document owner. Individual implementation/test owners and calendar dates must be assigned in the project tracker; this document does not invent personal assignments. Every interface must have one accountable role even where implementation is split across multiple remote contributors.

# 21. Design Decision and Open-Issue Register

The decisions below inherit the SRS D-01 to D-15 IDs. This design document does not close them. The current safe defaults are repeated here because they affect architecture and UI behaviour.

## Design decisions owned within this document

These are design refinements, not replacements for SRS decision IDs. The v1.0 document records the intended baseline. Any change after issue shall be recorded through the controlled change process and incorporated in v1.1 or a later revision.

| Design ID | Baseline design decision | Constraint / dependency |
|---|---|---|
| DD-01 | Recommendation uses a deterministic, versioned lexicographic comparator: eligibility first, then approved current metrics in the stated order, then stable endpoint ID tie-break. No opaque weighted score. | Must be approved against D-13's mandatory fields/freshness before recommendation acceptance is baselined. |
| DD-02 | Diagnostic checks return measured/unavailable/unsupported/failed/timed_out per check. Pass/Warning/Problem requires approved check-specific thresholds. | No pass/fail status is asserted until the test method and platform threshold are approved. |
| DD-03 | Local history is opt-in and off by default; clear-one/clear-all; local-only; no invented TTL. | D-05/D-12 govern retention, export, deletion and backup requirements; keep off if interim retention is not approved. |
| DD-04 | Lite Mode applies exactly REQ-LITE-001/002/003; only pause jobs that exist; manual refresh, security and adapter-state tasks continue. | D-03/D-04 and the configured scheduler determine whether a scheduled catalogue job exists; test against TC-78..80. |
| DD-05 | Tunnel secrets use a platform-protected vault API and opaque handle; format parsing and actual vault implementation are platform-specific. | D-01/D-03 and platform qualification evidence required; no app-level database or Firebase secret field. |
| DD-06 | Responsive design uses mobile bottom navigation, tablet rail/drawer and desktop sidebar as design intent; prototype CSS breakpoints are not Flutter breakpoints. | Validate exact layouts and breakpoints against device constraints and platform conventions before implementation handoff. |
| DD-07 | Every measurement carries source, method, unit (when dimensional), observation time and availability; stale thresholds are source-specific. | D-13 approves recommendation subset/freshness; platform adapter defines the available diagnostic measurements. |

The unresolved product/platform/service decisions remain in the SRS table that follows.

| SRS decision | Design impact and current safe default | Required resolution gate |
| --- | --- | --- |
| D-01 Platform/tunnel selection | Impact: Adapter implementation, permissions, state mapping, UI capability flags. Safe default: No platform is release-approved; do not expose unsupported tunnel controls as working | Before committing a Core Release 1 platform/tunnel implementation |
| D-02 Identity/account service | Impact: Sign-up, login, recovery, sessions and account profile screens. Safe default: Account screens remain unavailable/conditional | Before enabling account-backed workflows |
| D-03 APIs and data stores | Impact: Local persistence, endpoint metadata and remote data design. Safe default: Keep core local where specified; no unapproved remote dependency or final store claim | Before remote API/store integration |
| D-04 Endpoint source/fleet | Impact: Server list, profile mapping and freshness. Safe default: Use only explicitly configured authorized endpoints; no assumed production fleet | Before enabling a catalogue service |
| D-05 History/consent/retention | Impact: Session/history display and remote records. Safe default: Optional local history only; no remote history/chat | Before any remote history or chat is enabled |
| D-06 AI provider/context | Impact: Assistant UI and external inference. Safe default: AI assistant remains disabled | Before AI service enablement |
| D-07 Predictive preference signals | Impact: Activity inference and personalisation. Safe default: Inference remains disabled; declared settings remain distinct | Before inference development/enablement |
| D-08 Model gate | Impact: Trained model use, metrics and rollback. Safe default: Rule-based recommendation baseline only | Before a trained model is evaluated for release |
| D-09 Performance/state targets | Impact: Dashboard response and state transition acceptance. Safe default: Proposed p95 targets remain pending approval; reports are descriptive until approved | Before SRS approval and formal performance testing |
| D-10 Regions/capacity/traffic | Impact: Production topology and availability claims. Safe default: No public production-region/global-availability claim | Before production infrastructure commitment |
| D-11 Incident/support owners | Impact: Support/operations UI and escalation. Safe default: No support/incident workflow represented as active | Before public production operation |
| D-12 Export/deletion lifecycle | Impact: Account data and remote store removal. Safe default: No completion claim until stores/backups are covered | Before account data-rights feature enablement |
| D-13 Recommendation input/freshness | Impact: Context schema and recommendation UX. Safe default: Only signed-off schema fields; unavailable inputs remain unknown | Before recommendation acceptance is baselined |
| D-14 Network Boost comparison | Impact: Optimization screen and measured improvement claims. Safe default: Network Boost remains deferred; no percentage claims | Before any Network Boost action/claim |
| D-15 Optional-service timeout/retry | Impact: Resilience and outage UI. Safe default: No optional remote integration without a service-specific profile | Before optional remote integration is enabled |

# 22. Risks and Design Safeguards

| Risk | Why it matters | Safeguard |
|---|---|---|
| Old UI concepts are mistaken for release scope | Developers may implement deferred features or assume they exist | Screen disposition table and SRS mapping are mandatory in pull requests. |
| UI state diverges from tunnel state | Users may believe traffic is protected when it is not | Adapter-authoritative state and explicit Unknown/Error treatment. |
| Example metrics are treated as real | Misleading recommendations and user trust damage | Label fixtures; require source/time/unit and build evidence. |
| Secrets leak through local data/logs/repository | Severe security and privacy impact | Platform-protected secret boundary; automated and manual leakage checks. |
| Optional API outage disables local work | Poor resilience and unnecessary dependency | Isolate remote adapters and keep unrelated local workflows available. |
| Technology decisions are assumed from existing code | Technical debt and incorrect production architecture | D-01 to D-15 remain explicit; implementation stack is not production approval. |
| Engagement design creates alert fatigue | Users may ignore important information | Only relevant, user-controlled and evidence-backed notices; push remains deferred. |
| Accessibility is added late | Rework and exclusion | Include accessibility in each screen contract and verify it in the associated tests. |
| Distributed team members implement different assumptions | Integration defects and inconsistent UI behaviour | Shared contracts, issue links, versioned diagrams and evidence templates. |

# 23. Course Implementation and Delivery Boundary

## 23.1 Design Specification Baseline

This document is the controlled design specification for the DēGlitch course project and is owned by DēGlitch — Team E. DG-SRS v1.5 remains authoritative for product scope, normative requirements, use cases, acceptance criteria and product decisions. This specification defines the intended architecture, data movement, component responsibilities, user-facing behaviour and technical handoff needed to implement that scope.

The design baseline includes the system context, logical architecture, Level 0 and Level 1 data-flow views, runtime interaction sequences, connection state model, logical data model, interface contracts, security and privacy controls, screen specifications, responsive behaviour, accessibility, localization and team handoff arrangements. These design elements are linked to the relevant SRS requirements and use cases in §§14 and 19 and Appendix B.

## 23.2 Course Implementation Commitment

The Core Release 1 behaviours defined by DG-SRS v1.5 and allocated in this specification form the intended course implementation and demonstration baseline. The team is expected to implement and demonstrate these behaviours before the final course presentation. The design baseline does not report the current completion state of source code; implementation progress and test evidence are maintained in the team's project tracker and build/evidence records.

| Course capability | Required course implementation outcome | Primary use cases |
|---|---|---|
| Connection lifecycle | User-requested connect/disconnect with adapter-confirmed state, permission handling and truthful failure states. | UC-01, UC-08 |
| Local profile management | Import, validate, protect and manage authorized local tunnel profiles without exposing secret material. | UC-02 |
| Endpoint selection | Browse configured authorized endpoints, show source/freshness appropriately and prevent selection without a valid profile mapping. | UC-03 |
| Recommendation | Generate an explainable recommendation using the approved rule-based baseline and supported, current inputs; return insufficient-data when required evidence is absent. | UC-04 |
| Diagnostics | Run supported on-demand checks and show source, time, unit, result state and unavailable conditions. | UC-05 |
| Lite Mode | Implement the three independently specified Lite Mode controls and preserve required security/connection-state work. | UC-06 |
| Local connection history | Provide optional local session history with user-visible clearing/deletion behaviour. | UC-07 |
| Onboarding and permissions | Explain first-use setup and operating-system permissions for qualified platforms. | UC-11 |
| Account/session functions | Include only when D-02 is resolved and the identity service/security contract is approved. | UC-12 (conditional) |
| Release build and demonstration | Produce a reproducible course build and record platform/device, configuration, test outcomes and known limitations. | UC-10 (procedure) |

## 23.3 Course Scope Exclusions

Subscription plans, payment, billing, checkout, invoicing, refunds, monetization and entitlement enforcement are outside this course project. Public launch planning, commercial operations, production fleet expansion, procurement and post-course service operations are also outside this specification. Deferred features identified in §16 remain outside the Core Release 1 course demonstration unless the SRS is changed through its controlled change process.

## 23.4 Implementation Evidence and Demonstration

For each implemented course capability, the team shall retain the source commit/build identifier, platform/device/OS configuration, relevant SRS requirement and use-case IDs, applicable test IDs, test inputs, expected and observed outcomes, execution status, evidence location and known limitations. A demonstration must distinguish live measurements from fixtures/sample data and must not claim a platform or integration capability beyond the recorded evidence.

The design specification defines what the team is building and how the parts fit together. The implementation and test records establish what is actually working in the course build.

# Appendix A — Terminology

| Term | Meaning in this document |
|---|---|
| Adapter-confirmed state | Normalized connection state supported by a fresh event or query from the platform/tunnel adapter. |
| Operation status | Progress/outcome of a user command (for example AwaitingPermission or TimedOut); separate from the tunnel lifecycle state. |
| D1 local store | Ordinary persistence boundary for non-secret settings, metadata and optional history. |
| D2 protected store | Platform-protected vault/API for raw tunnel profile/private-key material; not an ordinary application database. |
| Opaque profile handle | Non-secret reference used by the client/adapter to access a protected profile without exposing its contents. |
| Control plane | Optional authenticated services for metadata/account/operations; not the VPN user-traffic path. |
| Data plane | Encrypted VPN user traffic through the authorized tunnel endpoint. |
| Endpoint | Authorized VPN destination metadata entry. |
| Fixture | Synthetic or sample data used for repeatable tests; never shown as live telemetry. |
| Local profile | User's locally configured tunnel connection profile; secrets are protected separately. |
| Network context | Permitted, time-bounded observations about the current access network/device environment. |
| Recommendation | Explainable suggestion returned by the recommendation service; not an action authorization. |
| DSD | Design Specification Document. |
| UX design | User experience design content within this specification. |
| UI | User Interface. |
| Unknown | The system cannot currently confirm the relevant state/value. It is not equivalent to zero or disconnected. |

# Appendix B — Core Design Traceability Quick Reference

| Core use case | Primary design sections | Principal screens/components |
|---|---|---|
| UC-01 Connect/disconnect | §§5, 6.1, 7.1–7.2, 9, 14.2 | Home, Connection Detail, C-CONN, C-ADAPTER |
| UC-02 Manage local profile | §§5.2, 6.3, 8, 10, 14.2 | Profiles, C-PROFILE, C-LOCAL |
| UC-03 Browse/select endpoint | §§5.2, 5.3, 9.2, 14.2 | Servers, Endpoint Details, C-ENDPOINT |
| UC-04 Recommendation | §§5.3, 6.2, 8.5, 14.2 | Recommendation, C-CONTEXT, C-RECOMMEND |
| UC-05 Diagnostics | §§5.4, 8.4, 14.2 | Diagnostics, Results, C-DIAG |
| UC-06 Lite Mode | §§4.2, 6.5, 13.6, 14.2 | Lite Mode, Settings, C-LITE |
| UC-07 Local history | §§5.2, 8.2, 14.2 | History, C-HISTORY |
| UC-08 Interruption recovery | §§6.6, 7.1–7.2, 14.2 | Home, Recovery, C-CONN/C-ADAPTER |
| UC-09 Optional service outage | §§5.2, 6.7, 7.3 | Endpoint/Diagnostics unavailable state, C-API |
| UC-10 Release verification procedure | §§11, 19, 20 | Build evidence and test handoff |
| UC-11 Onboarding/permissions | §§13.1, 14.2, 18 | Splash, onboarding and permission explanation |
| UC-12 Account/session (conditional) | §§2.2, 9.4, 21 | Sign-up/Login/Recovery only after D-02 |

# Appendix C — References

1. DēGlitch Software Requirements Specification v1.5, 16 November 2026. Primary source for scope, requirements, use cases, test IDs and open decisions.
2. DēGlitch Architecture Description v1.5, 16 November 2026. Companion architecture reference covering the logical component model, data model and API/AI contracts; technology and interface decisions require technical-owner approval before implementation.
3. Complete Light-Mode UI Specification, 36-page project reference (48 screen concepts). Earlier visual and screen-inventory reference; screen scope reconciled in §16.
4. DēGlitch Responsive Desktop/Tablet Dashboard Prototype, HTML project reference. Dashboard visual and responsive interaction reference; all displayed measurements and simulated actions are illustrative.
5. ISO/IEC/IEEE 42010:2022, *Software, systems and enterprise — Architecture description*. Used as a reference for stakeholder concerns and architecture views. https://www.iso.org/standard/74393.html
6. ISO 9241-210:2019, *Ergonomics of human-system interaction — Part 210: Human-centred design for interactive systems*. Used as a reference for human-centred design throughout the lifecycle. https://www.iso.org/standard/77520.html
7. W3C, *Web Content Accessibility Guidelines (WCAG) 2.2*. Used as an accessibility reference; SRS v1.5 contains the applicable project acceptance thresholds. https://www.w3.org/TR/WCAG22/

---

**End of DēGlitch Design Specification Document v1.0 — Owner: DēGlitch — Team E**
