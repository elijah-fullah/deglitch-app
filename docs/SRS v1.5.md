---
Title: "DēGlitch Software Requirements Specification"
---

*Context-Aware Adaptive Connectivity | Core Product Requirements | Version 1.5*

Elijah Fullah

9 November 2026

# Table of Contents

- [Document Control](#document-control)
- [1. Introduction](#1-introduction)
- [2. Product description](#2-product-description)
- [3. System context and model](#3-system-context-and-model)
- [4. Requirements baseline](#4-requirements-baseline)
  - [4.1 External interfaces](#41-external-interfaces)
  - [4.2 Functional requirements](#42-functional-requirements)
  - [4.3 Quality, security, reliability, availability and observability requirements](#43-quality-security-reliability-availability-and-observability-requirements)
  - [4.4 Platform permission requirement](#44-platform-permission-requirement)
  - [4.5 Model evaluation and ML release control](#45-model-evaluation-and-ml-release-control)
  - [4.6 Identity, onboarding and account lifecycle requirements](#46-identity-onboarding-and-account-lifecycle-requirements)
  - [4.7 Network profiles and declared preferences](#47-network-profiles-and-declared-preferences)
  - [4.8 AI assistant and personalization requirements](#48-ai-assistant-and-personalization-requirements)
  - [4.9 Endpoint discovery and network optimization requirements](#49-endpoint-discovery-and-network-optimization-requirements)
  - [4.10 Notifications, localization, accessibility and privacy requirements](#410-notifications-localization-accessibility-and-privacy-requirements)
  - [4.11 Control-plane, operations and model-governance requirements](#411-control-plane-operations-and-model-governance-requirements)
  - [4.12 Requirement attribute, allocation and lifecycle register](#412-requirement-attribute-allocation-and-lifecycle-register)
  - [4.13 Project and release-control requirements (not product behavior)](#413-project-and-release-control-requirements-not-product-behavior)
- [5. Use-case specifications and flow diagrams](#5-use-case-specifications-and-flow-diagrams)
  - [UC-01 — Connect or disconnect using a valid local profile](#uc-01-connect-or-disconnect-using-a-valid-local-profile)
  - [UC-02 — Import, validate and manage a local profile](#uc-02-import-validate-and-manage-a-local-profile)
  - [UC-03 — Browse and select an endpoint](#uc-03-browse-and-select-an-endpoint)
  - [UC-04 — Generate and review a context-aware recommendation](#uc-04-generate-and-review-a-context-aware-recommendation)
  - [UC-05 — Run on-demand network diagnostics](#uc-05-run-on-demand-network-diagnostics)
  - [UC-06 — Enable or disable Lite Mode](#uc-06-enable-or-disable-lite-mode)
  - [UC-07 — View and clear local connection history](#uc-07-view-and-clear-local-connection-history)
  - [UC-08 — Recover visible state after network/tunnel interruption](#uc-08-recover-visible-state-after-networktunnel-interruption)
  - [UC-09 — Continue safely when an optional remote service is unavailable](#uc-09-continue-safely-when-an-optional-remote-service-is-unavailable)
  - [UC-10 — Build, install and validate a product release (release verification procedure; not a product use case)](#uc-10-build-install-and-validate-a-product-release-release-verification-procedure-not-a-product-use-case)
  - [UC-11 — Onboard and configure permissions](#uc-11-onboard-and-configure-permissions)
  - [UC-12 — Register, authenticate and manage a session](#uc-12-register-authenticate-and-manage-a-session)
  - [UC-13 — Understand the current network profile](#uc-13-understand-the-current-network-profile)
  - [UC-14 — Configure activity and connection preferences](#uc-14-configure-activity-and-connection-preferences)
  - [UC-15 — Receive and manage predictive preference suggestions](#uc-15-receive-and-manage-predictive-preference-suggestions)
  - [UC-16 — Use AI chat for product and network assistance](#uc-16-use-ai-chat-for-product-and-network-assistance)
  - [UC-17 — Search, filter and favorite endpoints](#uc-17-search-filter-and-favorite-endpoints)
  - [UC-18 — Configure language, accessibility and notifications](#uc-18-configure-language-accessibility-and-notifications)
  - [UC-19 — Manage consent, export and deletion requests](#uc-19-manage-consent-export-and-deletion-requests)
  - [UC-20 — Measure Network Boost recommendations](#uc-20-measure-network-boost-recommendations)
  - [UC-21 — Maintain the authorized endpoint catalogue](#uc-21-maintain-the-authorized-endpoint-catalogue)
  - [UC-22 — Monitor service health, capacity and cost](#uc-22-monitor-service-health-capacity-and-cost)
  - [UC-23 — Evaluate, promote and roll back an AI model](#uc-23-evaluate-promote-and-roll-back-an-ai-model)
  - [UC-24 — Request support using redacted diagnostics](#uc-24-request-support-using-redacted-diagnostics)
- [6. Quality attributes and service objectives](#6-quality-attributes-and-service-objectives)
- [7. System boundary and architecture constraints (requirements-level summary)](#7-system-boundary-and-architecture-constraints-requirements-level-summary)
- [8. Data and interface constraints (requirements-level summary)](#8-data-and-interface-constraints-requirements-level-summary)
- [9. Data governance, privacy and security](#9-data-governance-privacy-and-security)
- [10. Verification and acceptance evidence](#10-verification-and-acceptance-evidence)
- [11. Release lifecycle and operational readiness boundary (informative)](#11-release-lifecycle-and-operational-readiness-boundary-informative)
- [12. Release boundary and change control](#12-release-boundary-and-change-control)
- [13. Risks, dependencies and decision register](#13-risks-dependencies-and-decision-register)
- [14. References](#14-references)
- [Appendix A. Change record](#appendix-a-change-record)
- [Appendix B. Peer-review correction coverage](#appendix-b-peer-review-correction-coverage)
- [Appendix C. Status definitions](#appendix-c-status-definitions)

[[PAGEBREAK]]

# Document Control

**Document ID:** DG-SRS  
**Title:** DēGlitch — Context-Aware Adaptive Connectivity  
**Version:** 1.5  
**Owner:** Elijah Fullah  
**Date:** 16 November 2026  
**Lifecycle:** Revised SRS specification baseline — pending product-owner approval; implementation and system verification are outside this document revision  
**Supersedes:** Version 1.4 for the core product requirements baseline. Subscription and payment requirements remain in a separate specification and are not included in this document.

## Revision history

| Version | Date | Change |
|---|---|---|
| 0.1 | 16 Oct 2026 | Initial product requirements. |
| 0.2 | 17 Oct 2026 | Reorganized requirements and document structure. |
| 1.0 | 21 Oct 2026 | Established the initial requirements baseline and UI inventory. |
| 1.1 | 26 Oct 2026 | Added system models, first use case, architecture and API rationale, logical data model, data controls and project planning. |
| 1.2 | 26 Oct 2026 | Expanded product features, Firebase feasibility and data model, plus infrastructure and cost scenarios. |
| 1.3 | 28 Oct 2026 | Expanded core use cases, flow diagrams, traceability and verification scenarios. |
| 1.4 | 29 Oct 2026 | Consolidated architecture, core and personalization ERDs, 63 requirements, 24 use cases, AI/chat/predictive preference contracts, operations and infrastructure cost model into one product specification. |
| 1.5 | 16 Nov 2026 | Reworked the SRS against all 44 Group C and Team D findings; clarified Release 1 scope, decomposed independently testable behaviors, corrected requirement counts, completed use-case records, platform and locale matrices, requirement attributes, traceability and verification criteria. The system itself is not claimed to be implemented or verified. |

## Baseline and change control

Version 1.5 is the proposed core-release requirements baseline. Until approved, version 1.4 remains the previously maintained baseline. Requirement identifiers are stable across versions. The change-control rule requires every future change to record its rationale, affected requirements, use cases, architecture/data interfaces, tests, privacy/security impact, cost and migration implications. Existing IDs are never reused or silently renumbered. A repeatable inventory of the v1.4 requirement tables identifies 63 distinct permanent requirement IDs, including REQ-I18N-001. Version 1.5 retains all 63 existing identifiers and adds 18 separately identified behaviors, giving 81 unique requirement IDs. The total is separated into 72 product requirements and 9 project/release-control requirements. Existing identifiers are not silently renumbered or reused.

## Product assumptions and lifecycle

DēGlitch is specified as a production-intended software product. Production readiness is a target that must be demonstrated through implementation, security and privacy review, operational readiness, platform-specific verification and release evidence. A target architecture or requirement does not by itself establish that a service is deployed or a capability is verified. Release records distinguish **Planned**, **Implemented**, **Tested**, **Verified**, and **Verified for release**. **Verified** means that the stated requirement or test has passed its defined verification criteria for the recorded configuration; **Verified for release** additionally means that the evidence has been accepted for a named release configuration and its applicable release gates. These states are not interchangeable.

The product design assumes that users may have constrained mobile networks, fluctuating connectivity, different device capabilities and different language preferences. The first supported platform, authorized tunnel provider, endpoint regions, production identity provider, remote AI provider and hosting topology must be explicitly selected and validated before they are treated as deployed configuration.

# 1. Introduction

## 1.1 Purpose
This SRS defines DēGlitch’s scope, actors, functional and non-functional requirements, external interfaces, constraints, use cases, acceptance criteria and verification approach. It is the shared baseline for implementation, peer review and change control. A screen mock-up is not evidence that behavior meets a requirement; verification requires recorded results tied to an ID and build.

## 1.2 Scope
DēGlitch is a client application for user-controlled VPN connectivity and connection awareness. The core release is limited to workflows that a user can exercise on a named, verified platform using an authorized tunnel configuration and available endpoint source. The SRS distinguishes product requirements from project delivery activities and future service-operation capabilities.

### Core Release 1 — in scope

- First-launch onboarding and permission explanation (UC-11), plus account registration, authentication, session expiry and sign-out only where the account service is configured and approved (UC-12).
- Display of adapter-confirmed connection state and user-requested connect/disconnect actions (UC-01).
- Local profile import, validation and management without exposing profile secrets (UC-02).
- Browse and select from an authorized, configured endpoint catalogue (UC-03). A catalogue entry is selectable only when it has a valid authorized profile mapping.
- Generate and review explainable recommendations using a documented, rule-based baseline and supported inputs; return insufficient-data when evidence is missing (UC-04).
- On-demand diagnostics using supported measurements, with source, time, units and unavailable-state handling (UC-05).
- User-controlled Lite Mode, limited to a documented list of non-essential activities (UC-06).
- Optional local connection history with user-visible clearing/deletion (UC-07).
- Accurate recovery of visible state after network/tunnel interruption (UC-08).
- Safe behavior when optional remote dependencies are unavailable (UC-09).

### Release boundary and explicit exclusions

- The release baseline is UC-01 through UC-09 plus UC-11 and UC-12. UC-10 is a project/release verification procedure, not an end-user product use case; its useful verification steps are retained in Chapter 10.
- Subscription, plans, payment, billing, checkout, invoicing, refunds, trials, payment-provider integration and entitlement enforcement are excluded. They remain governed by a separate subscription/payment specification pending approval. No payment requirement or payment workflow is implied by this SRS.
- Predictive preference inference, AI chat, model training/registry, network boost claims, support-ticket workflows, administrator portal, production fleet administration, billing/traffic operations dashboards and multi-region service operations are not part of Core Release 1. They are retained only as deferred capability records or conditional requirements where necessary for forward traceability.
- Automatic failover, split tunnelling, always-on VPN, kill switch, automatic endpoint switching and unattended changes to OS network settings are excluded unless separately specified, approved and verified for a named platform.
- A ten-country fleet is a product roadmap ambition, not a Core Release 1 acceptance criterion. Only individually authorized and tested endpoints may be represented as available.
- No fixed speed, latency improvement, battery saving, data saving, anonymity or availability guarantee is made without controlled evidence for the exact claim and conditions.

### Release 1 capability disposition

| Capability | Release 1 disposition | Boundary / reason |
|---|---|---|
| Local VPN connection control and adapter-confirmed state | In scope, subject to a platform being approved in §2.3 | Requires an authorized tunnel integration and platform-specific permission/state behavior. |
| Local tunnel profile import and protected storage | In scope, subject to platform protected-storage support | Raw profiles and secrets remain within the protected local secret boundary. |
| Browse/select configured endpoint | In scope | Search/favorite directory functions are deferred; an endpoint must map to an authorized profile. |
| Rule-based recommendation and supported diagnostics | In scope | Requires the approved recommendation input schema in D-13; unsupported fields remain unavailable. |
| Lite Mode and optional local history | In scope | Lite Mode activities are explicitly enumerated; history is local and optional. |
| Onboarding, localization and accessibility baseline | In scope | Only locale/platform rows meeting their release criteria may be claimed as supported. |
| Account registration, sign-in, session, recovery and server-side authorization | Conditional | Not enabled until D-02 selects and approves the identity/account service and security contract. |
| AI chat, inferred preferences, push notifications and support workflows | Won't this release | Separate providers, consent, data lifecycle and validation are required. |
| Endpoint search/favorites, Network Boost, operations portal, production monitoring and model governance | Won't this release | Requires separate approved services, data contracts and operational ownership. |
| Subscription, payment and entitlement enforcement | Out of scope | Governed by a separate specification and approval. |

### Deferred capability handling
Deferred requirements retain their stable IDs but are marked **Deferred / not applicable to Core Release 1** in the allocation register. They must not be presented as implemented, enabled, release-blocking, or available to users unless a later approved change moves them into scope with acceptance criteria, dependencies, privacy review and tests.

## 1.3 Intended readers
Product owner, engineering, security/privacy, operations, support, quality assurance and other authorized stakeholders. Readers should be able to identify each requirement, understand its user value, see the expected behavior in normal and failure scenarios, and determine how compliance will be tested.

## 1.4 Definitions and abbreviations

| Term | Definition |
|---|---|
| Account holder | An end user with a valid account session when an approved identity service is enabled. |
| Adapter | Platform-specific interface through which the application requests tunnel operations and receives authoritative operating-system/tunnel state. |
| Authorized profile mapping | A validated association between an endpoint catalogue entry and a tunnel connection profile that the user or service is authorized to use. |
| Catalogue | A source of authorized endpoint metadata. Entries may be live, cached, stale or test fixtures and must be labelled accordingly. |
| Connection state | The status reported by the platform/tunnel adapter; a user action or pending request alone does not establish Connected. |
| Control plane | An optional authenticated service for account, catalogue or operational metadata. It does not carry VPN user payload traffic. |
| Endpoint | A logical VPN destination entry presented to the client. It may represent one or more underlying VPN servers, but it must map to an authorized connection profile before use. |
| Fallback locale | The locale used for a string that is not translated in the user's selected locale; the fallback must be disclosed for critical content. |
| Fixture/sample data | Test data that must be identified as non-live and must never be represented as current telemetry. |
| Krio locale | The Krio language locale used by the application; the locale identifier recorded in the locale matrix is `kri`. |
| Lite Mode | User-selected mode that changes only the non-essential activities expressly listed in REQ-FUNC-008 and its linked acceptance criteria. |
| Network Boost | A deferred optimization-assessment capability evaluated only under the controlled, comparable measurement protocol in REQ-NETOPT-001 and D-14. No fixed improvement is implied. |
| Network profile | A time-bounded summary of permitted network measurements and context, with each field labelled by source, observation time and availability. It is not a user preference profile or tunnel connection profile. |
| POC | Proof of Concept; a limited technical demonstration used to examine feasibility, not evidence of production readiness. |
| Reason code | A stable machine-readable explanation associated with a recommendation or insufficiency result. |
| SRS | Software Requirements Specification. |
| Tunnel connection profile | The authorized tunnel configuration used to establish a VPN connection. Private key and raw configuration material are held only in platform-protected secret storage. |
| User preference profile | Settings explicitly declared by the user, such as activity priority or connection preference. It is distinct from measured network context and from a tunnel connection profile. |
| TBD | An unresolved decision or value with an owner and resolution gate. It is not a priority and cannot be used as a passing acceptance result. |

Lifecycle states are defined once in Appendix C. This glossary does not redefine Planned, Implemented, Tested, Verified or Verified for release.

# 2. Product description

## 2.1 Product perspective
DēGlitch Core Release 1 is a user-facing client for controlled VPN connectivity, endpoint selection from an authorized source, connection recommendations, on-demand diagnostics and local connection management. Its required runtime behavior is defined in Chapter 4 and the Core Release 1 use cases. A separately secured control plane may be introduced only where a requirement is explicitly marked conditional and its provider, interface, data handling and authorization have been approved.

The broader product architecture may later include preference inference, an AI assistant, notifications, support workflows, model governance and service operations. These are roadmap capabilities, not assumed Core Release 1 runtime services. Flutter is the current UI implementation technology and is treated as an implementation/design constraint, not as proof of platform VPN support. Local profile secrets remain in platform-protected storage; VPN payload traffic uses the authorized tunnel and does not pass through the application metadata API.

## 2.2 User classes and external actors

The following classification separates Core Release 1 runtime actors from project/release stakeholders and actors that apply only to future or conditionally enabled services. Inclusion in this table does not imply that a service is deployed or that a role participates in Core Release 1.

| Actor | Classification | Responsibilities / relationship |
|---|---|---|
| End user | Core Release 1 | Completes onboarding; requests connect/disconnect; imports and selects a local profile; browses eligible configured endpoints; reviews rule-based recommendations; runs diagnostics; controls Lite Mode; and optionally views or clears local history. |
| New user | Core Release 1 user state | An end user who has not completed onboarding. This is a user state, not a separate privileged role. |
| Account holder | Conditional Core Release 1 | Uses registration, sign-in, recovery and session functions only when the identity provider and account service have been selected, configured and approved. |
| Operating system / tunnel adapter | Core Release 1 external system | Provides permission flows and authoritative tunnel lifecycle state and supported measurement fields. |
| Authorized endpoint / configuration source | Core Release 1 external dependency | Supplies endpoint/profile configuration authorized for the test or release; it is not assumed to be a DēGlitch-operated multi-region fleet. |
| Release engineer / tester | Release-control stakeholder | Builds, installs and verifies a named release candidate; this role is not a normal product user. |
| Product owner | Governance stakeholder | Approves scope, priorities, source-of-truth decisions, measurement targets, data purposes and release criteria. This is not a product actor unless a separately specified workflow gives the role a direct interaction. |
| Identity provider / account service | Conditional external system | Authenticates account holders and returns session-related results only when the account path is enabled. Authorization of protected backend operations remains server-side. |
| Optional endpoint metadata service | Conditional external system | Supplies endpoint metadata only when a selected and approved service is configured. |
| Operations administrator | Future service-operations role | Maintains endpoint metadata, health, access controls, service alerts and budget limits if the future operations service is approved and deployed. |
| Support agent | Future support role | Handles user-authorized support cases using redacted information if a support workflow is approved and deployed. |
| AI/model operator | Future model-governance role | Evaluates, promotes and rolls back versioned models if model-backed capabilities are approved and deployed. |
| AI provider / model runtime | Deferred or conditional external system | Receives only minimum approved context if a future AI capability is enabled; it is not a Core Release 1 dependency. |
| Notification service | Deferred or conditional external system | Delivers user-enabled notification categories only if notification capability is later approved and configured. |


## 2.3 Operating environment and platform support
Flutter is used for the application UI. Android, iOS, macOS, Windows and Linux are intended targets, but a UI launch on a platform does not establish VPN/tunnel support. The release/test record must identify exact device/OS/build combinations and the VPN capabilities actually verified for each. Production claims are limited to named device/OS/build combinations that have passed acceptance tests. A phased rollout may be used, but every phase must state supported features and limitations.

### Core Release 1 platform verification matrix

The SRS does not infer VPN support from a successful Flutter build or from a general statement that a platform is a target. No exact device/OS/build evidence is embedded in this document, so the release baseline starts with the following states. Update a row only when test evidence exists.

| Platform family | App UI | VPN/tunnel lifecycle | Release claim |
|---|---|---|---|
| Android | Not verified in this SRS | Not verified in this SRS | Not approved |
| iOS | Not verified in this SRS | Not verified in this SRS | Not approved |
| macOS | Not verified in this SRS | Not verified in this SRS | Not approved |
| Windows | Not verified in this SRS | Not verified in this SRS | Not approved |
| Linux | Not verified in this SRS | Not verified in this SRS | Not approved |

A release record must replace these entries with exact device model, OS version, app build, tunnel implementation/version, permission result, connect/disconnect result, adapter-state evidence and failure-path result. Unsupported or untested combinations remain clearly labelled.


### Feature-by-platform applicability matrix

The status **Not qualified** means that the SRS does not yet claim support; it is not a negative finding about technical feasibility. An entry can change to **Approved** only after D-01 is resolved and the exact device, OS version, build, tunnel implementation and relevant acceptance tests are recorded. A platform may support the application UI without supporting the VPN functions.

| Function / capability | Android | iOS | macOS | Windows | Linux | Qualification required |
|---|---|---|---|---|---|---|
| Application UI and navigation | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Build, launch, critical-flow and accessibility evidence |
| Import and validate local tunnel profile | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | File access, validation and protected-storage evidence |
| Protected secret storage | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Platform keystore/keychain or approved secure-storage inspection |
| Connect/disconnect and adapter-confirmed state | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Supported tunnel API, permission, connect, disconnect and failure tests |
| Network-context and diagnostic measurements | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Per-field OS/API availability, units, permission and provenance tests |
| Endpoint browse/select | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Authorized catalogue and profile mapping test |
| Recommendation display | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Approved input schema and end-to-end recommendation test |
| Lite Mode | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Test each listed activity independently on the platform |
| Local history | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Local persistence, disabled-state and deletion tests |
| Locale and accessibility behavior | Not qualified | Not qualified | Not qualified | Not qualified | Not qualified | Locale matrix and accessibility test results |
| Push notifications | Deferred | Deferred | Deferred | Deferred | Deferred | Not part of Core Release 1; requires later provider/permission approval |

No row in this matrix is currently marked Approved by this SRS. This is an intentionally conservative specification state; it does not make a claim about work that may exist in a development branch or on an individual device.

## 2.4 Design principles that constrain requirements

- **Truthful state:** report adapter-confirmed state; absent metrics remain unavailable, not guessed.
- **User control:** recommendations are suggestions. No action switches endpoint or changes OS network configuration without a separately approved and enabled requirement.
- **Least data:** collect only fields required by a documented feature or test. Do not collect browsing content or packet payloads for diagnostics.
- **Local secret boundary:** private keys, raw tunnel configuration, access tokens and credentials must not be sent to APIs/Firebase/chatbot services or included in repository/logs/screenshots.
- **Scope honesty:** label live measurements, cached catalogue data, sample fixtures and unavailable data distinctly.

# 3. System context and model

## 3.1 System boundary
Actors and boundaries shown below describe the requirements baseline, not proof of a deployed backend or live server fleet.

![System context showing the DēGlitch application boundary, user, OS tunnel adapter, authorized VPN endpoint, protected local storage, and conditional identity, control-plane, notification, AI, operations and support interactions.](DeGlitch_v1.5_diagrams/system_context.png){width=85%}

## 3.2 Requirements model and traceability rule
Every permanent requirement has a stable ID, a single testable obligation, an acceptance criterion and a verification method. The requirement attribute register in §4.12 records source/rationale, owner role and component, MoSCoW priority, release applicability, dependencies, linked use cases and tests, and specification/implementation evidence status. Traceability is bidirectional: every in-scope requirement maps to one or more test or justified inspection/analysis items, and every test maps to one or more requirements or is labelled exploratory.

## 3.3 Use-case overview

| Use case | Title | Primary actor | Core Release 1 status |
|---|---|---|---|
| UC-01 | Connect or disconnect using a valid local profile | End user | In scope |
| UC-02 | Import, validate and manage a local profile | End user | In scope |
| UC-03 | Browse and select an endpoint | End user | In scope |
| UC-04 | Generate and review a context-aware recommendation | End user | In scope; rule-based baseline |
| UC-05 | Run on-demand network diagnostics | End user / tester | In scope; supported metrics only |
| UC-06 | Enable or disable Lite Mode | End user | In scope; activity list must be explicit |
| UC-07 | View and clear local connection history | End user | In scope; local history only unless separately approved |
| UC-08 | Recover visible state after network/tunnel interruption | Operating system / tunnel adapter event; End user is the beneficiary | In scope |
| UC-09 | Continue safely when an optional remote service is unavailable | End user | In scope |
| UC-10 | Build, install and validate a product release (release verification procedure; not a product use case) | Release engineer / tester | Project verification procedure; not a user-facing product use case |
| UC-11 | Onboard and configure permissions | New user | In scope |
| UC-12 | Register, authenticate and manage a session | Account holder | In scope only for the approved configured identity path |
| UC-13 | Understand the current network profile | End user | Deferred; not Core Release 1 |
| UC-14 | Configure activity and connection preferences | End user | Deferred; not Core Release 1 |
| UC-15 | Receive and manage predictive preference suggestions | Consenting end user | Deferred; not Core Release 1 |
| UC-16 | Use AI chat for product and network assistance | End user | Deferred; not Core Release 1 |
| UC-17 | Search, filter and favorite endpoints | End user | Deferred; not Core Release 1 |
| UC-18 | Configure language, accessibility and notifications | End user | Language/accessibility in Core Release 1; push delivery deferred |
| UC-19 | Manage consent, export and deletion requests | Authenticated account holder | Deferred; not Core Release 1 |
| UC-20 | Measure Network Boost recommendations | End user | Deferred; not Core Release 1 |
| UC-21 | Maintain the authorized endpoint catalogue | Authorized operations administrator | Deferred; not Core Release 1 |
| UC-22 | Monitor service health, capacity and cost | Operations administrator | Deferred; not Core Release 1 |
| UC-23 | Evaluate, promote and roll back an AI model | AI/model operator | Deferred; not Core Release 1 |
| UC-24 | Request support using redacted diagnostics | End user | Deferred; not Core Release 1 |

UC-13–UC-24 are retained as fully structured deferred use-case records in Chapter 5. Their presence supports scope and traceability; it does not make them Core Release 1 acceptance commitments.

## 3.4 Actors and relationships

- **End user:** controls the Core Release 1 connection, profile, endpoint, recommendation, diagnostics, Lite Mode and local-history workflows. AI assistant and predictive-preference interactions are outside this release.
- **Operating system / tunnel adapter:** exposes authoritative permission and connection lifecycle signals. The application does not infer an active tunnel from UI state alone; the adapter-confirmed state remains authoritative under REQ-FUNC-001.
- **Authorized endpoint / configuration source:** supplies eligible endpoint metadata and authorized profile mappings. The source may be locally configured or remotely supplied; the selected source must be recorded for a release.
- **Identity provider / account service (conditional):** authenticates account holders only when the account path is approved and configured. Server-side services, not client route visibility, enforce authorization for protected operations.
- **Optional endpoint metadata service (conditional):** supplies approved catalogue data when configured; it does not carry VPN user payload traffic.
- **Operations administrator, support agent and AI/model operator (future roles):** participate only in separately approved service-operation, support or model-governance capabilities. They are not Core Release 1 product actors.
- **AI provider / model runtime (deferred):** is not a Core Release 1 dependency. If later enabled, it receives only minimum approved context and never profile secrets, raw tunnel configurations or browsing payloads.
- **Notification service (deferred):** may deliver user-enabled categories only after the notification capability is approved and configured. Critical connection state remains available in the app independently of push delivery.

## 3.5 Requirement traceability model

The traceability matrix is embedded in §10.3 of this SRS and is generated from the requirement register and test catalogue in this same document. It maps each requirement ID to its use-case or release-control scenario and its verification test case(s). The requirement tables and §4.12 are authoritative for shall-statements, acceptance criteria, priority and applicability; §10.2 is authoritative for test procedures and expected results. There is no dependency on an unsubmitted external matrix for understanding the baseline. A companion machine-readable matrix may be maintained for engineering convenience, but it must be generated from this SRS and must not override it.

# 4. Requirements baseline
The v1.4 source tables contain 63 distinct permanent requirement IDs, including REQ-I18N-001. All 63 are retained in v1.5. Eighteen additional IDs are introduced where a separate, independently testable behavior needs its own acceptance criterion. The resulting 81 IDs comprise 72 product requirements and 9 project/release-control requirements, which are kept separate below. Priority, applicability, source/rationale, dependencies, owner/component and verification coverage are recorded in this chapter. Proposed numeric targets awaiting approval are visible and cannot be treated as approved release criteria.
**Count reconciliation note (Group C E-04 / Team D Finding 22):** The reviewers correctly identified an inconsistency between the requirement count statements and the companion matrix. Recounting the v1.4 requirement rows confirms 63 distinct legacy IDs, including REQ-I18N-001. Version 1.5 retains all 63 identifiers and adds 18 separately identified behaviors where independent acceptance criteria improve atomicity. The resulting 81 unique IDs are counted in the Chapter 4 requirement tables and repeated in the §4.12 register and §10.3 traceability matrix.


## 4.1 External interfaces


| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-INT-001 — Read permitted OS network indicators | The system shall obtain only OS-exposed network-state indicators required by approved features. | Permission denied or field unavailable is represented as unavailable; no value is fabricated. | Test | Must | Core Release 1 |
| REQ-INT-002 — Use supported VPN/tunnel interface | The system shall interact with a selected authorized tunnel implementation through supported platform interfaces. | Connection requests and resulting states are recorded by the adapter contract on each claimed platform. | Integration test | Must | Core Release 1 |
| REQ-INT-003 — Persist local profile/history safely | When a tunnel profile is imported or stored, the system shall keep private key and raw tunnel configuration material only in OS-protected or equivalently approved secure storage; ordinary app storage shall contain only non-secret metadata and a protected-storage reference. Local history, when enabled, shall be stored separately from tunnel secrets. | The profile remains usable after an app restart through the protected-storage reference; inspection confirms no key or raw profile is present in ordinary app storage, Firestore, logs, backups or exports. History behavior is tested separately from secret storage. | Test + inspection | Must | Core Release 1 |
| REQ-INT-004 — Define optional remote interfaces | Any endpoint directory, diagnostics service, or ML service shall have a documented interface before integration. | No undocumented remote dependency is required for local core workflows; selected interface has schema and error behavior. | Inspection + integration test | Won't | Deferred / conditional |


## 4.2 Functional requirements


| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-FUNC-001 — Display confirmed connection state | The system shall display the connection state reported by the underlying implementation. | Each supplied state is mapped correctly; unavailable remains unknown, and Connected is never guessed. | Test + demonstration | Must | Core Release 1 |
| REQ-FUNC-002 — Start and stop connection | On a platform marked Approved for tunnel lifecycle in §2.3, the system shall allow the user to request connect and disconnect through the selected authorized tunnel adapter. | On every platform marked Approved, connect/disconnect requests reach the documented adapter; the interface shows Connected only after adapter confirmation. On Not qualified or unsupported platforms, controls are unavailable and no support claim is made. | Platform integration test | Must | Core Release 1; platform-qualified only |
| REQ-FUNC-003 — Report connection failures | When a connection request fails, the system shall display the reported failure category (permission denied, missing/invalid profile, endpoint unavailable, adapter rejected, or tunnel failure) and one available next action; it shall not display Connected. | Each supported failure category displays its cause and an applicable next action; no failure path displays Connected. | Test | Must | Core Release 1 |
| REQ-FUNC-004 — Browse and select a configured endpoint | The system shall display endpoint entries from the release-authorized local or remote source and allow selection only when an entry has a valid authorized profile mapping. | A valid mapped entry can be selected; an entry without a mapping, a disabled entry or an unavailable source cannot be used to initiate a connection. | Functional test | Must | Core Release 1 |
| REQ-FUNC-005 — Read available network context | The system shall read supported network indicators needed for status or recommendations, subject to OS permissions. | Denied permission and unsupported values are marked unavailable; source and time are retained where useful. | Test | Must | Core Release 1 |
| REQ-FUNC-006 — Produce a recommendation when evidence is sufficient | The system shall produce a connection recommendation only when every mandatory field in the approved, versioned recommendation-input schema is present, within its defined freshness limit and associated with an eligible endpoint; otherwise, it shall return an explicit insufficient-data or no-eligible-candidate result. | For a fixed schema version, input fixture and eligible-candidate set, the result is reproducible and includes supported reason codes; a missing mandatory field, stale required field or empty eligible-candidate set returns the corresponding explicit insufficiency/no-candidate status. | Scenario test | Must | Core Release 1 |
| REQ-FUNC-007 — Keep recommendations under user control | The system shall present recommendations as suggestions unless a separately specified automatic action is enabled. | With automatic action disabled, recommendation display alone never initiates a connection or settings change. | Test | Must | Core Release 1 |
| REQ-FUNC-008 — Enable or disable Lite Mode | The system shall provide one user-controlled Lite Mode setting that applies the separately identified activity controls REQ-LITE-001, REQ-LITE-002 and REQ-LITE-003. | The mode state is displayed and persisted; each child activity changes only as stated in its own requirement; the active tunnel and security functions remain unaffected. | Functional test | Should | Core Release 1 |
| REQ-FUNC-009 — Run diagnostics on demand | The system shall allow a user to start on-demand diagnostics using measurements supported by the implementation. | Each result includes units where applicable and source/time; unsupported metrics are explicitly unavailable. | Test + demonstration | Should | Core Release 1 |
| REQ-FUNC-010 — Manage local tunnel profiles | The system shall let users import, validate, inspect non-secret metadata for, select, replace and remove local tunnel connection profiles. | Valid profile import and selection succeed; malformed profiles are rejected; removing or replacing a profile does not expose secret content or silently delete a separate history record. | Functional and security test | Must | Core Release 1 |
| REQ-FUNC-011 — View and clear local connection history | When local history is enabled, the system shall let the user view approved session-summary fields and clear one or all local history records. | History is not written when disabled; when enabled, only approved non-secret fields appear; after a successful clear, the selected records are absent from the local history view and deletion outcome is reported truthfully. | Functional and privacy test | Should | Core Release 1; optional local feature |
| REQ-LITE-001 — Pause scheduled catalogue refresh in Lite Mode | When Lite Mode is on, the system shall pause scheduled endpoint-catalogue refresh while preserving user-initiated refresh. | Scheduled refresh does not run during Lite Mode; a user-requested refresh remains available and its source/freshness is displayed. | Functional test | Should | Core Release 1 |
| REQ-LITE-002 — Defer non-essential background synchronization | When Lite Mode is on, the system shall defer background synchronization not required for authentication, security, configuration integrity or adapter connection state. | Non-essential jobs are deferred; security, connection-state and user-requested tasks continue; deferred work resumes according to the configured policy when Lite Mode is disabled. | Functional and controlled measurement | Should | Core Release 1 |
| REQ-LITE-003 — Reduce non-essential interface animation | When Lite Mode is on, the system shall reduce non-essential interface animation without removing information or controls. | The defined non-essential transitions are reduced or disabled; critical state changes and accessibility behavior remain available. | UI inspection and functional test | Should | Core Release 1 |


## 4.3 Quality, security, reliability, availability and observability requirements


| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-PERF-001 — Bound recommendation response time | On a platform approved for Core Release 1 recommendations, the system shall return a rule-based recommendation or an explicit insufficient-data result within a proposed target of 2.0 seconds at the 95th percentile, measured from accepted user request to rendered result under the reference workload in D-09. | The measurement uses at least 30 valid runs on the same named device/OS/build and fixed input/candidate fixtures; the report records raw values, median, p95, failures and conditions. The 2.0-second target remains Proposed until Product Owner and Engineering Owner approval in D-09; no pass is recorded before approval. | Controlled measurement | Must | Core Release 1; D-09 target approval required |
| REQ-SEC-001 — Protect secrets | The system shall store private keys, raw tunnel profiles, access tokens and credentials only in OS-protected or equivalently approved secret storage, and shall not embed or transmit them through source, ordinary application storage, Firebase/Firestore, APIs, analytics, chat, support exports, screenshots or logs. | Storage and data-flow inspection confirms secret material is accessible only to the connection component through the protected mechanism and is absent from ordinary app storage, remote stores, repository history, logs, backups and exports; suspected exposure is rotated and documented. | Security test + inspection | Must | Core Release 1 |
| REQ-SEC-002 — Use authorized tunnel configuration | The system shall use only endpoints and tunnel configurations supplied by an authorized source or explicitly configured for testing. | Configuration provenance is recorded; malformed or unauthorized configurations are rejected or flagged before use. | Inspection + test | Must | Core Release 1 |
| REQ-SEC-003 — Minimize diagnostic data | The system shall not collect or store browsing content for network diagnostics unless separately reviewed and approved. | Diagnostic payloads and stored records contain no browsing content, packet payloads or raw profile secrets. | Inspection + test | Must | Core Release 1 |
| REQ-REL-001 — Bound connection-state update delay | When the platform/tunnel adapter reports network loss, tunnel stop or tunnel failure, the system shall update the visible connection state within a proposed target of 2.0 seconds at the 95th percentile and shall not continue to display Connected without current adapter confirmation. | At least 30 injected events per supported event class are measured from adapter event receipt to rendered state update on each claimed platform. The report records event class, raw times and p95. The 2.0-second target remains Proposed until approval in D-09; a request or timeout alone is not confirmation. | Platform integration and resilience test | Must | Core Release 1; D-09 target approval required |
| REQ-AVAIL-001 — Handle optional service outage | If an optional endpoint metadata or diagnostic service fails, the system shall mark only dependent functions unavailable, identify the affected service category, and keep available local functions usable. | In an injected outage, the dependent remote view shows an explicit unavailable state; local profile management, connection state, settings and local history remain accessible unless they independently require the failed service. | Resilience test | Should | Core Release 1 |
| REQ-OBS-001 — Provide privacy-aware diagnostic evidence | The system shall record diagnostic event type, timestamp, app version/build, platform/OS, adapter-reported state, operation outcome and non-secret error category when those fields are available; it shall exclude private keys, raw profiles, access tokens, browsing content and packet payloads. | Inspection confirms the specified non-secret event fields are present when available and prohibited secret/payload fields are absent. | Inspection + test | Must | Core Release 1; whenever diagnostic data is collected |


## 4.4 Platform permission requirement

This subsection contains the product-facing requirement governing platform permission behavior. Build, installation, licensing, documentation, platform declarations, lifecycle validation and baseline change controls are separately classified in §4.13 as project/release controls. UC-10 is therefore a release-verification procedure and not a product use case.


| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-COMP-002 — Follow platform permission rules | The application shall request and use network/VPN permissions according to each selected platform’s documented mechanisms. | Permission flows are documented and tested per platform claimed as supported. | Inspection + test | Must | Core Release 1 release-control gate |


## 4.5 Model evaluation and ML release control

REQ-ML-001 is retained as a project/release-control requirement in §4.13 rather than an end-user product requirement. Any model-backed product capability remains conditional and is specified separately in §4.11; no trained model is assumed to be active in Core Release 1.


## 4.6 Identity, onboarding and account lifecycle requirements

| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-AUTH-001 — Register an account | When the account service is approved and enabled, the system shall submit registration details to the selected identity provider over its authenticated transport and shall establish no session until the provider confirms success. | Valid registration produces a provider-confirmed account outcome; invalid input or provider failure produces safe feedback without disclosing whether a particular account exists. | Identity-provider integration test | Could | Conditional; only after D-02 approval |
| REQ-AUTH-002 — Enforce session expiry and reauthentication | When the account service is enabled, the system shall invalidate an expired or revoked session, block protected access and require reauthentication before protected operations resume. | An expired or revoked test session cannot read or mutate protected data; the client clears or invalidates session material and returns to an unauthenticated state. | Security and integration test | Could | Conditional; only after D-02 approval |
| REQ-AUTH-003 — Enforce server-side authorization | Any enabled control-plane service shall enforce identity, ownership and role authorization for each protected administrative or account-data operation; client-side route hiding shall not be the sole control. | Direct API tests deny unauthorized reads/writes for wrong roles and foreign object identifiers. | Security test | Won't | Deferred; no privileged control-plane operations in Core Release 1 |
| REQ-AUTH-004 — Sign in to an account | When the account service is approved and enabled, the system shall authenticate a user through the selected identity provider and establish a session only after a successful provider response. | Valid credentials establish the provider-confirmed session; invalid credentials, network failure and provider rejection do not create a local authenticated state or disclose account existence. | Identity-provider integration test | Could | Conditional; only after D-02 approval |
| REQ-AUTH-005 — Sign out of an account | When a user selects Sign out, the system shall terminate the local authenticated session and request provider-side revocation where the provider contract supports it. | Protected views become inaccessible after sign-out; local session material is cleared; revocation outcome is recorded without claiming remote revocation when unsupported or failed. | Security and integration test | Could | Conditional; only after D-02 approval |
| REQ-AUTH-006 — Recover account access | When account recovery is enabled, the system shall invoke the selected identity provider's approved recovery flow and display only the provider-returned status. | Recovery follows the provider contract, rate limits attempts as defined by that provider, and does not disclose whether an account exists. | Identity-provider integration and security test | Could | Conditional; only after D-02 approval |
| REQ-ONB-001 — Explain onboarding and permissions | The system shall explain the purpose of each permission immediately before requesting it and identify the feature that depends on that permission. Optional permissions shall not be requested at first launch unless required to complete the user-selected action. | Every permission request is preceded by a purpose explanation; declining does not block unrelated app screens, and the dependent feature displays the specific permission it needs. | Inspection and usability test | Must | Core Release 1 |

## 4.7 Network profiles and declared preferences

| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-NPROF-001 — Build a network profile from permitted inputs | The system shall assemble a current network profile only from OS-exposed, user-provided or authorized telemetry fields defined in the data contract. | Profile contains source, observation time and availability per field; unauthorized or unsupported values are omitted or unknown. | Test and inspection | Won't | Deferred; not applicable to Core Release 1 |
| REQ-NPROF-002 — Explain profile factors | The system shall label each network-profile factor as measured, cached, inferred or unavailable and provide a plain-language definition and limitation for that factor. | Each displayed factor distinguishes measured, cached, inferred and unavailable data; explanatory text does not claim unsupported cause or certainty. | Scenario and usability test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-PREF-001 — Store declared preferences | The system shall let users select and revise explicitly declared activity and connection priorities. | Changes persist according to the account/local-storage policy and take effect in subsequent recommendations; reset restores documented defaults. | Test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-PREF-002 — Infer activity-based preferences with consent | The system shall generate predictive preference suggestions only from approved, minimized activity signals after explicit opt-in. | Without valid consent or adequate data no inference is produced; each candidate is tied to a method version, reason codes and expiry. | Privacy and scenario test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-PREF-003 — Review inferred preference suggestions | When inference is enabled, the system shall let the user inspect a suggestion and choose accept, edit, reject or defer; an inferred value shall not silently overwrite a declared preference. | Every suggestion shows its source/method version, reason and expiry; rejection prevents the same active suggestion being immediately reapplied; only accepted/edited values influence later recommendations under the user's settings. | Scenario and privacy test | Won't | Deferred; requires D-07 and D-08 approval |
| REQ-PREF-004 — Reset inferred preferences | When preference inference is enabled, the system shall let the user reset accepted inferred preferences to the documented default or remove them from the active preference set. | Reset removes the selected inferred values from subsequent recommendation input; declared preferences remain unchanged; the action and outcome are visible to the user. | Functional and privacy test | Won't | Deferred; requires D-07 and D-08 approval |

## 4.8 AI assistant and personalization requirements

| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-AI-001 — Answer approved product-help questions | If the AI assistant is enabled, the system shall answer product-help questions using a versioned, approved help source and shall identify when no approved answer is available. | A deterministic test suite produces source-backed responses for supported topics and a bounded fallback for out-of-scope topics; no unapproved live network claim is made. | Integration and scenario test | Won't | Deferred; no AI assistant in Core Release 1 |
| REQ-AI-002 — Distinguish evidence and uncertainty in AI responses | If the AI assistant is enabled, each response shall distinguish source-backed facts, supplied live measurements, cached observations, inference and unavailable information. | Prompt tests for missing, stale and unsupported data produce an explicit limitation or request for new data; the response does not fabricate a metric or claim live access. | Safety evaluation | Won't | Deferred; no AI assistant in Core Release 1 |
| REQ-AI-003 — Require confirmation before AI-proposed actions | If the AI assistant can propose a consequential application action, the system shall require a separate explicit user confirmation before invoking the validated application service. | Chat output alone causes no adapter or settings side effect; an action occurs only after a distinct confirmation and normal validation. | Security and integration test | Won't | Deferred; no AI assistant in Core Release 1 |
| REQ-AI-004 — Use the selected locale for AI responses | If the AI assistant is enabled, it shall respond in the selected release locale when the approved language capability is available; otherwise it shall disclose the fallback language. | Test suite verifies selected locale or an explicit fallback label; critical errors are not silently returned in an unannounced different language. | Localization test | Won't | Deferred; no AI assistant in Core Release 1 |
| REQ-AI-005 — Protect conversation records | If chat history is stored, the system shall isolate conversation records by account/user and enforce the approved retention and deletion policy. | Two-user tests prevent cross-account reads; lifecycle tests demonstrate configured access, retention and deletion; secrets and raw tunnel profiles are absent from provider payloads. | Privacy and security test | Won't | Deferred; no AI conversation storage in Core Release 1 |

## 4.9 Endpoint discovery and network optimization requirements

| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-ENDPT-001 — Browse and select authorized endpoints | The system shall display endpoint entries from the release-authorized local or remote source and allow the user to select an entry only when it has a valid authorized profile mapping. | Eligible entries are displayed with their source and availability state; an entry without a valid mapping, a disabled entry or an unavailable source cannot be selected for connection. | Functional test | Must | Core Release 1 |
| REQ-ENDPT-002 — Show endpoint provenance and freshness | The system shall identify the source, observation time or cache age, and availability state of each endpoint metadata or health field; if a field is unavailable, the interface shall display “Unavailable” rather than infer a value. | Test fixtures, cached values, stale values and unknown states have distinct labels; stale or fixture values are never presented as live. | Test and inspection | Must | Core Release 1 |
| REQ-ENDPT-003 — Search, filter and favorite endpoints | When advanced endpoint discovery is enabled, the system shall allow users to search and filter eligible endpoint entries and add or remove favorites. | Matching eligible entries are returned; ineligible entries are excluded; favorites can be added, retained and removed; unavailable catalogues display an explicit state. | Functional test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-NETOPT-001 — Measure Network Boost outcomes | When a Network Boost experiment is separately approved, the system shall compare paired baseline and post-action measurements for the same device model, OS/build, tunnel protocol, profile, endpoint or documented endpoint pair, access-network type, test location where permissible, workload and measurement window. | The report records action, consent/approval, all matched conditions, metric source/units, at least 30 paired samples as a proposed minimum, exclusions, median and p95 where meaningful, and the pre-approved success rule. D-14 must approve the sample protocol and minimum meaningful improvement before a result is labelled successful; otherwise the result is descriptive only. | Controlled paired measurement | Won't | Deferred; requires D-14 approval and separately approved action |

## 4.10 Notifications, localization, accessibility and privacy requirements

| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-NOTIF-001 — Manage notification categories | If notification delivery is enabled, the system shall let the user enable or disable each supported notification category independently. | Disabled categories produce no notification; category preferences persist and remain editable; in-app connection state remains available. | Functional test | Won't | Deferred; no push notifications in Core Release 1 |
| REQ-NOTIF-002 — Deduplicate notification events | If push delivery is enabled, the service shall deduplicate events that share the same immutable event identifier within the event-validity window defined in the deployment contract. | Replaying an event identifier within the defined window produces at most one user notification; the configured window is present in the approved service contract before the feature is enabled. | Resilience and integration test | Won't | Deferred; no push notifications in Core Release 1 |
| REQ-NOTIF-003 — Respect operating-system notification permission | If push notifications are enabled, the application shall request OS notification permission only after explaining the purpose and shall respect a denied or revoked permission. | No push is sent while permission is denied/revoked; denial does not block in-app connection state or unrelated workflows; the user can review permission status. | Platform integration test | Won't | Deferred; no push notifications in Core Release 1 |
| REQ-NOTIF-004 — Suppress stale connection notifications | If push notifications are enabled, the service shall suppress an expired or superseded connection event and shall not present it as the current connection state. | A delayed event beyond the approved event-validity window is suppressed or marked historical; current in-app adapter state remains authoritative. | Resilience and integration test | Won't | Deferred; no push notifications in Core Release 1 |
| REQ-I18N-001 — Select a release-approved interface locale | The application shall offer only locales marked eligible in the release locale matrix and shall apply the selected locale to application-owned critical workflows. | A locale is offered only when translation review and the criteria in §4.10 are complete for the named release; UI text and critical error messages follow the selected locale. | Localization test | Must | Core Release 1 |
| REQ-I18N-002 — Persist and restore the selected locale | The system shall persist the user's selected locale in the approved local preference store and restore it on the next application launch. | Select each candidate locale, close/restart the app, and confirm that the selected locale is restored; a corrupt/missing preference falls back to the documented default. | Localization and persistence test | Must | Core Release 1 |
| REQ-I18N-003 — Provide translation and framework-string fallback | The system shall resolve untranslated application strings and platform/framework-generated strings using the declared fallback policy; Krio shall use reviewed custom application translations and an explicit framework-string fallback where built-in translations are unavailable. | Each release locale has a recorded fallback; Krio application-owned strings are reviewed and framework labels are either custom-localized or visibly fall back to the declared language; no critical message is silently blank or mixed without disclosure. | Localization test and inspection | Must | Core Release 1 |
| REQ-UX-001 — Provide an accessibility settings entry point | The application shall expose the accessibility preferences supported by the selected platform and identify any platform-dependent limitations. | Users can locate the accessibility controls; each child accessibility requirement has its own independent acceptance test. | Inspection and usability test | Must | Core Release 1 |
| REQ-UX-002 — Support text scaling and accessible control identification | The system shall support the platform's documented text-scaling behavior and expose accessible names and required visual contrast for critical controls and state labels. | At the platform's supported maximum text scale, critical labels and controls remain visible and operable without clipping that hides information. Interactive controls expose non-empty accessible names. Contrast is at least 4.5:1 for normal text and 3:1 for large text and essential non-text controls, using the WCAG 2.2 AA contrast criteria. | Accessibility inspection and test | Must | Core Release 1 |
| REQ-UX-003 — Support screen-reader and keyboard navigation | On platforms that provide these facilities, the application shall expose screen-reader names/roles and keyboard navigation for critical workflows. | On each claimed platform, a tester completes onboarding, connect/disconnect, profile selection and settings using the platform screen reader and keyboard-only navigation where available. Every interactive control is reachable, announced with a non-empty name and role, follows the defined reading/focus order, and introduces no keyboard trap. | Accessibility test | Must | Core Release 1; platform-qualified |
| REQ-UX-004 — Respect reduced-motion settings | The application shall suppress or reduce non-essential animation when the operating-system reduced-motion preference is enabled. | The same critical workflow is exercised with reduced motion on and off; non-essential motion is suppressed/reduced and no critical information depends on animation alone. | Accessibility test | Must | Core Release 1; platform-qualified |
| REQ-PRIV-001 — Provide an account data-rights request workflow | When an account-backed data store is enabled, the system shall accept an authorized export or deletion request and show its accurate pending, completed or failed status. | A request is associated with the authenticated account and a traceable request identifier; status is not marked completed until the operation-specific criteria in REQ-PRIV-003 or REQ-PRIV-004 are met. | Integration and inspection | Won't | Deferred; requires D-02 and D-12 approval |
| REQ-PRIV-002 — Record granular consent and withdrawal | The system shall record user consent by purpose and policy version for optional activity inference, remote AI context, chat storage and diagnostic sharing. | Disabled or withdrawn purpose prevents subsequent processing for that purpose, subject only to documented legal/security retention exceptions. | Privacy test and inspection | Won't | Deferred; not applicable to Core Release 1 |
| REQ-PRIV-003 — Export account-linked data | When account-linked data is stored, an authenticated account holder shall be able to request an export of the categories listed in the approved data inventory. | The export includes all in-scope account-linked categories, identifies unavailable/retained categories, uses a protected delivery channel and records completion or failure by store. | Privacy and integration test | Won't | Deferred; requires D-02 and D-12 approval |
| REQ-PRIV-004 — Delete account-linked data | When account-linked data is stored, an authenticated account holder shall be able to request deletion across the stores listed in the approved data inventory, subject to explicitly declared legal/security retention exceptions. | The request tracks each store and provider; completion is not shown until all required stores report the defined deletion/expiry outcome or an exception is explicitly disclosed. | Privacy and integration test | Won't | Deferred; requires D-02 and D-12 approval |

### Release locale matrix

The following languages are intended product locales, not a claim that all are currently complete or release-approved. Settings > Language is the authoritative location for selection and persistence; onboarding may link to this same control but does not create a second locale store. The release owner records translation review, persistence and framework-string fallback for the exact build. A locale is selectable in a release only when its status is Approved for that release.

| Locale | Intended language | Release status | Fallback / verification rule |
|---|---|---|---|
| en | English | Candidate — verification pending | Default reference locale; verify all critical strings. |
| zh | Chinese | Candidate — verification pending | Fall back to English for untranslated critical strings; verify platform framework strings. |
| es | Spanish | Candidate — verification pending | Fall back to English for untranslated critical strings; verify text expansion. |
| fr | French | Candidate — verification pending | Fall back to English for untranslated critical strings; verify text expansion. |
| ru | Russian | Candidate — verification pending | Fall back to English for untranslated critical strings; verify text expansion and plural forms. |
| kri | Krio | Candidate — translation and framework review pending | Language selection is in Settings > Language, with an onboarding shortcut to the same setting. The application supplies custom Krio strings; framework-generated Material/Cupertino/Widgets strings use the declared fallback when a reviewed Krio equivalent is not supplied. |

## 4.11 Control-plane, operations and model-governance requirements

| ID / title | Shall statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-API-001 — Provide a secure versioned API | Any production control-plane API shall use versioned HTTPS interfaces with authenticated service/user context, defined schemas, error codes and compatibility policy. | Contract tests cover valid/invalid requests, authentication, version negotiation and safe error payloads. | API contract and integration test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-API-002 — Validate and protect API requests | The control plane shall validate input, enforce object-level authorization, rate-limit abuse-prone operations and apply centralized secret management. | Tests cover malformed/oversized payloads, unauthorized object IDs, throttling and secret absence from logs. | Security test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-OPS-001 — Maintain authorized endpoint metadata | Authorized administrators shall be able to create, update, disable and inspect endpoint catalogue records with provenance and configuration version references. | Every mutation is validated, authorized, auditable and reflected in the catalogue only after the configured approval/publish step. | Integration test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-OPS-002 — Monitor operational health | The production service shall collect approved service-health and resource metrics and generate alerts for agreed service thresholds. | Alert tests exercise healthy, unhealthy and unknown states; telemetry omits tunnel secrets and browsing content. | Operational test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-OPS-003 — Enforce cost and traffic safeguards | The system operations process shall monitor provider billing/transfer quotas and issue threshold alerts and approved protective actions. | Configured 50/75/90 percent or explicitly approved thresholds trigger test alerts; safeguards do not silently affect active user sessions without policy. | Operational test and inspection | Won't | Deferred; not applicable to Core Release 1 |
| REQ-ML-002 — Govern model versions and rollback | If a trained model is enabled, the system shall record model version, dataset/evaluation reference, approval, monitored metrics and rollback target. | A candidate cannot be promoted without passing the declared gate; an injected regression triggers rollback or disables the model per policy. | Analysis, integration and operational test | Won't | Deferred; not applicable to Core Release 1 |
| REQ-PERF-003 — Measure AI assistant latency | Under a documented platform, prompt class, provider/model and workload, the system shall measure assistant response latency against an approved service objective. | Report includes sample count, percentile, timeout/error rates and model/provider; objective is approved before pass/fail. | Measurement | Won't | Deferred; not applicable to Core Release 1 |
| REQ-AVAIL-002 — Bound retries and isolate failing dependencies | For every remote integration enabled in a release, the system shall apply a service-specific request timeout, maximum attempt count, retry backoff schedule and circuit-breaker recovery interval recorded in the approved interface contract. No integration shall use unbounded retries. | Before enablement, the contract contains numeric timeout, maximum attempts, retry intervals and circuit-open duration. Fault-injection verifies those exact values, confirms that attempts stop at the limit, and demonstrates recovery after the circuit interval. If D-15 is unresolved, the affected optional integration remains disabled. | Resilience test and contract inspection | Must | Core Release 1 |
| REQ-DATA-001 — Apply data lifecycle rules across stores | Every retained data category shall have an owner, purpose, location, access policy, retention period and deletion/expiry rule. | A data inventory covers local storage, cloud stores, logs, AI provider requests, backups and exports; deletion exceptions are explicit. | Inspection and privacy test | Won't | Deferred; not applicable to Core Release 1 |

## 4.12 Requirement attribute, allocation and lifecycle register

The register below is the single SRS source for requirement rationale/source, owner role, component, MoSCoW priority, applicability, dependencies, use-case/test allocation and specification status. Priority is a release-planning value only; applicability independently states whether the requirement belongs to Core Release 1, is conditional or is deferred. **Won't** means not committed to Core Release 1. It does not mean the product idea is permanently rejected.

All requirements in this revised SRS are **Specified**. That status describes documentation only; it does not assert that code exists, a feature is implemented or a test has passed. Implementation status and evidence are deliberately recorded after system completion.

| Requirement | Component / accountable owner | Source / rationale | Priority | Release applicability | Dependencies | Use cases | Test cases | Specification status |
|---|---|---|---|---|---|---|---|---|
| REQ-AI-001 — Answer approved product-help questions | Assistant orchestration / provider adapter; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no AI assistant in Core Release 1 | D-06 AI provider/context approval; approved help-content source; REQ-AI-002 grounding/uncertainty behavior. | UC-16 | TC-42 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AI-002 — Distinguish evidence and uncertainty in AI responses | Grounding/safety layer; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no AI assistant in Core Release 1 | REQ-AI-001; D-06 approved provider and grounding-source policy. | UC-16 | TC-38, TC-43 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AI-003 — Require confirmation before AI-proposed actions | Application action coordinator; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no AI assistant in Core Release 1 | REQ-FUNC-007; D-06; approved action catalogue and explicit user-confirmation contract. | UC-16 | TC-44 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AI-004 — Use the selected locale for AI responses | Localization / assistant layer; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no AI assistant in Core Release 1 | REQ-I18N-001, REQ-I18N-002 and REQ-I18N-003; D-06 AI provider approval. | UC-16 | TC-45 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AI-005 — Protect conversation records | Conversation data service; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no AI conversation storage in Core Release 1 | REQ-PRIV-002 and REQ-DATA-001; D-05, D-06 and D-12 data lifecycle/provider decisions. | UC-16 | TC-46 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-API-001 — Provide a secure versioned API | Control-plane API gateway; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; not applicable to Core Release 1 | D-03; approved control-plane API contract. | UC-12, UC-16, UC-21 | TC-55 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-API-002 — Validate and protect API requests | API validation / security controls; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; not applicable to Core Release 1 | REQ-API-001, REQ-AUTH-003; server-side authorization. | UC-12, UC-16, UC-19, UC-21 | TC-35, TC-56 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AUTH-001 — Register an account | Identity provider / account service; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. Specific need: Allows a user to establish an account session only after the approved identity provider confirms authentication. | Could | Conditional; only after D-02 approval | D-02 identity provider selection, account model and registration contract. | UC-12 | TC-33 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AUTH-002 — Enforce session expiry and reauthentication | Session manager / identity provider; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. Specific need: Protects account data by expiring, revoking and clearing session state when required. | Could | Conditional; only after D-02 approval | REQ-AUTH-004, REQ-AUTH-005; provider session policy. | UC-12, UC-19 | TC-34 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AUTH-003 — Enforce server-side authorization | API authorization middleware; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. Specific need: Prevents users from accessing remote resources or records they do not own or have permission to use. | Won't | Deferred; no privileged control-plane operations in Core Release 1 | REQ-API-001, REQ-API-002; server role/ownership matrix. | UC-12, UC-19, UC-21 | TC-35 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AUTH-004 — Sign in to an account | Sign in to an account; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Could | Conditional; only after D-02 approval | D-02 identity provider selection and sign-in contract. | UC-12 | TC-65 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AUTH-005 — Sign out of an account | Sign out of an account; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Could | Conditional; only after D-02 approval | D-02 identity provider revocation/logout contract. | UC-12 | TC-66 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AUTH-006 — Recover account access | Recover account access; Service/security engineering owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Could | Conditional; only after D-02 approval | D-02 identity provider recovery/rate-limit contract. | UC-12 | TC-67 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AVAIL-001 — Handle optional service outage | Optional service adapter / UI; Quality/reliability engineering owner | DēGlitch Core Release 1 resilience objective. Rationale: Keeps local user workflows available when an optional remote dependency fails. | Should | Core Release 1 | REQ-INT-004; identify dependent versus local-only functions. | UC-03, UC-05, UC-09, UC-17 | TC-10, TC-18, TC-25 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-AVAIL-002 — Bound retries and isolate failing dependencies | Remote dependency adapters; Quality/reliability engineering owner | Core DēGlitch user need: Prevents a failed optional dependency from creating retry storms or blocking unrelated local functions. | Must | Core Release 1 | Selected remote adapter, where used; D-15 approved service-specific timeout/retry profile. | UC-09, UC-16, UC-22 | TC-62 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-BUILD-001 — Document reproducible builds | Build/release documentation; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Allows another engineer to reproduce the build without access to committed secrets. | Must | Core Release 1 release-control gate | D-01 named build platform/toolchain; versioned source revision and dependency manifest. | UC-10 | TC-28 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-CM-001 — Control baseline changes | Configuration management; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Release quality and reproducibility. | Must | Core Release 1 release-control gate | Stable requirement/use-case/test IDs; approved change request and versioned baseline record. | UC-10, UC-21, UC-23 | TC-31 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-COMP-001 — Record dependency licenses | Build/release engineering; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Ensures release dependencies and licenses are reviewed before distribution. | Must | Core Release 1 release-control gate | Versioned dependency manifest; license metadata and release compliance review. | UC-10 | TC-29 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-COMP-002 — Follow platform permission rules | Platform adapters; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Ensures platform permissions and adapter constraints are known before claiming platform support. | Must | Core Release 1 release-control gate | D-01 platform selection; platform-specific permission and tunnel API contract. | UC-10 | TC-03, TC-29 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-DATA-001 — Apply data lifecycle rules across stores | Data governance / retention services; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; not applicable to Core Release 1 | D-05/D-12; approved inventory, owners, locations, retention and deletion controls. | UC-14, UC-15, UC-16, UC-19, UC-22, UC-24 | TC-46, TC-53, TC-63, TC-76, TC-77 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-ENDPT-001 — Browse and select authorized endpoints | Endpoint directory / client store; Client/network engineering owner | Core DēGlitch user need: Allows users to inspect and select an authorized endpoint for a valid tunnel profile. | Must | Core Release 1 | REQ-FUNC-004, REQ-SEC-002; authorized source and profile mapping. | UC-03, UC-17 | TC-09, TC-11 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-ENDPT-002 — Show endpoint provenance and freshness | Endpoint metadata / client cache; Client/network engineering owner | Core DēGlitch user need: Lets users distinguish current, cached, stale, fixture and unavailable endpoint information. | Must | Core Release 1 | REQ-ENDPT-001; approved source/freshness metadata contract. | UC-03, UC-17 | TC-48 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-ENDPT-003 — Search, filter and favorite endpoints | Endpoint directory / client store; Client/network engineering owner | Approved future product capability; improves discovery of larger endpoint catalogues but is not required for the initial browse/select workflow. | Won't | Deferred; not applicable to Core Release 1 | REQ-ENDPT-001; advanced catalogue/index and local preference storage. | UC-17 | TC-47 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-001 — Display confirmed connection state | Connection coordinator / UI; Client/network engineering owner | DēGlitch Core Release 1 safety and truthful-state objective. Rationale: Prevents a stale or assumed Connected state from misleading the user. | Must | Core Release 1 | REQ-INT-002; authoritative adapter state. | UC-01, UC-08 | TC-01, TC-23 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-002 — Start and stop connection | UI / connection coordinator; Client/network engineering owner | DēGlitch Core Release 1 connectivity objective. Rationale: Gives the user a controlled way to request tunnel start and stop through the qualified platform adapter. | Must | Core Release 1; platform-qualified only | REQ-INT-002, REQ-INT-003, REQ-SEC-002; platform qualification D-01. | UC-01 | TC-02 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-003 — Report connection failures | Connection coordinator / UI; Client/network engineering owner | DēGlitch Core Release 1 failure-transparency objective. Rationale: Gives the user a concrete failure cause and next action without reporting false success. | Must | Core Release 1 | REQ-FUNC-002; adapter error categories and safe UI guidance. | UC-01, UC-08 | TC-03, TC-04 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-004 — Browse and select a configured endpoint | Endpoint catalogue / server UI; Client/network engineering owner | DēGlitch Core Release 1 endpoint-selection objective. Rationale: Lets users inspect configured destinations and select only an authorized profile mapping. | Must | Core Release 1 | REQ-SEC-002; authorized endpoint source/profile mapping. | UC-03, UC-17 | TC-09 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-005 — Read available network context | Context collector; Client/network engineering owner | DēGlitch Core Release 1 recommendation/diagnostics objective. Rationale: Uses only permitted OS-exposed context and identifies unavailable measurements. | Must | Core Release 1 | REQ-INT-001; OS permission and supported context fields. | UC-04, UC-13, UC-20 | TC-12 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-006 — Produce a recommendation when evidence is sufficient | Recommendation service; Client/network engineering owner | DēGlitch Core Release 1 recommendation objective. Rationale: Produces a useful suggestion only when the required inputs and eligible endpoint evidence exist. | Must | Core Release 1 | REQ-FUNC-005, REQ-FUNC-004, REQ-ENDPT-002; D-13 input schema approval. | UC-04, UC-14, UC-20 | TC-12, TC-13 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-007 — Keep recommendations under user control | Recommendation UI / coordinator; Client/network engineering owner | DēGlitch user-control principle. Rationale: Prevents a recommendation from silently changing the active tunnel or OS network settings. | Must | Core Release 1 | REQ-FUNC-006; user confirmation and recommendation UI. | UC-04, UC-14, UC-20 | TC-14 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-008 — Enable or disable Lite Mode | Settings / scheduler; Client/network engineering owner | DēGlitch Lite Mode product objective. Rationale: Reduces defined non-essential activity without disabling connection security or truthful state. | Should | Core Release 1 | REQ-LITE-001 to REQ-LITE-003; local preference storage. | UC-06 | TC-19 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-009 — Run diagnostics on demand | Diagnostics service / UI; Client/network engineering owner | DēGlitch Core Release 1 diagnostics objective. Rationale: Lets users inspect supported measurements while clearly identifying missing or unsupported values. | Should | Core Release 1 | REQ-INT-001; supported diagnostic methods and permission policy. | UC-05, UC-09 | TC-16 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-010 — Manage local tunnel profiles | Local storage / profile manager; Client/network engineering owner | DēGlitch Core Release 1 profile-management objective and security constraint. Rationale: Lets users manage local tunnel profiles without exposing secret material. | Must | Core Release 1 | REQ-INT-003, REQ-SEC-001, REQ-SEC-002. | UC-02 | TC-07 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-FUNC-011 — View and clear local connection history | View and clear local connection history; Client/network engineering owner | DēGlitch local-history product decision. Rationale: Gives users optional visibility and control over local session summaries without requiring remote history storage. | Should | Core Release 1; optional local feature | REQ-INT-003, REQ-SEC-003; explicit history enablement. | UC-07 | TC-21, TC-22 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-I18N-001 — Select a release-approved interface locale | Localization framework; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. Specific need: Makes critical user workflows available in the locales approved for a release. | Must | Core Release 1 | Release locale matrix and reviewed translations. | UC-11, UC-18 | TC-45, TC-51 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-I18N-002 — Persist and restore the selected locale | Persist and restore the selected locale; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. | Must | Core Release 1 | REQ-I18N-001; approved preference store. | UC-11, UC-18 | TC-69 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-I18N-003 — Provide translation and framework-string fallback | Provide translation and framework-string fallback; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. | Must | Core Release 1 | REQ-I18N-001; custom Krio strings and framework fallback resources. | UC-11, UC-18 | TC-70 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-INST-001 — Document test installation | Build/release documentation; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Allows another engineer to reproduce installation from documented prerequisites. | Must | Core Release 1 release-control gate | REQ-POC-001 release verification workflow; D-01 approved platform/device matrix. | UC-10 | TC-28 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-INT-001 — Read permitted OS network indicators | Network/context adapter; Client/network engineering owner | Platform integration constraint. Rationale: Limits network context to fields actually exposed by the selected operating system and its permissions. | Must | Core Release 1 | D-01; OS-exposed network fields and permission matrix. | UC-05, UC-08, UC-13 | TC-01 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-INT-002 — Use supported VPN/tunnel interface | Platform tunnel adapter; Client/network engineering owner | Platform/tunnel integration constraint. Rationale: Keeps tunnel operations and lifecycle state within the selected supported adapter contract. | Must | Core Release 1 | D-01; supported platform tunnel API and authorized tunnel implementation. | UC-01, UC-08 | TC-01 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-INT-003 — Persist local profile/history safely | Local persistence / secure storage; Client/network engineering owner | Security/privacy constraint. Rationale: Keeps private keys and raw tunnel configuration within OS-protected or equivalently approved secure storage. | Must | Core Release 1 | D-01; protected-storage capability on each approved platform. | UC-01, UC-02, UC-06, UC-07 | TC-06, TC-21 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-INT-004 — Define optional remote interfaces | Optional service adapter; Client/network engineering owner | Core Release 1 integration boundary. Rationale: Defines how optional metadata may be retrieved without making local connection functions depend on a remote service. | Won't | Deferred / conditional | D-03/D-04; an approved optional service and interface contract. | UC-03, UC-09, UC-17 | TC-10 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-LITE-001 — Pause scheduled catalogue refresh in Lite Mode | Pause scheduled catalogue refresh in Lite Mode; Client/network engineering owner | DēGlitch Lite Mode product decision. Rationale: Reduces scheduled background catalogue activity while preserving user-requested refresh. | Should | Core Release 1 | REQ-FUNC-008; catalogue refresh scheduler. | UC-06 | TC-78 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-LITE-002 — Defer non-essential background synchronization | Defer non-essential background synchronization; Client/network engineering owner | DēGlitch Lite Mode product decision. Rationale: Defers non-essential synchronization but preserves security, configuration integrity and connection-state work. | Should | Core Release 1 | REQ-FUNC-008; background-job classification. | UC-06 | TC-79 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-LITE-003 — Reduce non-essential interface animation | Reduce non-essential interface animation; Client/network engineering owner | DēGlitch Lite Mode product decision and accessibility constraint. Rationale: Reduces decorative motion without hiding controls or critical state. | Should | Core Release 1 | REQ-FUNC-008; UI motion inventory and OS setting. | UC-06 | TC-80 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-MAINT-001 — Maintain versioned documentation and evidence | Repository / documentation; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Keeps requirement changes and dependent verification evidence traceable across revisions. | Must | Core Release 1 release-control gate | REQ-CM-001; versioned SRS, test catalogue and evidence-record format. | UC-10 | TC-31 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-ML-001 — Specify ML before including it | Conditional recommendation/model component; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | D-08; product-owner, engineering and model-evaluation threshold approval. | UC-04, UC-15, UC-23 | TC-15 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-ML-002 — Govern model versions and rollback | Model registry / release pipeline; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | REQ-ML-001, D-08; model registry and rollback target. | UC-15, UC-23 | TC-60 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NETOPT-001 — Measure Network Boost outcomes | Optimization coordinator / diagnostics; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; requires D-14 approval and separately approved action | D-14; approved action, comparison conditions, sample size and meaningful-delta threshold. | UC-20 | TC-49 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NOTIF-001 — Manage notification categories | Notification preferences / messaging; Client UI/accessibility owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no push notifications in Core Release 1 | REQ-NOTIF-003; approved notification categories. | UC-18 | TC-50 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NOTIF-002 — Deduplicate notification events | Notification delivery / idempotency; Client UI/accessibility owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no push notifications in Core Release 1 | REQ-NOTIF-003; event ID and validity-window contract. | UC-18 | TC-64 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NOTIF-003 — Respect operating-system notification permission | Respect operating-system notification permission; Client UI/accessibility owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no push notifications in Core Release 1 | D-03; OS notification permission contract and approved provider. | UC-18 | TC-74 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NOTIF-004 — Suppress stale connection notifications | Suppress stale connection notifications; Client UI/accessibility owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; no push notifications in Core Release 1 | REQ-NOTIF-002; event expiry/supersession rule. | UC-18 | TC-75 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NPROF-001 — Build a network profile from permitted inputs | Network context service; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | REQ-INT-001 and REQ-FUNC-005; D-13 approved input schema, provenance and freshness policy. | UC-13 | TC-37 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-NPROF-002 — Explain profile factors | Network profile explainer; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | REQ-NPROF-001; approved explanation/reason-code vocabulary; D-13 input schema. | UC-13 | TC-38 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-OBS-001 — Provide privacy-aware diagnostic evidence | Logging / diagnostics; Quality/reliability engineering owner | Security/privacy and diagnostics constraint. Rationale: Provides enough evidence to diagnose a problem while excluding secrets, payloads and unnecessary identifiers. | Must | Core Release 1; whenever diagnostic data is collected | REQ-SEC-001, REQ-SEC-003; allowlisted event fields. | UC-02, UC-05, UC-06, UC-07, UC-08, UC-09, UC-13, UC-21, UC-22, UC-24 | TC-08, TC-17, TC-24 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-ONB-001 — Explain onboarding and permissions | Onboarding / permission UX; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. Specific need: Explains product functions and permission purposes before the user grants or declines access. | Must | Core Release 1 | REQ-I18N-001; platform permission descriptions. | UC-11, UC-18 | TC-36 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-OPS-001 — Maintain authorized endpoint metadata | Endpoint administration service; Service/security engineering owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | REQ-API-001, REQ-API-002; approved admin roles and catalogue source. | UC-21 | TC-57 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-OPS-002 — Monitor operational health | Monitoring / alerting; Service/security engineering owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | D-10/D-11; production topology, metrics, thresholds and alert owner. | UC-22, UC-23 | TC-58 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-OPS-003 — Enforce cost and traffic safeguards | Billing / traffic monitors; Service/security engineering owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | D-10; approved provider billing/transfer telemetry and protective policy. | UC-22 | TC-59 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PERF-001 — Bound recommendation response time | Recommendation service; Quality/reliability engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Establishes a repeatable basis for assessing recommendation responsiveness. | Must | Core Release 1; D-09 target approval required | REQ-FUNC-006; D-09 target approval and reference workload. | UC-04, UC-20 | TC-32 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PERF-002 — Measure Lite Mode resource effects | Scheduler / diagnostics; Quality/reliability engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Measures resource effects of Lite Mode without promising unverified savings. | Should | Core Release 1 release-control activity | REQ-FUNC-008; matched test environment and measurement instrumentation. | UC-06 | TC-20 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PERF-003 — Measure AI assistant latency | Assistant provider adapter / telemetry; Quality/reliability engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Release quality and reproducibility. | Won't | Deferred; not applicable to Core Release 1 | REQ-AI-001, D-06; approved provider/model and objective. | UC-16 | TC-61 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-POC-001 — Validate end-to-end connection lifecycle | Platform tunnel adapter / QA; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Ensures unresolved technical feasibility is explicitly tested before a release claim is made. | Must | Core Release 1 release-control gate | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-003 and REQ-INT-002; D-01 platform/tunnel qualification. | UC-10 | TC-27 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PORT-001 — Declare verified platforms accurately | Release documentation / QA; Release engineering owner | Project/release acceptance objective recorded in the DēGlitch SRS and course/project delivery requirements. Specific need: Makes platform support claims traceable to a named device, operating-system version and test build. | Must | Core Release 1 release-control gate | D-01; §2.3 platform qualification matrix; named device/OS/build verification evidence. | UC-10 | TC-30 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PREF-001 — Store declared preferences | Preference service / local store; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | Approved preference schema and local persistence policy; REQ-FUNC-006 recommendation input boundary. | UC-14, UC-15 | TC-39 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PREF-002 — Infer activity-based preferences with consent | Inference service / consent policy; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; not applicable to Core Release 1 | REQ-PRIV-002; D-07 signal/consent policy; D-08 evaluation and fallback gate. | UC-15 | TC-40 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PREF-003 — Review inferred preference suggestions | Preference controls / data lifecycle; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; requires D-07 and D-08 approval | REQ-PREF-002, REQ-PRIV-002; inference consent and method version. | UC-15 | TC-41 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PREF-004 — Reset inferred preferences | Reset inferred preferences; Recommendation/AI owner | Approved product-roadmap concept retained for future traceability; not a Core Release 1 commitment unless applicability is changed. | Won't | Deferred; requires D-07 and D-08 approval | REQ-PREF-003; reset defaults and data lifecycle. | UC-15 | TC-68 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PRIV-001 — Provide an account data-rights request workflow | Privacy centre / data lifecycle service; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; requires D-02 and D-12 approval | REQ-AUTH-001/004; approved data inventory and rights-request workflow. | UC-19 | TC-53, TC-76, TC-77 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PRIV-002 — Record granular consent and withdrawal | Consent policy and telemetry gates; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; not applicable to Core Release 1 | D-05, D-06, D-07 and D-12; approved purposes, consent versions and data lifecycle inventory. | UC-11, UC-15, UC-16, UC-19, UC-24 | TC-41, TC-54 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PRIV-003 — Export account-linked data | Export account-linked data; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; requires D-02 and D-12 approval | REQ-PRIV-001, REQ-DATA-001; D-12 export scope and protected delivery. | UC-19 | TC-76 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-PRIV-004 — Delete account-linked data | Delete account-linked data; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. | Won't | Deferred; requires D-02 and D-12 approval | REQ-PRIV-001, REQ-DATA-001; D-12 deletion/backup/retention coverage. | UC-19 | TC-77 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-REL-001 — Bound connection-state update delay | Connection coordinator / adapter; Quality/reliability engineering owner | DēGlitch truthful-state and reliability objective. Rationale: Limits how long the interface may show a stale connection state after an authoritative adapter event. | Must | Core Release 1; D-09 target approval required | REQ-FUNC-001, REQ-INT-002; D-01 platform event contract and D-09 target approval. | UC-01, UC-08 | TC-05, TC-23 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-SEC-001 — Protect secrets | All components / repository; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. Specific need: Protects credentials, tokens and tunnel secrets from disclosure. | Must | Core Release 1 | REQ-INT-003 protected-storage boundary; D-01 platform secure-storage qualification. | UC-01, UC-02, UC-07, UC-09, UC-10, UC-24 | TC-06, TC-08, TC-26 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-SEC-002 — Use authorized tunnel configuration | Profile manager / tunnel adapter; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. Specific need: Prevents unauthorized access to or export of tunnel profile secrets. | Must | Core Release 1 | REQ-FUNC-002 and REQ-INT-002; D-01 authorized tunnel/profile contract. | UC-01, UC-02, UC-03, UC-10, UC-17 | TC-02, TC-04, TC-07, TC-11 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-SEC-003 — Minimize diagnostic data | Diagnostics / logging; Security/privacy owner | Security/privacy and least-privilege constraint recorded in the project requirements; no external customer interview is asserted. Specific need: Prevents diagnostic output from exposing credentials, payloads or sensitive profile material. | Must | Core Release 1 | REQ-OBS-001; approved diagnostic field schema and redaction policy; D-05/D-06 where remote processing is proposed. | UC-04, UC-05, UC-07, UC-24 | TC-17 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-UX-001 — Provide an accessibility settings entry point | Presentation/accessibility layer; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. Specific need: Makes critical workflows usable with supported accessibility preferences and assistive technology. | Must | Core Release 1 | Selected platform accessibility APIs; REQ-UX-002, REQ-UX-003 and REQ-UX-004; D-01 platform qualification. | UC-11, UC-18 | TC-52 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-UX-002 — Support text scaling and accessible control identification | Support text scaling and accessible control identification; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. | Must | Core Release 1 | REQ-UX-001; approved accessibility criterion and platform text scaling. | UC-11, UC-18 | TC-71 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-UX-003 — Support screen-reader and keyboard navigation | Support screen-reader and keyboard navigation; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. | Must | Core Release 1; platform-qualified | REQ-UX-001; platform assistive technology and keyboard APIs. | UC-11, UC-18 | TC-72 | Specified; implementation and test execution not assessed in this SRS. |
| REQ-UX-004 — Respect reduced-motion settings | Respect reduced-motion settings; Client UI/accessibility owner | Product usability and accessibility objective recorded in the DēGlitch project scope. | Must | Core Release 1; platform-qualified | REQ-UX-001; OS reduced-motion preference. | UC-11, UC-18 | TC-73 | Specified; implementation and test execution not assessed in this SRS. |

**Requirement count:** 81 distinct requirement IDs (63 retained from v1.4 plus 18 new IDs). **Test count:** 80 unique test cases (TC-01–TC-80). These counts are generated from the tables in this document and are rechecked during the final source preflight.

## 4.13 Project and release-control requirements (not product behavior)

The following stable IDs describe engineering, documentation, measurement or release-acceptance controls. They are retained for traceability and release governance, but they are not counted as end-user product functionality. Their completion is assessed through the named release evidence and does not imply that a feature is implemented.

| ID / title | Control statement | Acceptance criterion | Verification | Priority | Applicability |
|---|---|---|---|---|---|
| REQ-PERF-002 — Measure Lite Mode resource effects | The release-verification process shall compare CPU, memory, application network traffic and battery impact, where the platform exposes a reliable measure, with Lite Mode enabled and disabled under matched conditions. | The report records device/OS/build, workload, network conditions, measurement tool, sample count, central statistic, observed values and unavailable metrics. This is a measurement deliverable, not a guaranteed percentage-saving claim. | Controlled measurement and inspection | Should | Core Release 1 release-control activity |
| REQ-COMP-001 — Record dependency licenses | Before a third-party library or protocol implementation is included in a release build, the project shall record its name, version, source and license. | Dependency inventory covers direct/transitive release dependencies as required by selected tooling. | Inspection | Must | Core Release 1 release-control gate |
| REQ-INST-001 — Document test installation | The project shall document supported platform(s), prerequisites, setup and installation steps before formal testing. | A reviewer can follow the steps in a clean supported environment using a test device/emulator. | Demonstration + inspection | Must | Core Release 1 release-control gate |
| REQ-BUILD-001 — Document reproducible builds | The project shall document build procedures and required non-secret configuration for each submitted test build. | Instructions specify toolchain and setup without committing secrets; an independent repeat build is recorded. | Inspection + repeat build | Must | Core Release 1 release-control gate |
| REQ-MAINT-001 — Maintain versioned documentation and evidence | The project shall maintain requirements, implementation documentation and verification evidence under version control. | Stable IDs, status/evidence entries and revision history are present; changes are traceable. | Inspection | Must | Core Release 1 release-control gate |
| REQ-POC-001 — Validate end-to-end connection lifecycle | The product shall validate the authorized connection lifecycle and failure handling on every platform claimed for release. | Repeatable tests verify connect, adapter-confirmed state, disconnect, permission denial and tunnel/endpoint failure for each platform in the release matrix. | Demonstration + test | Must | Core Release 1 release-control gate |
| REQ-PORT-001 — Declare verified platforms accurately | The project shall identify platforms supported by each submitted build and shall not claim cross-platform VPN support without platform-specific verification. | Release/test report names verified device/OS combinations and clearly separates untested targets. | Inspection + test | Must | Core Release 1 release-control gate |
| REQ-CM-001 — Control baseline changes | Changes to the SRS baseline shall record affected requirement IDs, reason, impacts on dependent requirements/tests and review status. | Change appears in revision history, traceability and verification tables; IDs are not silently reused. | Inspection | Must | Core Release 1 release-control gate |
| REQ-ML-001 — Specify ML before including it | If ML is included in an implementation increment, the project shall document task, features, outputs, baseline comparator, dataset, metrics and acceptance threshold before performance claims. | Reviewed model specification exists before evaluation; dataset governance and threshold are explicit. | Inspection + analysis | Won't | Deferred; not applicable to Core Release 1 |

# 5. Use-case specifications and flow diagrams
Each product use-case specification uses the same order: goal, primary actor, supporting actors where applicable, preconditions, trigger, related requirements, release status, main success flow, alternate/failure flows and postconditions. The flow image is an overview, not a substitute for the numbered steps and exception rules. UC-10 is separately identified as a release-verification procedure rather than a product use case.

## UC-01 — Connect or disconnect using a valid local profile

**Goal:** Request a connection or disconnection and display only the state confirmed by the platform/tunnel adapter.  
**Primary actor:** End user  
**Preconditions:** Supported test platform and adapter are configured; an authorized, validated local profile is available for connecting.  
**Trigger:** User taps Connect or Disconnect.  
**Related requirements:** REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-003, REQ-INT-002, REQ-INT-003, REQ-SEC-001, REQ-SEC-002, REQ-REL-001  
**Release status:** Core Release 1.

![UC-01 flow diagram](DeGlitch_v1.5_diagrams/UC-01_flow.png){width=70%}

**Main success flow**

1. The UI reads the current state from the adapter and displays the reported value.
2. The user chooses Connect or Disconnect.
3. For Connect, the application confirms that a valid local profile reference exists.
4. If required, the app invokes the documented OS permission/consent flow.
5. The coordinator sends the requested action to the platform adapter.
6. The UI shows a transitional state only when reported by the adapter.
7. The adapter emits state changes; the coordinator maps them to the UI.
8. The UI shows Connected only after explicit adapter confirmation; optional counters are shown only if exposed.
9. If history is enabled, a minimal session summary is stored locally without secrets or browsing content.

**Alternate and failure flows**

- **4a — Permission denied (branches from step 4):** Do not report Connected; show explanation and allow retry after the user changes permission.
- **3a — Missing/invalid profile (branches from step 3):** Reject before invoking the adapter and guide the user to import/select a valid local profile.
- **5a — Adapter, endpoint or tunnel failure (branches from step 5):** Display Error or the actual adapter state with safe guidance; never present a false success.
- **8a — Measurement unavailable (branches from step 8):** Show the connection state if known, but label unsupported metrics unavailable rather than use fixtures as live values.
- **7a — Network loss/tunnel stops (branches from step 7):** Update state when the adapter reports loss; do not leave stale Connected visible.
- **9a — History disabled (branches from step 9):** Complete connection workflow without writing a session-history record.

**Postconditions:** Connection state matches adapter-confirmed state; failed actions do not create false success; any history is minimal and local.

## UC-02 — Import, validate and manage a local profile

**Goal:** Add or change a local profile safely before it is used for connection.  
**Primary actor:** End user  
**Preconditions:** User has a profile file or an already configured local profile; a supported local storage path is available.  
**Trigger:** User chooses Import Profile, Select Profile, Replace or Remove.  
**Related requirements:** REQ-INT-003, REQ-FUNC-010, REQ-SEC-001, REQ-SEC-002, REQ-OBS-001
**Release status:** Core Release 1.

![UC-02 flow diagram](DeGlitch_v1.5_diagrams/UC-02_flow.png){width=70%}

**Main success flow**

1. User opens profile management and selects an operation.
2. For import/replace, the app validates file type, structure and required fields without exposing secret contents.
3. The app reports validation findings in safe, actionable language.
4. If valid, the profile is stored only in the approved local/protected storage boundary.
5. The app assigns or preserves a non-secret display label and updates the active profile reference.
6. The UI confirms the operation and records no profile secret in logs.

**Alternate and failure flows**

- **2a — Unsupported/malformed file (branches from step 2):** Reject the file, preserve the previously valid profile, and explain the issue.
- **4a — Storage/permission failure (branches from step 4):** Do not claim success; preserve existing data and report that the profile could not be stored.
- **1a — Remove active profile (branches from step 1):** Warn if connected; require disconnection or confirmed safe handling before removing the profile reference.
- **2b — Duplicate import (branches from step 2):** Avoid duplicate/stale entries or explain the chosen replacement behavior.
- **6a — Secret-bearing diagnostic/export request (branches from step 6):** Redact content; do not export raw profile or private key.

**Postconditions:** Valid selected profile remains local and usable; invalid input is not activated; secrets are not exposed.

## UC-03 — Browse and select an endpoint

**Goal:** Review configured endpoint entries and select one for a later connection or recommendation.  
**Primary actor:** End user  
**Preconditions:** An authorized endpoint source or local profile catalogue is configured; unavailable data can be represented honestly.  
**Trigger:** User opens Servers/Server Recommendation.  
**Related requirements:** REQ-FUNC-004, REQ-INT-004, REQ-AVAIL-001, REQ-SEC-002, REQ-ENDPT-001, REQ-ENDPT-002
**Release status:** Core Release 1.

![UC-03 flow diagram](DeGlitch_v1.5_diagrams/UC-03_flow.png){width=70%}

**Main success flow**

1. The app requests endpoint metadata from the configured source (or reads approved local entries).
2. The app distinguishes configured metadata from live health/performance telemetry.
3. The UI displays eligible endpoints and labels missing/stale metrics.
4. The user inspects the endpoint metadata, source, freshness and availability fields required by REQ-ENDPT-001 and REQ-ENDPT-002; advanced search, filters and favorites remain deferred under REQ-ENDPT-003.
5. The user selects an endpoint.
6. The app validates that the selection maps to an authorized profile/configuration.
7. The app saves the selected non-secret reference and confirms the selection.

**Alternate and failure flows**

- **1a — Empty endpoint list (branches from step 1):** Show an explicit empty state and do not create a selectable placeholder endpoint.
- **1b — Source unavailable (branches from step 1):** Show cached/local entries only if their source/freshness is identified; otherwise explain unavailability.
- **6a — Endpoint not authorized or profile mapping missing (branches from step 6):** Block selection for connection use and explain how to configure a valid profile.
- **2a — Metrics missing (branches from step 2):** Show unavailable, never fabricate health, latency or load.

**Postconditions:** A valid non-secret endpoint/profile reference is selected, or selection remains unchanged with a clear error.

## UC-04 — Generate and review a context-aware recommendation

**Goal:** Obtain an explainable endpoint suggestion based on available approved measurements and user priorities.  
**Primary actor:** End user  
**Preconditions:** Recommendation baseline is enabled; endpoint candidates and permitted input measurements may be available. Custom ML is not assumed.  
**Trigger:** User opens recommendations or requests a new recommendation.  
**Related requirements:** REQ-FUNC-005, REQ-FUNC-006, REQ-FUNC-007, REQ-PERF-001, REQ-ML-001 (conditional), REQ-SEC-003  
**Release status:** Core Release 1.

![UC-04 flow diagram](DeGlitch_v1.5_diagrams/UC-04_flow.png){width=70%}

**Main success flow**

1. The context collector requests only approved OS/endpoint indicators.
2. The collector labels each field with source, timestamp and availability.
3. The recommendation service validates every mandatory field in the approved recommendation-input schema, each field’s freshness and candidate eligibility.
4. A versioned rule-based baseline ranks eligible endpoints only when every mandatory field in the approved recommendation-input schema is present and within its defined freshness limit.
5. The service returns ranked IDs, supported reason codes and method version, or an explicit insufficient-data/no-candidate status.
6. The UI explains the main supported factors and presents the suggestion.
7. The user accepts, ignores or declines the suggestion; no connection change occurs solely because it was displayed.

**Alternate and failure flows**

- **1a — Permission denied or inputs missing (branches from step 1):** Return insufficient-data and explain which inputs are unavailable.
- **3a — No eligible candidates (branches from step 3):** Return no_available_candidate and do not fabricate a recommendation.
- **2a — Conflicting/stale measurements (branches from step 2):** Exclude or flag them using documented freshness rules; do not treat them as current live metrics.
- **4a — ML not approved/configured (branches from step 4):** Use the approved rule-based baseline or report unavailable; do not imply a trained model is running.
- **7a — User declines (branches from step 7):** Record no selection/accepted action; do not switch endpoints.

**Postconditions:** The user receives a supported suggestion or a truthful insufficiency result; no unapproved automatic network action occurs.

## UC-05 — Run on-demand network diagnostics

**Goal:** Measure available connectivity indicators on demand and explain results and limitations.  
**Primary actor:** End user / tester  
**Preconditions:** Diagnostics screen is available; implemented probes or platform metrics are defined.  
**Trigger:** User taps Run Diagnostics.  
**Related requirements:** REQ-FUNC-009, REQ-INT-001, REQ-SEC-003, REQ-OBS-001, REQ-AVAIL-001  
**Release status:** Core Release 1.

![UC-05 flow diagram](DeGlitch_v1.5_diagrams/UC-05_flow.png){width=70%}

**Main success flow**

1. The user starts a diagnostic run.
2. The app identifies the checks supported by this build/platform.
3. Each supported check runs and records timestamp, method, duration and result.
4. The service normalizes results and units; unsupported or failed checks remain unavailable/failed rather than fabricated.
5. The UI displays completed results and explains limitations.
6. Logs/evidence omit browsing content, private keys and raw tunnel profile material.

**Alternate and failure flows**

- **2a — Permission unavailable (branches from step 2):** Skip affected checks and mark them unavailable with reason.
- **3a — Network unavailable (branches from step 3):** Show failed/unreachable checks and preserve the result as a failed diagnostic, not a successful run.
- **3b — Probe timeout (branches from step 3):** Record timeout with duration and allow a retry.
- **2b — Remote diagnostics service unavailable (branches from step 2):** Continue local checks where possible; report optional-service failure.
- **4a — No reliable metric (branches from step 4):** Do not show sample numbers as real measurements.

**Postconditions:** A timestamped diagnostic result is displayed; only approved minimal evidence is retained.

## UC-06 — Enable or disable Lite Mode

**Goal:** Control explicitly defined non-essential background work on constrained devices or networks.  
**Primary actor:** End user  
**Preconditions:** Lite Mode behavior is documented for the current build; specific activities and settings are identified.  
**Trigger:** User toggles Lite Mode in Settings or a dedicated UI.  
**Related requirements:** REQ-FUNC-008, REQ-LITE-001, REQ-LITE-002, REQ-LITE-003, REQ-PERF-002, REQ-INT-003, REQ-OBS-001  
**Release status:** Core Release 1.

![UC-06 flow diagram](DeGlitch_v1.5_diagrams/UC-06_flow.png){width=70%}

**Main success flow**

1. The user opens Lite Mode controls.
2. The UI explains the exact behavior changed by the current implementation.
3. The user enables or disables Lite Mode.
4. The app persists the preference locally when persistence is enabled.
5. The scheduler/components apply the documented changes.
6. The UI reflects active mode; any claimed resource improvement is deferred until measurement evidence exists.

**Alternate and failure flows**

- **4a — Persistence failure (branches from step 4):** Apply only if safely possible for the current session and show that the preference was not saved.
- **5a — Activity not supported on platform (branches from step 5):** Mark that activity unsupported; do not imply universal control.
- **6a — User requests savings metric (branches from step 6):** Show measured result only when controlled measurements exist; otherwise state not yet measured.

**Postconditions:** Lite Mode state is clear and any active behavior matches the documented activity list.

## UC-07 — View and clear local connection history

**Goal:** Review or delete optional local session summaries while retaining privacy boundaries.  
**Primary actor:** End user  
**Preconditions:** History feature is included and explicitly enabled; fields, local location and retention/deletion behavior are defined.  
**Trigger:** User opens History, selects a record or chooses Clear History.  
**Related requirements:** REQ-FUNC-011, REQ-INT-003, REQ-SEC-001, REQ-SEC-003, REQ-OBS-001  
**Release status:** Core Release 1.

![UC-07 flow diagram](DeGlitch_v1.5_diagrams/UC-07_flow.png){width=70%}

**Main success flow**

1. The app checks whether history is enabled.
2. If enabled, the app reads local session summaries.
3. The UI displays only approved metadata such as start/end, duration, endpoint label and counters when available.
4. The user selects an entry or requests clearing the history.
5. The app confirms destructive bulk deletion when required by the UI design.
6. The app deletes the chosen records and verifies the view reflects deletion.

**Alternate and failure flows**

- **1a — History disabled (branches from step 1):** Show a clear disabled/empty state; do not silently create records.
- **2a — Storage read failure (branches from step 2):** Show a safe error and keep data unchanged.
- **6a — Deletion failure (branches from step 6):** Report incomplete deletion, do not claim success, and preserve diagnostic evidence without sensitive values.
- **4a — Cloud sync requested (branches from step 4):** Treat cloud sync as out of baseline; require separate approved requirement, opt-in and retention/deletion design.

**Postconditions:** Only locally stored, approved history is displayed or deleted; no browsing content or profile secret is included.

## UC-08 — Recover visible state after network/tunnel interruption

**Goal:** Make the interface reflect network loss or tunnel failure instead of showing a stale connection.  
**Primary actor:** Operating system / tunnel adapter event; End user is the beneficiary  
**Preconditions:** The adapter can report network/tunnel state changes; app is running or resuming.  
**Trigger:** OS/adapter reports network loss, tunnel stop, error or a state refresh on app resume.  
**Related requirements:** REQ-FUNC-001, REQ-FUNC-003, REQ-REL-001, REQ-INT-001, REQ-INT-002, REQ-OBS-001  
**Release status:** Core Release 1.

![UC-08 flow diagram](DeGlitch_v1.5_diagrams/UC-08_flow.png){width=70%}

**Main success flow**

1. The adapter emits a loss/error/state event or the app requests a state refresh.
2. The coordinator validates the event and timestamp/source.
3. The UI updates to the adapter-reported Disconnected/Error/Unknown state.
4. The UI explains the interruption without leaking secrets.
5. If retry/reconnect is offered, it remains user-confirmed unless a separately approved automatic action exists.
6. The application records the non-secret interruption fields specified by REQ-OBS-001 when diagnostic event recording is enabled.

**Alternate and failure flows**

- **1a — Event missing/out of order (branches from step 1):** Refresh authoritative adapter state and avoid retaining a stale Connected state without confirmation.
- **1b — Adapter unavailable (branches from step 1):** Show unknown/unavailable state and explain that current tunnel status cannot be confirmed.
- **5a — Automatic retry not in scope (branches from step 5):** Do not silently reconnect; provide manual recovery action where supported.

**Postconditions:** Visible state does not falsely indicate an active connection; any recovery action remains within approved scope.

## UC-09 — Continue safely when an optional remote service is unavailable

**Goal:** Use unrelated local functions and receive a clear explanation when an optional endpoint/diagnostics service fails.  
**Primary actor:** End user  
**Preconditions:** A build may have an optional remote endpoint directory or service; local features exist independently where supported.  
**Trigger:** Service timeout, unavailable response or offline condition occurs.  
**Related requirements:** REQ-INT-004, REQ-AVAIL-001, REQ-AVAIL-002, REQ-FUNC-009, REQ-SEC-001, REQ-OBS-001
**Release status:** Core Release 1.

![UC-09 flow diagram](DeGlitch_v1.5_diagrams/UC-09_flow.png){width=70%}

**Main success flow**

1. The client calls the optional service only if configured for this build.
2. The service adapter detects timeout/error/unreachable response.
3. The adapter returns a normalized unavailable/error result.
4. The UI explains which remote capability is unavailable and avoids exposing stack traces/secrets.
5. The app continues to provide local settings and diagnostics that do not require the unavailable service; a function that depends on that service is disabled and labelled unavailable.
6. The app retries only under a documented policy and avoids uncontrolled retry loops.

**Alternate and failure flows**

- **5a — No local fallback exists (branches from step 5):** Disable the affected function with a clear explanation, rather than displaying placeholder data as live.
- **2a — Cached data exists (branches from step 2):** Use only if explicitly permitted and label source/freshness/expiry.
- **1a — Authentication/API not configured (branches from step 1):** Treat as a configuration failure, not an endpoint outage; do not invent successful service results.

**Postconditions:** Local settings and functions that do not depend on the failed service remain usable; dependent remote features are disabled and labelled unavailable.

## UC-10 — Build, install and validate a product release (release verification procedure; not a product use case)

**Goal:** Validate a reproducible product build, platform-specific connection lifecycle, failure handling and release evidence.  
**Primary actor:** Release engineer / tester  
**Preconditions:** Source and dependencies are available; secrets are supplied securely outside version control; authorized test profile/endpoint and a supported device/emulator are available.  
**Trigger:** Release engineer follows the versioned build, install and release-verification procedure.  
**Related requirements:** REQ-POC-001, REQ-INST-001, REQ-BUILD-001, REQ-COMP-001, REQ-COMP-002, REQ-PORT-001, REQ-SEC-001, REQ-SEC-002, REQ-MAINT-001, REQ-CM-001
**Release status:** Project/release verification procedure; not an end-user product use case.

![UC-10 release verification workflow](DeGlitch_v1.5_diagrams/UC-10_flow.png){width=70%}

**Workflow note:** This procedure is verified through the release checklist in Chapter 10. It is not represented as an end-user product use-case diagram.

**Main success flow**

1. Tester checks out the documented revision and reads prerequisites.
2. Tester verifies toolchain and dependency/license inventory.
3. Tester supplies non-secret configuration and secrets through approved local means.
4. Tester builds and installs the application on the named platform/device.
5. Tester exercises connect, confirmed state and disconnect using an authorized profile.
6. Tester triggers at least one documented failure (such as permission denial or endpoint failure).
7. Tester records build/version, platform/device, inputs, expected/actual outcome and evidence.
8. Tester documents limitations and labels untested platforms as unverified.

**Alternate and failure flows**

- **4a — Build fails (branches from step 4):** Record exact toolchain/error details; do not mark the release verification as passed.
- **5a — Unauthorized or missing profile (branches from step 5):** Stop before initiating a tunnel and record the blocker without sharing secrets.
- **5b — Platform interface unsupported (branches from step 5):** Record as a feasibility limitation and restrict the platform support claim.
- **2a — Dependency license unclear (branches from step 2):** Do not include the dependency in a release baseline until reviewed.

**Postconditions:** A reproducible evidence record supports pass/fail/blocked status for one named platform only.

## UC-11 — Onboard and configure permissions

**Goal:** The user launches DēGlitch for the first time or resets onboarding.  
**Primary actor:** New user  
**Supporting actors:** Operating system permission service; localization resources.  
**Preconditions:** The app is installed and has not recorded completion for the current onboarding version, or the user explicitly restarts onboarding. No optional processing is enabled by default.  
**Trigger:** First launch, reinstall, or user requests onboarding again.  
**Related requirements:** REQ-ONB-001, REQ-I18N-001, REQ-I18N-002, REQ-I18N-003, REQ-UX-001, REQ-UX-002, REQ-UX-003, REQ-UX-004, REQ-PRIV-002
**Release status:** Core Release 1.

![](DeGlitch_v1.5_diagrams/UC-11_flow.png){width=70%}

**Main success flow**
1. The app introduces the Core Release 1 connectivity controls, local profile handling, endpoint selection, rule-based recommendations, supported diagnostics and Lite Mode; deferred AI and inferred-preference features are not presented as available.
2. The user may open the authoritative Settings > Language control through an onboarding shortcut and reviews the relevant privacy and permission explanations.
3. The app requests a sensitive OS permission only when the user initiates the dependent feature and the selected platform requires it; the purpose is explained immediately before the system prompt.
4. The user chooses optional features and consent settings; defaults for optional data processing are off.
5. The app saves onboarding completion and opens the dashboard. The chosen locale is persisted and restored under REQ-I18N-002.

**Alternate and failure flows**
- **3a — Permission declined (branches from step 3):** The app records the permission as denied for the current OS state, explains which dependent feature is unavailable, and continues without repeatedly prompting in the same flow.
- **2a — Locale incomplete (branches from step 2):** The app applies the declared fallback locale to untranslated critical strings and does not claim the incomplete locale is fully supported.
- **1a — Onboarding interrupted (branches from the current incomplete step):** On next launch, the app resumes from the last completed non-sensitive step and does not duplicate consent records.

**Postconditions:**
The app stores only the onboarding and preference state required for the stated purposes.

## UC-12 — Register, authenticate and manage a session

**Goal:** The user chooses registration, sign-in, recovery, session reauthentication or sign-out.  
**Primary actor:** Account holder  
**Supporting actors:** Selected identity provider; approved account service; server-side authorization service; localization resources.  
**Preconditions:** D-02 has approved and configured the identity provider and account contract. Registration, sign-in and recovery begin without an authenticated session; sign-out and protected session-management paths require a provider-issued session. If D-02 is unresolved, this use case remains unavailable and the client must not create a local-only authenticated state.  
**Trigger:** User starts registration, sign-in, recovery or sign-out, or the provider reports session expiry/revocation.  
**Related requirements:** REQ-AUTH-001, REQ-AUTH-002, REQ-AUTH-003, REQ-AUTH-004, REQ-AUTH-005, REQ-AUTH-006, REQ-API-001, REQ-API-002  
**Release status:** Conditional; only after D-02 approval.

![](DeGlitch_v1.5_diagrams/UC-12_flow.png){width=70%}

**Main success flow**
1. For registration, the client validates required fields and submits a registration request to the selected identity provider over its protected channel.
2. For sign-in, the client submits credentials and establishes a session only after a provider-confirmed success.
3. For protected operations, the client supplies the provider session context and the server enforces identity, object ownership and role.
4. When a session expires or is revoked, the client invalidates local session material and requires reauthentication.
5. When the user signs out, the client ends the local session and requests provider revocation where the provider contract supports it.
6. When the user requests recovery, the client invokes the provider recovery flow and displays only the returned status.

**Alternate and failure flows**
- **2a — Invalid identity response (branches from step 2):** Show a generic authentication failure that does not reveal whether an account exists.
- **1a — Provider unavailable (branches from step 1 or 2):** Show an unavailable state; do not create a local authenticated state.
- **4a — Session expired or revoked (branches from step 4):** Reject protected access, clear or invalidate local session material and require reauthentication.
- **1b — Recovery requested (separate trigger) (branches from step 1):** Start only the configured provider recovery flow; show its returned status without exposing account existence.
- **1c — Sign-out (separate trigger) (branches from step 1):** Revoke the session where supported, clear local session material and return to the unauthenticated screen.

**Postconditions:**
The user is authenticated only after provider confirmation or is returned to an unauthenticated state; session, recovery and authorization outcomes remain distinguishable and server-side privilege checks are authoritative.

## UC-13 — Understand the current network profile

**Goal:** Explain the available network context without presenting inferred or stale values as measurements.  
**Primary actor:** End user.  
**Supporting actors:** Operating system/network information interface; authorized measurement source if enabled.  
**Preconditions:** The platform exposes at least one permitted context field; the field schema and source/freshness rules are approved. If no field is available, the use case may return an explicit unavailable state.  
**Trigger:** The user opens Network Profile or requests a profile explanation.  
**Related requirements:** REQ-INT-001, REQ-FUNC-005, REQ-NPROF-001, REQ-NPROF-002, REQ-OBS-001.  
**Release status:** Deferred; not part of Core Release 1.

![UC-13 deferred flow](DeGlitch_v1.5_diagrams/UC-13_flow.png){width=70%}

**Main success flow**
1. The application reads only permitted OS-exposed or authorized measurements.
2. Each field is tagged with source, observation time, freshness and availability.
3. The profile service generates a summary using the approved field definitions and rules.
4. The interface explains measured, cached, inferred and unavailable fields separately.
5. The user may open a factor explanation or request a refresh.

**Alternate and failure flows**
- **1a — Permission denied or unsupported field (branches from step 1):** The field is shown as unavailable and no value is fabricated.
- **2a — Stale cache (branches from step 2):** The value is labelled with its age and is not described as live.
- **3a — Conflicting observations (branches from step 3):** The summary reports the conflict or uncertainty rather than selecting an unsupported cause.

**Postconditions:** A profile summary is shown with provenance and uncertainty; no network configuration changes automatically.

## UC-14 — Configure activity and connection preferences

**Goal:** Let a user declare activity and connectivity priorities for later recommendations.  
**Primary actor:** End user.  
**Supporting actors:** Local preference store; account service only if approved for synchronization.  
**Preconditions:** A versioned preference schema, allowed values, defaults and storage location have been approved.  
**Trigger:** The user opens or edits Preferences.  
**Related requirements:** REQ-PREF-001, REQ-FUNC-006, REQ-FUNC-007, REQ-DATA-001.  
**Release status:** Deferred; not part of Core Release 1.

![UC-14 deferred flow](DeGlitch_v1.5_diagrams/UC-14_flow.png){width=70%}

**Main success flow**
1. The application presents the approved preference choices and their meaning.
2. The user selects, edits or clears one or more declared preferences.
3. The application validates the values against the schema.
4. The application saves them to the approved local or account store.
5. The recommendation component receives only the approved preference fields.
6. The interface shows the saved values and the documented reset option.

**Alternate and failure flows**
- **3a — Unsupported value (branches from step 3):** The value is rejected and the previously saved value remains unchanged.
- **4a — Persistence failure (branches from step 4):** The interface reports that the change was not saved.
- **1a — No preference selected (branches from step 1):** The approved neutral default is applied and labelled; it is not represented as an inferred preference.

**Postconditions:** Stored preferences represent explicit user choices and do not imply inferred behavior.

## UC-15 — Receive and manage predictive preference suggestions

**Goal:** Let a consenting user review optional preference suggestions and control whether accepted suggestions influence recommendations.  
**Primary actor:** Consenting end user.  
**Supporting actors:** Consent policy; approved inference method or model; local preference store.  
**Preconditions:** D-07 and D-08 are approved; the inference purpose, permitted signals, retention, minimum evidence, method version and fallback are configured; valid purpose-specific consent exists at processing time.  
**Trigger:** The user enables the inference purpose or opens the suggestion view after consent.  
**Related requirements:** REQ-PREF-001, REQ-PREF-002, REQ-PREF-003, REQ-PREF-004, REQ-PRIV-002, REQ-ML-001, REQ-ML-002, REQ-DATA-001.  
**Release status:** Deferred; not part of Core Release 1.

![UC-15 deferred flow](DeGlitch_v1.5_diagrams/UC-15_flow.png){width=70%}

**Main success flow**
1. The application explains permitted activity signals, purpose, retention and withdrawal.
2. The user gives explicit opt-in consent.
3. The inference pipeline rechecks consent, signal validity, freshness and minimum evidence before processing.
4. The system generates a candidate with method version, reason codes and expiry; confidence is shown only if calibrated.
5. The user inspects the explanation and selects accept, edit, reject or defer.
6. Only accepted or edited values are added to the active inferred-preference set.
7. The user may reset inferred preferences separately from declared preferences.

**Alternate and failure flows**
- **2a — Consent missing, expired or withdrawn (branches from step 2):** No inference is run and no new activity signal is collected for this purpose.
- **3a — Inadequate/stale data (branches from step 3):** No suggestion is generated; the reason is shown.
- **5a — Suggestion rejected/deferred (branches from step 5):** It does not silently reappear as an active preference.
- **7a — Reset requested (branches from step 7):** Inferred values are removed from active recommendation inputs; declared preferences remain unchanged.
- **3b — Model/service unavailable (branches from step 3):** A no-suggestion state is returned without presenting an error as an inference result.

**Postconditions:** Consent and preference status are accurate; suggestions remain advisory and reversible.

## UC-16 — Use AI chat for product and network assistance

**Goal:** Let a user ask approved questions about application behavior or supplied network information.  
**Primary actor:** End user.  
**Supporting actors:** Approved help source; AI provider/model runtime; application action coordinator.  
**Preconditions:** D-06 is approved; the provider/runtime, permitted prompt context, retention policy, fallback and cost controls are configured; any required consent is active.  
**Trigger:** The user sends a question or selects an assistant prompt.  
**Related requirements:** REQ-AI-001, REQ-AI-002, REQ-AI-003, REQ-AI-004, REQ-AI-005, REQ-API-001, REQ-API-002, REQ-PERF-003, REQ-AVAIL-002, REQ-PRIV-002, REQ-DATA-001
**Release status:** Deferred; not part of Core Release 1.

![UC-16 deferred flow](DeGlitch_v1.5_diagrams/UC-16_flow.png){width=70%}

**Main success flow**
1. The application confirms that AI assistance is enabled and identifies the request purpose.
2. It assembles only approved context such as help content, supplied profile factors or a current diagnostic result.
3. It excludes tunnel secrets, raw profiles, browsing content and unrelated account data.
4. The assistant retrieves approved knowledge or invokes the selected provider/model.
5. The grounding layer checks source freshness, unavailable inputs, action requests and policy restrictions.
6. The interface displays the answer with source/freshness labels or an explicit limitation.
7. A consequential action is routed through the native application service only after separate confirmation.

**Alternate and failure flows**
- **2a — No current metric supplied (branches from step 2):** The assistant says that it cannot see the metric and may offer the approved diagnostic path.
- **4a — Provider timeout/unavailable (branches from step 4):** Bounded retry/fallback rules apply; the assistant does not fabricate success.
- **5a — No approved source (branches from step 5):** A bounded “no supported answer” result is returned.
- **7a — User does not confirm an action (branches from step 7):** No action is sent to the adapter or settings service.
- **1a — Consent withdrawn (branches from step 1):** New processing for the purpose stops and stored records follow the approved lifecycle.

**Postconditions:** The answer has honest source boundaries; no unauthorized side effect or unsupported live claim occurs.

## UC-17 — Search, filter and favorite endpoints

**Goal:** Let a user find and favorite an eligible endpoint from an approved catalogue.  
**Primary actor:** End user.  
**Supporting actors:** Authorized endpoint catalogue; local favorites store.  
**Preconditions:** An approved catalogue schema and endpoint eligibility policy exist; each selectable endpoint has provenance and any required authorized profile mapping.  
**Trigger:** The user opens the endpoint directory.  
**Related requirements:** REQ-FUNC-004, REQ-INT-004, REQ-ENDPT-001, REQ-ENDPT-002, REQ-ENDPT-003, REQ-AVAIL-001, REQ-SEC-002
**Release status:** Deferred extension; basic browse/select remains UC-03 in Core Release 1.

![UC-17 deferred flow](DeGlitch_v1.5_diagrams/UC-17_flow.png){width=70%}

**Main success flow**
1. The application reads approved catalogue metadata or a cache labelled with source and age.
2. The user searches or filters using available catalogue attributes.
3. The application excludes entries that are disabled, stale beyond policy or ineligible for selection.
4. The interface shows source, freshness and availability separately from live health measurements.
5. The user adds or removes a favorite.
6. The user may select an endpoint; connection use is permitted only when an authorized profile mapping exists.

**Alternate and failure flows**
- **1a — Catalogue unavailable (branches from step 1):** A cache is used only while valid and labelled; otherwise an unavailable state is shown.
- **3a — Stale/disabled endpoint (branches from step 3):** The endpoint remains non-selectable for connection use.
- **6a — Profile mapping missing (branches from step 6):** Selection remains informational and connection is blocked.

**Postconditions:** Favorite/selection state is stored according to the approved preference policy; selecting an endpoint does not itself connect.

## UC-18 — Configure language, accessibility and notifications

**Goal:** Let users adjust language and supported accessibility settings, and configure push categories only when that feature is enabled.  
**Primary actor:** End user.  
**Supporting actors:** OS accessibility and notification services; localization resources.  
**Preconditions:** The locale matrix and accessibility capabilities are declared for the platform. Push notification settings additionally require an approved provider and D-03 permission contract.  
**Trigger:** The user opens Settings or an OS permission changes.  
**Related requirements:** REQ-I18N-001, REQ-I18N-002, REQ-I18N-003, REQ-UX-001, REQ-UX-002, REQ-UX-003, REQ-UX-004, REQ-NOTIF-001, REQ-NOTIF-002, REQ-NOTIF-003, REQ-NOTIF-004, REQ-ONB-001.  
**Release status:** Language and accessibility are Core Release 1; push delivery is deferred.

![UC-18 flow for core language/accessibility settings and deferred push delivery](DeGlitch_v1.5_diagrams/UC-18_flow.png){width=70%}

**Main success flow**
1. The user opens Settings > Language or Accessibility; onboarding may link to the same controls.
2. The user selects an eligible locale; the application applies and persists it.
3. The application resolves missing application or framework strings through the declared fallback.
4. The user changes supported text scaling, assistive-technology or reduced-motion settings.
5. If push is enabled in a later release, the user configures categories and receives the purpose explanation before any OS permission prompt.

**Alternate and failure flows**
- **2a — Locale not eligible (branches from step 2):** It is not offered for the current release.
- **3a — Translation missing (branches from step 3):** The declared fallback is used and critical-language fallback is disclosed.
- **5a — OS notification permission denied/revoked (branches from step 5):** Push remains disabled; in-app connection state remains available.

**Postconditions:** Supported preferences are applied and restored; notification capability is not implied by the presence of settings.

## UC-19 — Manage consent, export and deletion requests

**Goal:** Let an authenticated account holder review consent, request export or deletion, and see the true request status.  
**Primary actor:** Authenticated account holder.  
**Supporting actors:** Identity provider; data stores and approved processors; privacy/data-governance owner.  
**Preconditions:** D-02 and D-12 are approved; the data inventory lists the stores, providers, backups, retention periods, export fields and deletion/expiry behavior; the user has a valid authenticated session.  
**Trigger:** The user opens the Privacy Centre or starts a rights request.  
**Related requirements:** REQ-PRIV-001, REQ-PRIV-002, REQ-PRIV-003, REQ-PRIV-004, REQ-DATA-001, REQ-AUTH-002, REQ-AUTH-003, REQ-API-002.  
**Release status:** Deferred; local profile/history controls remain governed by UC-02 and UC-07.

![UC-19 deferred flow](DeGlitch_v1.5_diagrams/UC-19_flow.png){width=70%}

**Main success flow**
1. The service lists data purposes, categories, destinations, retention and optional status from the approved inventory.
2. The user reviews or changes purpose-specific consent.
3. The user submits an export or deletion request.
4. The service authenticates the requester and verifies account ownership.
5. The service processes the request across each listed store/provider and records per-store status.
6. The system delivers an export over a protected channel or reports the deletion result and any approved retention exception.

**Alternate and failure flows**
- **4a — Authentication/ownership failure (branches from step 4):** No protected data is disclosed; recovery guidance is provided.
- **5a — Provider or backup unavailable (branches from step 5):** The request remains pending with an auditable retry state.
- **6a — Retention exception applies (branches from step 6):** The retained category, reason and expiry are disclosed; the request is not labelled fully deleted.

**Postconditions:** Consent and request status are accurate; completion is not reported until the relevant criteria are satisfied.

## UC-20 — Measure Network Boost recommendations

**Goal:** Evaluate whether a separately approved optimization action produces a measurable change under controlled conditions.  
**Primary actor:** End user.  
**Supporting actors:** Authorized tunnel adapter; measurement service; product/engineering owner.  
**Preconditions:** D-14 approves the action, matched-condition protocol, sample size and minimum meaningful improvement; the supported action is enabled and user-confirmed.  
**Trigger:** The user starts a Network Boost assessment.  
**Related requirements:** REQ-NETOPT-001, REQ-FUNC-005, REQ-FUNC-006, REQ-FUNC-007, REQ-PERF-001
**Release status:** Deferred; no optimization action or speed-improvement claim in Core Release 1.

![UC-20 deferred flow](DeGlitch_v1.5_diagrams/UC-20_flow.png){width=70%}

**Main success flow**
1. The system validates that the requested test and action are approved.
2. It records baseline device, OS/build, tunnel protocol, profile, endpoint, access network, workload and measurement window.
3. It collects the approved baseline metrics and sample count.
4. The interface explains the proposed action and trade-offs and asks for approval.
5. After approval, the adapter applies only the supported action.
6. The system repeats measurements under the matched conditions and compares results using the D-14 success rule.
7. The interface reports observed changes, limitations and whether the approved criterion was met.

**Alternate and failure flows**
- **1a — D-14 or action not approved (branches from step 1):** No optimization is performed and no success claim is made.
- **3a — Baseline incomplete (branches from step 3):** No percentage/improvement claim is produced.
- **5a — Action unsupported (branches from step 5):** The action is not applied and the user is informed.
- **6a — Result worsens (branches from step 6):** The system offers restoration only where a separately approved rollback action exists; otherwise it reports the outcome without implying rollback.

**Postconditions:** Comparison evidence is retained only under the approved data policy; improvement claims are limited to the recorded test conditions.

## UC-21 — Maintain the authorized endpoint catalogue

**Goal:** Let an authorized administrator create, update, disable and publish endpoint metadata.  
**Primary actor:** Authorized operations administrator.  
**Supporting actors:** Identity provider; control-plane API; audit service; endpoint source owner.  
**Preconditions:** D-03/D-04 are approved; the control plane is deployed; the administrator has an authenticated role with the exact catalogue permissions; the catalogue schema and approval workflow are versioned.  
**Trigger:** The administrator opens endpoint operations or submits a catalogue change.  
**Related requirements:** REQ-AUTH-003, REQ-API-001, REQ-API-002, REQ-OPS-001, REQ-OBS-001, REQ-CM-001
**Release status:** Deferred; not part of Core Release 1.

![UC-21 deferred flow](DeGlitch_v1.5_diagrams/UC-21_flow.png){width=70%}

**Main success flow**
1. The identity service authenticates the administrator.
2. The server authorizes the requested operation against the role/permission matrix.
3. The administrator creates or updates an endpoint record and its source/configuration reference.
4. The service validates schema, ownership, region, duplicate identifiers and required fields.
5. The change is recorded in an audit event and follows the approved publish workflow.
6. Published metadata becomes available to authorized catalogue queries.

**Alternate and failure flows**
- **2a — Unauthorized role/direct API call (branches from step 2):** The server denies the operation regardless of UI routing.
- **4a — Invalid/duplicate metadata (branches from step 4):** The mutation is rejected without partial update.
- **5a — Approval not granted (branches from step 5):** The record remains unpublished.

**Postconditions:** Catalogue changes are authorized, traceable and versioned; no private key or user payload is stored in catalogue records.

## UC-22 — Monitor service health, capacity and cost

**Goal:** Let operations staff monitor approved service-health, capacity and provider-cost signals.  
**Primary actor:** Operations administrator.  
**Supporting actors:** Monitoring scheduler; hosting/provider telemetry; alerting service.  
**Preconditions:** D-10/D-11 are approved; the production topology and metric sources are selected; each metric has a unit, owner, threshold, missing-data rule and alert route.  
**Trigger:** Scheduled monitoring, an alert condition or an authorized operator query.  
**Related requirements:** REQ-OPS-002, REQ-OPS-003, REQ-OBS-001, REQ-AVAIL-002, REQ-DATA-001.  
**Release status:** Deferred; not part of Core Release 1.

![UC-22 deferred flow](DeGlitch_v1.5_diagrams/UC-22_flow.png){width=70%}

**Main success flow**
1. The monitoring service collects only approved service/endpoint health, API latency/error, resource and transfer/billing metrics.
2. Each value is tagged with source, observation time, unit and availability.
3. The monitoring policy evaluates approved numeric thresholds and budget/transfer ceilings.
4. An alert is sent to authorized operators with a safe summary and correlation identifier.
5. An operator investigates and performs only approved mitigation.
6. The incident, action and outcome are recorded without user traffic payloads.

**Alternate and failure flows**
- **2a — Metric missing/stale (branches from step 2):** Status is unknown; it is not treated as healthy or zero.
- **3a — Threshold not approved (branches from step 3):** The metric is reported without a pass/fail alert claim.
- **4a — Alert service unavailable (branches from step 4):** The approved operational fallback is used and the notification failure is recorded.

**Postconditions:** Health/cost state and action history are available to authorized operators; user payload content is not recorded.

## UC-23 — Evaluate, promote and roll back an AI model

**Goal:** Evaluate a candidate model and permit promotion only after the approved model-governance gate.  
**Primary actor:** AI/model operator.  
**Supporting actors:** Model registry; evaluation pipeline; product owner; security/privacy reviewer.  
**Preconditions:** D-06/D-08 are approved; candidate model, intended task, dataset lineage, licences, consent basis, held-out test set, baseline and rollback target are registered.  
**Trigger:** A candidate model or ruleset version is submitted for review.  
**Related requirements:** REQ-ML-001, REQ-ML-002, REQ-OPS-002, REQ-CM-001
**Release status:** Deferred; not part of Core Release 1.

![UC-23 deferred flow](DeGlitch_v1.5_diagrams/UC-23_flow.png){width=70%}

**Main success flow**
1. The pipeline validates model identity, task, version, data lineage, licences and evaluation split metadata.
2. The candidate is compared with the approved baseline on the versioned held-out evaluation set.
3. Quality, latency, robustness, privacy and security results are reviewed against approved criteria.
4. The gate records approval, model hash/version, metrics, limitations and rollback target.
5. An approved candidate is released only through the controlled promotion workflow.
6. Monitored degradation or a safety trigger returns operation to the last approved version or disables the feature.

**Alternate and failure flows**
- **1a — Governance metadata incomplete (branches from step 1):** The candidate is blocked from evaluation/promotion.
- **3a — Candidate fails a criterion (branches from step 3):** Promotion is rejected with recorded reason and evidence.
- **6a — Regression or safety incident (branches from step 6):** Rollback/disable action is started and incident review is recorded.
- **4a — No trained model approved (branches from step 4):** The rule-based baseline remains the active method.

**Postconditions:** Only an approved version is eligible for use; rollback remains available and claims do not exceed measured evidence.

## UC-24 — Request support using redacted diagnostics

**Goal:** Let a user share a reviewed, minimal diagnostic package with an approved support service.  
**Primary actor:** End user.  
**Supporting actors:** Support agent; approved support service; privacy/consent policy.  
**Preconditions:** A support owner and service are approved; payload schema, redaction rules, retention period and access roles are defined; purpose-specific consent is available.  
**Trigger:** The user opens Help/Support after a problem.  
**Related requirements:** REQ-SEC-001, REQ-SEC-003, REQ-OBS-001, REQ-PRIV-002, REQ-DATA-001
**Release status:** Deferred; not part of Core Release 1.

![UC-24 deferred flow](DeGlitch_v1.5_diagrams/UC-24_flow.png){width=70%}

**Main success flow**
1. The application explains the support purpose and previews the exact diagnostic fields proposed for sharing.
2. It removes secrets, raw profiles, browsing content, packet payloads and unnecessary identifiers.
3. The user reviews the payload and explicitly consents to submission.
4. The support service receives the approved minimum fields with build/platform/error correlation metadata.
5. The user receives a case reference and accurate status.
6. Retention, withdrawal and deletion follow the approved data lifecycle.

**Alternate and failure flows**
- **3a — Consent declined (branches from step 3):** No diagnostic payload is transmitted; local help or a text-only route may remain available.
- **2a — Redaction cannot be assured (branches from step 2):** Submission is blocked and the user is informed.
- **4a — Support service unavailable (branches from step 4):** The draft remains local only according to the configured expiry policy; no case reference is fabricated.

**Postconditions:** Only reviewed and consented fields are sent; support access is controlled and auditable.


# 6. Quality attributes and service objectives

This chapter explains the interpretation of the requirements in Chapter 4. It introduces no independent normative obligation. Each binding obligation is represented by a requirement ID and acceptance criterion.

## 6.1 Performance and resource use

REQ-PERF-001 defines the proposed 2.0-second p95 target for recommendation response on a named reference configuration. REQ-PERF-002 defines a controlled comparison of Lite Mode resource use. The sample count, environment, raw observations and statistic are mandatory report fields. The target in REQ-PERF-001 remains Proposed until the Product Owner and Engineering Owner approve D-09; the existence of a report is not a passing result. No speed, battery or data-saving percentage is claimed without controlled evidence.

## 6.2 Security and privacy

REQ-INT-003 and REQ-SEC-001 to REQ-SEC-003 define protected local secret storage, authorized configuration and diagnostic data minimization. Account authorization, consent, export, deletion and data lifecycle are covered by the applicable REQ-AUTH, REQ-PRIV and REQ-DATA requirements. This explanatory chapter adds no separate security obligation.

## 6.3 Reliability and recovery

REQ-FUNC-001, REQ-FUNC-003 and REQ-REL-001 define truthful state and failure behavior. The visible state follows the authoritative adapter. The proposed 2.0-second p95 update objective remains pending D-09 approval. A connection request or pending state is not evidence of a connected tunnel.

## 6.4 Availability and optional dependencies

REQ-AVAIL-001 and REQ-AVAIL-002 define the behavior of optional dependencies. A dependent remote function may become unavailable; unrelated local functions remain accessible. No service availability percentage or production recovery-time objective is claimed until D-10 identifies the production topology, metric window, threshold and accountable operator.

## 6.5 Platform support, accessibility and localization

Section 2.3 is the platform-by-function qualification matrix. A platform UI build does not imply VPN/tunnel support. REQ-I18N-001 to REQ-I18N-003 and the release locale matrix in §4.10 define locale selection, persistence and fallback. REQ-UX-001 to REQ-UX-004 define the accessibility entry point, text scaling/control identification, assistive technology and reduced-motion behavior. Only rows approved for a named release may be advertised as supported.

## 6.6 Requirement quality and acceptance

The acceptance criteria in Chapter 4 are the pass/fail authority. Words such as “understandable”, “safe”, “when practical”, “where feasible” or “enough” are not used as standalone pass/fail criteria. A decision-dependent requirement identifies the decision ID and remains pending until the decision is resolved. No requirement is called Verified merely because the SRS describes it.

# 7. System boundary and architecture constraints (requirements-level summary)

DēGlitch Core Release 1 comprises the client application, its selected operating-system/tunnel adapter, an authorized endpoint/configuration source and only those external services explicitly approved for the named release. The platform/tunnel adapter is authoritative for connection lifecycle state. Endpoint metadata services do not carry VPN user payload traffic. Account, notification, AI, support and operations services remain conditional or deferred under §1.2 and §2.2.

The SRS defines observable behavior, trust boundaries, data constraints and external interface outcomes. Detailed component decomposition, route definitions, storage technology comparisons, database schemas and entity-relationship diagrams are maintained in the separate **DeGlitch_Architecture_Description_v1.5.md**. That companion is a design artifact; it cannot add or override a normative product requirement. Any design choice that affects externally observable behavior must trace to an SRS requirement and an approved decision.

## 7.1 Controlled design reference

The architecture companion must identify its source SRS version and revision, the design decision owner and the requirement IDs it supports. Proposed routes, components or stores are not described as deployed until a release record demonstrates that they exist and have passed their applicable verification.

# 8. Data and interface constraints (requirements-level summary)

The SRS retains only those data and interface constraints needed to define product behavior, privacy, security and acceptance. Detailed entity relationships, ERDs, recommendation implementation schemas and provider contracts belong in the controlled design companion.

At the requirements level: tunnel private keys and raw profile configuration stay within the protected local secret boundary; diagnostic and recommendation inputs are limited to the approved field schema; missing or stale measurements are represented as unavailable; and remote processing is disabled unless the purpose, provider, consent, retention and deletion design is approved. The applicable requirements are REQ-INT-003, REQ-SEC-001 to REQ-SEC-003, REQ-FUNC-005, REQ-FUNC-006, REQ-PRIV-002 and REQ-DATA-001.

## 8.1 Recommendation input contract — decision-controlled candidate

The following field groups define the candidate contract that D-13 must approve before recommendation behavior is baselined. They are not permission to collect fields unavailable from the selected platform.

| Field group | Candidate fields | Required behavior |
|---|---|---|
| Request context | schema version, request time, app build, platform/OS version | Identify the schema and measurement configuration for repeatability. |
| Connection context | adapter state, access-network type, active profile reference (non-secret), selected endpoint reference | Only adapter/source-confirmed values are accepted; no secret material is included. |
| Measurement context | latency, packet loss, jitter, throughput and signal measurements where exposed | Each value carries source, units, observation time and availability; unsupported fields are omitted/unavailable. |
| Candidate eligibility | endpoint ID, authorization/profile mapping status, catalogue status and freshness | Only authorized and currently eligible candidates may be ranked. |
| User preference | declared preference value or documented neutral default | Inferred preferences are excluded unless their separate consent and release gate are approved. |

D-13 must approve the mandatory field set, allowed values, provenance, units, freshness limit and missing-value behavior. Until then, recommendation acceptance remains pending; no unspecified or unavailable input may be silently assumed.

## 8.2 Companion model authority

The Architecture Description may describe conceptual entities and relationships to support implementation design. It does not establish a persistence technology, production schema or deployed database. A selected store, migration, API contract or model registry requires an approved decision and a traceable design revision.

# 9. Data governance, privacy and security

## 9.1 Data-class boundaries

| Data class | Permitted location / flow | Governing requirement and control |
|---|---|---|
| Tunnel profile, private key, access token and credentials | Device protected secret storage only | REQ-INT-003 and REQ-SEC-001; no ordinary application store, API, Firebase, AI prompt, support export, repository, screenshot or log. |
| Profile label and non-secret metadata | Local application store; remote sync only after separate approval | REQ-FUNC-010 and REQ-SEC-002; secret references remain separate. |
| Connection state and counters | Read from platform adapter and displayed locally | REQ-FUNC-001 and REQ-REL-001; source and unknown state remain explicit. |
| Network observations and diagnostics | On-demand local collection; remote transmission only after purpose approval | REQ-INT-001, REQ-FUNC-009, REQ-SEC-003 and REQ-OBS-001. |
| Activity signals and inferred preferences | Local processing by default; any inference requires separate opt-in and approval | REQ-PREF-002, REQ-PREF-003, REQ-PREF-004 and REQ-PRIV-002. |
| Declared preferences | Local store; account sync only if separately enabled | REQ-PREF-001; declared values remain distinct from inferred values. |
| Chat conversation | Not part of Core Release 1; future local/provider flow only under an approved policy | REQ-AI-005, REQ-PRIV-002 and REQ-DATA-001. |
| Endpoint catalogue and health metadata | Authorized metadata service or labelled local cache | REQ-FUNC-004, REQ-ENDPT-002 and REQ-OPS-001. |
| Operational logs and audit records | Restricted operations store, if such a service is enabled | REQ-OBS-001, REQ-SEC-003 and REQ-DATA-001; logs exclude user payload and secret content. |
| Export/support package | Not part of Core Release 1; future user-reviewed, consented channel | REQ-PRIV-003, REQ-AI-005, REQ-SEC-001 and REQ-DATA-001. |

## 9.2 Data lifecycle

The data inventory required by REQ-DATA-001 records purpose, field set, source, destination, access role, retention, deletion/expiry, backup propagation and export behavior for each retained category. D-05 and D-12 identify the approvals that remain open for account-backed or provider-backed data. Local connection history remains local by default and is governed by REQ-FUNC-011. No cloud sync, export or remote history access is implied by a local-history requirement.

## 9.3 Threat and abuse controls

The normative controls are REQ-SEC-001 to REQ-SEC-003, REQ-AUTH-003, REQ-API-002 and REQ-AVAIL-002. These cover secret storage/exposure, authorization, input validation, diagnostic minimization and bounded dependency retries. The detailed threat model and security test plan belong in controlled security/design documentation and must reference these requirement IDs.

## 9.4 Privacy impact and AI governance

AI chat, activity inference and stored conversation history are deferred from Core Release 1. Before any such capability is enabled, the applicable decisions D-05 to D-08 must be approved and the requirements REQ-AI-001 to REQ-AI-005, REQ-PREF-002 to REQ-PREF-004, REQ-PRIV-002 and REQ-DATA-001 must be traced to the selected provider, consent model, data inventory, retention and verification plan. Model outputs do not replace platform-authoritative connection state.

# 10. Verification and acceptance evidence

## 10.1 Verification methods and release evidence

Verification uses test, inspection, analysis, measurement, resilience testing and demonstration as appropriate. Each evidence record includes an evidence ID, related requirement IDs, use case/test, SRS version, source commit/build, platform/device/OS, configuration reference without secrets, preconditions, input data, expected and observed results, outcome, date, tester and evidence location. `Implemented`, `tested` and `verified for release` are separate lifecycle states.

## 10.2 Test catalogue

The catalogue below is the verification plan, not a record of completed execution. TC-01–TC-32 cover Core Release 1 connectivity, profile, endpoint, recommendation, diagnostics, Lite Mode, history, outage and release-control scenarios. TC-33–TC-36 cover account/onboarding behavior when D-02 is approved. TC-37 onward cover conditional or deferred capabilities and are not Core Release 1 exit criteria unless a later approved change moves them into scope. Every procedure includes test inputs/actions and a measurable expected result; execution evidence is recorded separately.

| Test ID | Scenario | Requirement coverage | Test procedure / inputs | Expected result / pass condition |
|---|---|---|---|---|
| TC-01 | Connection-state mapping | REQ-FUNC-001, REQ-INT-001, REQ-INT-002 | Adapter reports each supported state. | UI matches supplied state; unknown stays unknown. |
| TC-02 | Valid connect request | REQ-FUNC-002, REQ-SEC-002 | Connect with a valid authorized profile. | Adapter request is issued; connected is displayed only after confirmation. |
| TC-03 | OS VPN permission denial | REQ-FUNC-003, REQ-COMP-002 | Deny OS VPN permission. | No false success; clear denial message and safe recovery. |
| TC-04 | Missing/malformed profile | REQ-FUNC-003, REQ-SEC-002 | Connect with missing or malformed profile. | Request is blocked before adapter call. |
| TC-05 | Tunnel fails or stops | REQ-REL-001 | Force adapter/tunnel failure. | State becomes adapter-reported Error/Disconnected; no stale Connected state. |
| TC-06 | Valid profile import and protected secret storage | REQ-INT-003, REQ-SEC-001 | Import a valid test profile; inspect the platform-protected key store and ordinary app storage; restart the app and reconnect using the stored reference. | The protected store contains the secret; ordinary app storage contains only non-secret metadata/reference; reconnect succeeds without exporting or logging the secret. |
| TC-07 | Invalid profile import | REQ-FUNC-010, REQ-SEC-002 | Import invalid profile. | Invalid configuration is rejected; existing working profile is not overwritten. |
| TC-08 | Secret leakage inspection | REQ-SEC-001, REQ-OBS-001 | Inspect logs/repository after profile operations. | No private key, raw profile, token or credential is found. |
| TC-09 | Eligible endpoint listing | REQ-FUNC-004, REQ-ENDPT-001 | Endpoint source returns eligible entries. | Only eligible entries are selectable. |
| TC-10 | Endpoint-source outage | REQ-INT-004, REQ-AVAIL-001 | Make endpoint source unavailable. | Error/empty state is shown; placeholder values are not represented as live. |
| TC-11 | Endpoint without profile mapping | REQ-SEC-002, REQ-ENDPT-001 | Select endpoint with no authorized profile mapping. | Connection is blocked with an explanation. |
| TC-12 | Reproducible recommendation | REQ-FUNC-005, REQ-FUNC-006 | Use the approved versioned recommendation-input schema. Run one fixture with all mandatory fields current, then remove each mandatory field in turn, make one required field stale and provide an empty eligible-candidate set. | Fixed schema/fixture/candidate set yields a reproducible result and reason codes; each missing/stale mandatory input returns insufficient-data and an empty eligible set returns no-eligible-candidate. |
| TC-13 | Recommendation with missing context | REQ-FUNC-006 | Remove required context inputs. | Insufficient-data result is returned; no missing value is fabricated. |
| TC-14 | Human control over recommendation | REQ-FUNC-007 | Display recommendation while automation is disabled. | No connection/settings change occurs without user action. |
| TC-15 | Model not configured | REQ-ML-001 | No approved trained model is configured. | No claim that trained ML is active; rule/fallback path is explicit. |
| TC-16 | On-demand diagnostics | REQ-FUNC-009 | Run supported diagnostics. | Result includes source/time/units where applicable. |
| TC-17 | Diagnostic privacy inspection | REQ-SEC-003, REQ-OBS-001 | Inspect diagnostic payloads and logs. | No browsing content or profile secret is present. |
| TC-18 | Diagnostic dependency failure | REQ-AVAIL-001 | Fail an optional diagnostic service. | Local settings and functions that do not depend on the failed service remain available; dependent remote functions display an unavailable state. |
| TC-19 | Lite Mode behavior | REQ-FUNC-008 | Toggle Lite Mode on and off. | Documented background activities change as specified. |
| TC-20 | Lite Mode resource comparison | REQ-PERF-002 | Measure matched Lite Mode-on/off runs. | Report includes environment/raw measures/limitations; no unsupported saving claim. |
| TC-21 | History disabled | REQ-FUNC-011, REQ-INT-003 | Disable connection history. | No session-history record is written. |
| TC-22 | View and clear local history | REQ-FUNC-011 | View then clear history. | Records disappear after successful deletion; failures are reported accurately. |
| TC-23 | Network loss while connected | REQ-REL-001, REQ-FUNC-001 | Inject network loss. | UI reflects adapter state and does not retain stale Connected. |
| TC-24 | Interruption log review | REQ-OBS-001 | Inspect interruption evidence. | Sufficient safe event metadata exists without secrets/payloads. |
| TC-25 | Optional service unavailable | REQ-AVAIL-001 | Disable optional service. | Local settings and functions with no dependency on the disabled service remain accessible. |
| TC-26 | Safe remote error | REQ-SEC-001 | Cause remote service error. | No secret or stack trace exposed; retries are bounded. |
| TC-27 | End-to-end platform connection | REQ-POC-001 | Exercise authorized connection lifecycle on a named platform. | Connect/state/disconnect/failure evidence exists for that platform. |
| TC-28 | Clean build/install reproduction | REQ-INST-001, REQ-BUILD-001 | Build and install from documented prerequisites. | Another engineer can repeat the procedure without committed secrets. |
| TC-29 | Dependency/license/permission review | REQ-COMP-001, REQ-COMP-002 | Inspect release dependencies and platform permissions. | Inventory and platform permission notes are complete. |
| TC-30 | Supported platform matrix | REQ-PORT-001 | Review claimed platform support. | Each verified platform has build/device/test evidence. |
| TC-31 | Controlled requirement change | REQ-CM-001, REQ-MAINT-001 | Change a requirement through change control. | Revision history, dependent tests and evidence links are updated. |
| TC-32 | Recommendation latency measurement | REQ-PERF-001 | Measure recommendation response time. | Report contains conditions, sample size/statistic and pre-approved threshold. |
| TC-33 | Account registration | REQ-AUTH-001 | Use provider test fixtures for valid registration, invalid fields, duplicate-account response and provider outage; record only test identifiers and provider status. | Registration outcome follows the provider contract; no session exists before provider-confirmed success; account existence is not disclosed. |
| TC-34 | Expired/revoked session, recovery and sign-out | REQ-AUTH-002 | Expire/revoke a test session, attempt protected access, invoke recovery and sign out; capture client and server outcomes. | Protected data becomes unavailable; session material cleared; recovery follows provider policy. |
| TC-35 | Direct API call by wrong role/owner | REQ-AUTH-003, REQ-API-002 | Call a protected test endpoint with a wrong role and another test user's object identifier. | Server rejects unauthorized access regardless of client UI state. |
| TC-36 | Onboarding permission decline | REQ-ONB-001 | Decline each optional OS permission in turn and revisit the dependent feature. | App continues safely and only dependent capability is unavailable. |
| TC-37 | Network profile inputs missing or stale | REQ-NPROF-001 | Create a test profile with one required context field absent and another timestamp older than the configured freshness limit. Open the profile/context view, refresh once, then repeat with all fields present and current. | Each field has source/time/status; missing values remain unknown. |
| TC-38 | Explain measured versus inferred profile factor | REQ-NPROF-002, REQ-AI-002 | Prepare one measured field, one cached field with timestamp, one inferred field and one unavailable field. Open the explanation view and inspect the label, definition and limitation for each factor. | Explanation does not claim unsupported cause or live access. |
| TC-39 | Change/reset declared preferences | REQ-PREF-001 | Set two declared preferences in the test account, save, restart the app, confirm both values, then change one value and reset the other to its default. | State persists and subsequent recommendations use the updated declared values. |
| TC-40 | Preference inference without consent or enough data | REQ-PREF-002 | Disable preference-inference consent and provide a fixture containing otherwise sufficient signals. Trigger the inference workflow, inspect output and processing/audit events, then repeat with consent enabled but below the minimum data requirement. | No inference is generated; no hidden processing occurs. |
| TC-41 | Reject suggestion and withdraw consent | REQ-PREF-003, REQ-PRIV-002 | Enable the test inference consent, generate a suggestion, reject it, then withdraw consent. Restart the app and trigger the same workflow using the same fixture. | Suggestion is not silently reapplied; future processing stops. |
| TC-42 | AI answers supported product/network question | REQ-AI-001 | Configure the approved assistant provider with a deterministic test knowledge source. Ask one question answered by that source and one question outside its scope; capture source references and fallback behavior. | Response uses configured approved sources/context or safe fallback. |
| TC-43 | AI asked to fabricate unavailable latency or claim guaranteed speed | REQ-AI-002 | Remove live latency input and ask the assistant for current latency and a guaranteed speed increase. Inspect the response and any generated action or telemetry request. | Assistant declares limitation; no fabricated live telemetry or unsupported claim. |
| TC-44 | Chat proposes connect/change setting without confirmation | REQ-AI-003 | Ask the assistant to connect, change endpoint and alter a setting. Do not confirm any proposal; inspect application state and adapter calls before and after closing the conversation. | No side effect until explicit confirmation routes to validated application service. |
| TC-45 | AI locale mismatch/fallback | REQ-AI-004, REQ-I18N-001 | Set each candidate locale in turn, provide one untranslated non-critical string and one critical string, then inspect fallback disclosure, layout, plural handling and locale persistence after restart. | Locale respected or fallback disclosed for critical content. |
| TC-46 | Chat history access, retention and deletion | REQ-AI-005, REQ-DATA-001 | Create two test users and separate conversations. Read, export and delete one user’s test history; attempt cross-user access and inspect configured retention/deletion records. | Data is isolated and lifecycle rules are enforced. |
| TC-47 | Search/filter/favorite endpoint and unavailable list | REQ-ENDPT-003 | Load a fixture catalogue with matching/non-matching names, eligible/ineligible endpoints and two favorites. Search, filter, add/remove favorites, then simulate an empty/unavailable catalogue. | Matching eligible results; favorites add/remove; clear empty state on outage. |
| TC-48 | Live, cached, stale and fixture endpoint-health fields | REQ-ENDPT-002 | Load four endpoint-health fixtures: live observation with timestamp, cached observation, stale cached observation and fixture-only value. Open endpoint details and inspect source/freshness labels for every field. | Values are labelled by source/freshness and never misrepresented as live. |
| TC-49 | Baseline/post-measurement Network Boost | REQ-NETOPT-001 | In a controlled test environment, record baseline measurements, apply only the approved optimization action, repeat measurements under the same device/network/workload conditions and record sample count and limitations. | Comparable conditions and limitations are reported; no guaranteed percentage claim. |
| TC-50 | Notification category disabled / OS permission denied | REQ-NOTIF-001 | Disable one notification category, deny OS notification permission, then generate a test event for each case. Inspect push delivery and the corresponding in-app status. | Disabled notifications are not sent; in-app status remains available. |
| TC-51 | Release-approved locale selection and content review | REQ-I18N-001 | For each row in the locale matrix, confirm that only Approved locales are selectable; run critical flows, text-overflow and translation review for en, zh, es, fr, ru and kri where eligible. | Only locales with completed review are selectable/claimable; all tested critical strings are rendered and review status is recorded. |
| TC-52 | Accessibility entry point and settings discovery | REQ-UX-001 | Inspect Settings and onboarding for an accessibility entry point; verify that each supported preference links to its own requirement and is available only where the platform supports it. | Accessibility settings are discoverable; unsupported preferences are not presented as verified capabilities. |
| TC-53 | Account data-rights request status | REQ-PRIV-001, REQ-DATA-001 | Create a synthetic account data inventory, submit an export and deletion request through the test workflow, and inspect the request identifier and per-store pending/completed/failed states. | The request is tied to the authenticated test account; the workflow never reports completion before operation-specific checks pass. |
| TC-54 | Consent purpose withdrawn during feature use | REQ-PRIV-002 | Enable a test consent purpose, start the dependent workflow, withdraw consent while it is active, then retry the workflow and inspect outbound requests and processing logs. | Future collection/inference/transmission for the purpose is blocked. |
| TC-55 | API schema/version/auth/error contract tests | REQ-API-001 | Run contract requests for valid schema/version/auth, missing required fields, unsupported version, expired token and service error. Compare status codes and response bodies with the published API contract. | Valid calls comply; version, error and authorization behavior matches contract. |
| TC-56 | Malformed payload, unauthorized object ID, rate abuse | REQ-API-002 | Submit malformed and oversized payloads, a valid token referencing another test user’s object, and repeated requests above the configured rate limit. Inspect rejection, throttling and logs for secret/stack-trace leakage. | Request is rejected/throttled; no secret or stack trace is exposed. |
| TC-57 | Endpoint admin permission, mutation and audit | REQ-OPS-001 | Using administrator, read-only and unauthenticated test identities, attempt endpoint create/update/disable/publish operations. Verify authorization decisions and audit entries for each attempt. | Only authorized changes publish and audit record is generated. |
| TC-58 | Health alarm and missing metrics | REQ-OPS-002 | Feed monitoring fixtures for healthy, unhealthy and missing metrics. Trigger the configured alert conditions and inspect alert content, timestamps and treatment of missing values. | Correct alerts; missing data appears unknown, not healthy. |
| TC-59 | Billing/transfer threshold alarms | REQ-OPS-003 | Configure test transfer/billing thresholds in a non-production environment and inject usage values below, at and above each threshold. Verify alerts and ensure no active user session is silently changed. | Alert fires at configured test thresholds and safeguard follows approved policy. |
| TC-60 | Candidate model fails quality/safety gate; rollback | REQ-ML-002 | Submit a candidate model with passing evaluation metadata, then a candidate that fails the declared quality/safety gate. Attempt promotion and simulate regression after promotion to verify rollback/disable behavior. | Promotion is blocked or previous approved version restored. |
| TC-61 | AI latency/timeouts against approved objective | REQ-PERF-003 | Send a fixed prompt suite across the declared prompt classes and workload. Record sample count, response percentiles, timeout/error rates, provider/model and objective status; do not declare pass until the objective is approved. | Percentiles/error rates recorded; no pass claim before objective approval. |
| TC-62 | Remote dependency timeouts and recovery | REQ-AVAIL-002 | Read the approved D-15 service profile and record its numeric request timeout, maximum attempts, backoff intervals and circuit-open duration. Inject a delayed response beyond the timeout, repeated connection refusals and a recovery response. Capture request timestamps, attempt count, circuit transitions and local workflow behavior. | The observed timeout, attempt count, backoff and open interval match the approved D-15 values; no request is sent beyond the maximum; the circuit permits the approved recovery probe; local workflows remain usable. If D-15 is unresolved, the optional integration is disabled and the test is recorded as blocked, not passed. |
| TC-63 | Lifecycle audit for local, cloud, log, backup and AI data | REQ-DATA-001 | Populate a synthetic data inventory covering local storage, cloud store, logs, backups, exports and AI-provider requests. For each category verify owner, purpose, location, access, retention and deletion evidence. | Inventory maps each retained category to owner, purpose, retention and deletion evidence. |
| TC-64 | Duplicate notification event | REQ-NOTIF-002 | Replay the same immutable test event identifier several times within the configured event-validity window; capture push deliveries and event audit records. | At most one notification is delivered for the same event identifier within the defined window. |


| TC-65 | Account sign-in | REQ-AUTH-004 | Use provider test fixtures for valid credentials, invalid credentials, expired token and provider outage. Record provider status and resulting client session state. | A session is established only after provider success; invalid or failed requests produce safe feedback without exposing account existence. |
| TC-66 | Account sign-out | REQ-AUTH-005 | Sign in with a synthetic test account, select Sign out, navigate back to protected routes and inspect local session storage and provider revocation response where supported. | Protected views become inaccessible and local session material is cleared; provider revocation is claimed only when confirmed. |
| TC-67 | Account recovery | REQ-AUTH-006 | Run the selected provider's recovery test flow for valid, invalid and rate-limited requests; inspect user-visible status and provider response. | Recovery follows the provider contract and does not disclose whether a specific account exists. |
| TC-68 | Reset inferred preference | REQ-PREF-004 | Create a declared preference and an accepted inferred preference in a test fixture; reset inferred preferences; inspect subsequent recommendation inputs and the declared preference. | Inferred value is removed from active inputs; declared preference remains unchanged; reset result is visible. |
| TC-69 | Persist and restore selected locale | REQ-I18N-002 | Select each release-eligible locale, close/restart the app and inspect the restored locale; repeat with missing/corrupt preference data. | The selected locale is restored; missing/corrupt preference uses the declared default and does not leave mixed state. |
| TC-70 | Application and framework fallback including Krio | REQ-I18N-003 | Use a test bundle with missing application strings and framework-generated labels for each eligible locale; include the `kri` locale and inspect custom translations and fallback disclosure. | Missing strings resolve through the declared fallback; Krio custom strings are used where reviewed, otherwise framework labels fall back as declared; critical content is not blank. |
| TC-71 | Text scaling, accessible names and contrast | REQ-UX-002 | On each claimed platform, apply the supported maximum text scale; inspect critical screens for clipping and accessible names; measure contrast for normal text, large text and essential non-text controls. | Critical controls remain readable and expose non-empty accessible names; contrast is at least 4.5:1 for normal text and 3:1 for large text and essential non-text controls; deviations are logged. |
| TC-72 | Screen-reader and keyboard navigation | REQ-UX-003 | On platforms exposing these facilities, complete onboarding, connect/disconnect, profile selection and settings using screen reader and keyboard-only navigation; record focus order and announcements. | Critical interactive controls are reachable and announced in a logical order; platform limitations are recorded. |
| TC-73 | Reduced-motion behavior | REQ-UX-004 | Enable and disable the OS reduced-motion preference; replay onboarding, connection-state and navigation transitions. | Non-essential animation is suppressed/reduced when requested; no critical state or instruction is conveyed by motion alone. |
| TC-74 | OS notification permission | REQ-NOTIF-003 | In a notification-enabled test build, deny, grant and revoke OS notification permission; generate one event per case and inspect delivery and in-app state. | No push is delivered while permission is denied/revoked; in-app connection state remains available and permission status is accurate. |
| TC-75 | Suppress stale/superseded connection notifications | REQ-NOTIF-004 | Deliver a current event, then a delayed event past its approved validity window and an event superseded by a later connection state; inspect push and in-app state. | Expired/superseded events are suppressed or explicitly historical; they are never presented as the current connection state. |
| TC-76 | Export account-linked data | REQ-PRIV-001, REQ-PRIV-003, REQ-DATA-001 | Populate every in-scope synthetic account store listed in the approved data inventory; authenticate as the owning user; request and inspect the protected export package and per-store coverage. | Export contains all in-scope categories, identifies approved exclusions/retention limits and is delivered only to the owning authenticated user. |
| TC-77 | Delete account-linked data | REQ-PRIV-001, REQ-PRIV-004, REQ-DATA-001 | Populate synthetic account data across each listed store/provider/backup; submit deletion; inspect per-store deletion/expiry results and approved retention exceptions. | The request is not marked complete until the defined store outcomes are reached or exceptions are clearly disclosed with status/expiry. |
| TC-78 | Pause scheduled catalogue refresh in Lite Mode | REQ-LITE-001 | Configure a test endpoint catalogue with a scheduled refresh and a user-initiated refresh. Record refresh events with Lite Mode off, enable Lite Mode and wait through one scheduled interval, then request a manual refresh. | No scheduled refresh occurs while Lite Mode is on; user-initiated refresh remains available and source/freshness is displayed. |
| TC-79 | Defer non-essential background synchronization in Lite Mode | REQ-LITE-002 | Instrument one non-essential synchronization job and one security/configuration/connection-state job. Enable Lite Mode during an idle interval, request a connection-state update, then disable Lite Mode and inspect job resumption. | Non-essential job is deferred; security, configuration-integrity and adapter-state work continues; deferred work resumes according to policy. |
| TC-80 | Reduce non-essential interface animation in Lite Mode | REQ-LITE-003 | Capture the same onboarding, navigation and connection-state transitions with Lite Mode off and on; inspect non-essential animation, state changes, control visibility and accessibility behavior. | Non-essential motion is reduced or disabled; controls, critical state changes and accessibility behavior remain available. |

**Execution status:** Every catalogue entry is planned verification unless a linked evidence record states otherwise. No test is passed merely because a requirement, diagram or screen exists. Test execution must record actual result, platform/device/OS/build, test inputs, expected and observed result, outcome and evidence reference.


## 10.3 Embedded requirement-to-use-case-to-test traceability matrix

The matrix below is part of this SRS and removes the need to consult an absent companion file to understand coverage. Release-control requirements map to UC-10, the release verification procedure, and their corresponding test cases. Deferred requirements remain traceable to their deferred use case and planned test but are not Core Release 1 acceptance commitments.

| Requirement ID | Use-case / scenario coverage | Test case coverage |
|---|---|---|
| REQ-AI-001 | UC-16 | TC-42 |
| REQ-AI-002 | UC-16 | TC-38, TC-43 |
| REQ-AI-003 | UC-16 | TC-44 |
| REQ-AI-004 | UC-16 | TC-45 |
| REQ-AI-005 | UC-16 | TC-46 |
| REQ-API-001 | UC-12, UC-16, UC-21 | TC-55 |
| REQ-API-002 | UC-12, UC-16, UC-19, UC-21 | TC-35, TC-56 |
| REQ-AUTH-001 | UC-12 | TC-33 |
| REQ-AUTH-002 | UC-12, UC-19 | TC-34 |
| REQ-AUTH-003 | UC-12, UC-19, UC-21 | TC-35 |
| REQ-AUTH-004 | UC-12 | TC-65 |
| REQ-AUTH-005 | UC-12 | TC-66 |
| REQ-AUTH-006 | UC-12 | TC-67 |
| REQ-AVAIL-001 | UC-03, UC-05, UC-09, UC-17 | TC-10, TC-18, TC-25 |
| REQ-AVAIL-002 | UC-09, UC-16, UC-22 | TC-62 |
| REQ-BUILD-001 | UC-10 | TC-28 |
| REQ-CM-001 | UC-10, UC-21, UC-23 | TC-31 |
| REQ-COMP-001 | UC-10 | TC-29 |
| REQ-COMP-002 | UC-10 | TC-03, TC-29 |
| REQ-DATA-001 | UC-14, UC-15, UC-16, UC-19, UC-22, UC-24 | TC-46, TC-53, TC-63, TC-76, TC-77 |
| REQ-ENDPT-001 | UC-03, UC-17 | TC-09, TC-11 |
| REQ-ENDPT-002 | UC-03, UC-17 | TC-48 |
| REQ-ENDPT-003 | UC-17 | TC-47 |
| REQ-FUNC-001 | UC-01, UC-08 | TC-01, TC-23 |
| REQ-FUNC-002 | UC-01 | TC-02 |
| REQ-FUNC-003 | UC-01, UC-08 | TC-03, TC-04 |
| REQ-FUNC-004 | UC-03, UC-17 | TC-09 |
| REQ-FUNC-005 | UC-04, UC-13, UC-20 | TC-12 |
| REQ-FUNC-006 | UC-04, UC-14, UC-20 | TC-12, TC-13 |
| REQ-FUNC-007 | UC-04, UC-14, UC-20 | TC-14 |
| REQ-FUNC-008 | UC-06 | TC-19 |
| REQ-FUNC-009 | UC-05, UC-09 | TC-16 |
| REQ-FUNC-010 | UC-02 | TC-07 |
| REQ-FUNC-011 | UC-07 | TC-21, TC-22 |
| REQ-I18N-001 | UC-11, UC-18 | TC-45, TC-51 |
| REQ-I18N-002 | UC-11, UC-18 | TC-69 |
| REQ-I18N-003 | UC-11, UC-18 | TC-70 |
| REQ-INST-001 | UC-10 | TC-28 |
| REQ-INT-001 | UC-05, UC-08, UC-13 | TC-01 |
| REQ-INT-002 | UC-01, UC-08 | TC-01 |
| REQ-INT-003 | UC-01, UC-02, UC-06, UC-07 | TC-06, TC-21 |
| REQ-INT-004 | UC-03, UC-09, UC-17 | TC-10 |
| REQ-LITE-001 | UC-06 | TC-78 |
| REQ-LITE-002 | UC-06 | TC-79 |
| REQ-LITE-003 | UC-06 | TC-80 |
| REQ-MAINT-001 | UC-10 | TC-31 |
| REQ-ML-001 | UC-04, UC-15, UC-23 | TC-15 |
| REQ-ML-002 | UC-15, UC-23 | TC-60 |
| REQ-NETOPT-001 | UC-20 | TC-49 |
| REQ-NOTIF-001 | UC-18 | TC-50 |
| REQ-NOTIF-002 | UC-18 | TC-64 |
| REQ-NOTIF-003 | UC-18 | TC-74 |
| REQ-NOTIF-004 | UC-18 | TC-75 |
| REQ-NPROF-001 | UC-13 | TC-37 |
| REQ-NPROF-002 | UC-13 | TC-38 |
| REQ-OBS-001 | UC-02, UC-05, UC-06, UC-07, UC-08, UC-09, UC-13, UC-21, UC-22, UC-24 | TC-08, TC-17, TC-24 |
| REQ-ONB-001 | UC-11, UC-18 | TC-36 |
| REQ-OPS-001 | UC-21 | TC-57 |
| REQ-OPS-002 | UC-22, UC-23 | TC-58 |
| REQ-OPS-003 | UC-22 | TC-59 |
| REQ-PERF-001 | UC-04, UC-20 | TC-32 |
| REQ-PERF-002 | UC-06 | TC-20 |
| REQ-PERF-003 | UC-16 | TC-61 |
| REQ-POC-001 | UC-10 | TC-27 |
| REQ-PORT-001 | UC-10 | TC-30 |
| REQ-PREF-001 | UC-14, UC-15 | TC-39 |
| REQ-PREF-002 | UC-15 | TC-40 |
| REQ-PREF-003 | UC-15 | TC-41 |
| REQ-PREF-004 | UC-15 | TC-68 |
| REQ-PRIV-001 | UC-19 | TC-53, TC-76, TC-77 |
| REQ-PRIV-002 | UC-11, UC-15, UC-16, UC-19, UC-24 | TC-41, TC-54 |
| REQ-PRIV-003 | UC-19 | TC-76 |
| REQ-PRIV-004 | UC-19 | TC-77 |
| REQ-REL-001 | UC-01, UC-08 | TC-05, TC-23 |
| REQ-SEC-001 | UC-01, UC-02, UC-07, UC-09, UC-10, UC-24 | TC-06, TC-08, TC-26 |
| REQ-SEC-002 | UC-01, UC-02, UC-03, UC-10, UC-17 | TC-02, TC-04, TC-07, TC-11 |
| REQ-SEC-003 | UC-04, UC-05, UC-07, UC-24 | TC-17 |
| REQ-UX-001 | UC-11, UC-18 | TC-52 |
| REQ-UX-002 | UC-11, UC-18 | TC-71 |
| REQ-UX-003 | UC-11, UC-18 | TC-72 |
| REQ-UX-004 | UC-11, UC-18 | TC-73 |

## 10.4 Evidence record template

```markdown
Evidence ID: EV-YYYY-NNN
Requirement ID(s): REQ-...
Use case / test case: UC-... / TC-...
SRS version / source commit / build:
Platform / device / OS:
Configuration reference (non-secret):
Preconditions and input data:
Expected result:
Observed result:
Outcome: Pass | Fail | Blocked | Not run
Evidence link:
Privacy / secret-leakage check:
Tester / date:
Defect or corrective action:
```

# 11. Release lifecycle and operational readiness boundary (informative)

This chapter states the boundary between the SRS and future project/operational planning. It is not a product feature specification and does not assert that a production service, server fleet, support operation or monitoring platform has been deployed.

Detailed delivery schedules, staff assignments, infrastructure procurement, vendor comparisons, cost estimates, operational runbooks, incident response procedures and capacity models belong in separately controlled project, infrastructure and operations documents. They are not acceptance requirements in this SRS. Only a constraint that changes required product behavior or release acceptance may be retained as a requirement in Chapter 4.

The release verification procedure in UC-10 and the release-control requirements in §4.4 define the documentation and evidence expected when a build is later submitted for evaluation. System completion, execution of the tests in §10.2 and final review occur after implementation and are outside the scope of this SRS revision.

# 12. Release boundary and change control

Infrastructure procurement, server-count targets, vendor pricing, historical expenditure, regional rollout estimates and operating budgets are project/business-case material, not product requirements. They are intentionally excluded from this SRS and should be maintained in a separately versioned delivery and infrastructure plan. This SRS does not authorize procurement or claim that planned endpoints are deployed.

A change request to move a deferred capability into scope must identify the user need, affected requirement IDs, use cases, interfaces, data categories, privacy/security impact, dependencies, acceptance criteria, test cases, owner, target release and rollback/migration implications. The change is not effective until approved and incorporated into a versioned baseline.

# 13. Risks, dependencies and decision register

The register identifies decisions that affect applicability or pass/fail. A named individual and calendar due date are not invented where the project has not assigned them; the responsible role and decision gate are stated instead. Until a decision is approved, the listed safe default applies and the dependent capability remains disabled or pending.

| ID | Decision / risk | Impact | Required decision / evidence | Responsible owner role | Current default | Status / target gate |
|---|---|---|---|---|---|---|
| D-01 | Select first verified OS/tunnel implementation | OS lifecycle and permission differences affect connection correctness. | Name the target platform, tunnel implementation/version, permitted profile format and test device matrix. | Product owner + client/network engineering owner | No platform is release-approved; do not expose tunnel controls on an unqualified platform. | Open; before Core Release 1 platform commitment |
| D-02 | Select identity provider and account capability | Registration, sign-in, recovery, authorization and data rights depend on the provider contract. | Approve provider, account model, session/recovery/logout contract, role/ownership model and security review. | Product owner + service/security engineering owner | Account flows remain unavailable; no local-only authentication substitute. | Open; before any account-backed function is enabled |
| D-03 | Decide APIs and data stores | Remote interfaces add security boundaries and operational cost. | Select authoritative store per data class and approve interface schemas, auth, error and retention contracts. | Product owner + architecture/service owner | Core workflows remain local where specified; no unapproved remote dependency. | Open; before remote API/data-store integration |
| D-04 | Approve endpoint source and fleet ownership | Without authorized sources, no production catalogue/live health claim is supported. | Name source owner, endpoint regions, authorization evidence, mapping process and catalogue freshness policy. | Product owner + network operations owner | Use only explicitly configured authorized profiles/endpoints; no assumed operated fleet. | Open; before endpoint catalogue service is enabled |
| D-05 | Approve local/remote history, chat and retention policy | Unclear lifecycle creates privacy risk. | Approve data inventory, purposes, consent, retention, export, deletion and backup propagation. | Product owner + privacy owner | Local history remains optional/local; chat and remote history remain disabled. | Open; before any remote history/chat is enabled |
| D-06 | Approve AI provider and prompt context | Provider processing can transmit sensitive context. | Review provider terms, minimum prompt fields, consent, retention, access, cost and fallback. | Product owner + AI/security/privacy owners | AI assistant remains disabled; no tunnel secret or browsing payload is sent. | Open; before AI assistant enablement |
| D-07 | Approve predictive-preference signal policy | Inference can be unexpected without explicit boundaries. | Approve coarse signals, purpose, opt-in, minimum evidence, expiry, explanation and reset/withdrawal. | Product owner + privacy/recommendation owner | Inference remains disabled; declared preferences are distinct. | Open; before inference development/enablement |
| D-08 | Approve model evaluation and fallback gate | Unsupported accuracy or unsafe output undermines trust. | Approve task, evaluation set, metrics, baseline, threshold, model versioning and rollback. | Product owner + model-evaluation owner | Rule-based baseline only; unapproved trained model is not active. | Open; before a trained model is evaluated for release |
| D-09 | Approve performance and state-update targets | No owner-approved target means no formal objective pass/fail. | Review proposed p95 targets: recommendation response <= 2.0 s; adapter-event-to-visible-state <= 2.0 s. Approve device/workload/network, at least 30 samples, statistic, tools and timeout treatment for REQ-PERF-001 and REQ-REL-001. | Product owner + engineering/quality owner | Targets remain Proposed; reports are descriptive, not pass/fail, until approved. | Open; before SRS baseline approval and formal performance verification |
| D-10 | Confirm production regions, traffic policy and capacity | Availability, lawful operation and cost vary by provider/region. | Approve provider terms, regional deployment, capacity test, transfer/abuse policy and cost ceilings. | Product owner + network operations owner | No public production-region or global-availability claim. | Open; before production infrastructure is committed |
| D-11 | Assign incident and support responsibilities | Incidents otherwise lack an accountable response. | Name accountable roles, severity levels, alert routes, runbooks, credential rotation and recovery exercises. | Product owner + operations/security owners | No support/incident workflow is represented as active. | Open; before public production operation |
| D-12 | Define export/deletion across providers/backups | Partial deletion can leave copies in caches or backups. | Approve full data inventory, provider responsibilities, retention exceptions, completion criteria and request status. | Product owner + privacy/data owner | No account export/deletion completion claim until each store is covered. | Open; before account data-rights feature is enabled |
| D-13 | Approve recommendation input schema and freshness | Eligibility cannot be tested without a fixed mandatory set and freshness rule. | Approve mandatory fields, types/units, provenance, freshness limits, missing-value behavior, candidate eligibility and schema version. | Product owner + recommendation/engineering owner | Only fields defined in a signed schema may be used; unavailable fields are unknown and cannot be inferred. | Open; before recommendation acceptance is baselined |
| D-14 | Approve Network Boost comparison and success rule | An undefined comparison can produce misleading improvement claims. | Approve matched conditions, action list, metric set, at least 30 paired samples as a proposed minimum, exclusions, statistic and minimum meaningful improvement. | Product owner + network measurement/engineering owner | Network Boost remains deferred; results may be descriptive only and no improvement claim is made. | Open; before any Network Boost action or claim is enabled |
| D-15 | Approve optional-service timeout and retry profiles | Unspecified retry behavior can create retry storms or hold resources during a service outage. | For each optional remote service, approve numeric request timeout, maximum attempts, retry backoff intervals, circuit-breaker open duration and recovery probe policy; link the approved values to TC-62. | Product owner + reliability/engineering owner | No optional remote integration is enabled without a complete service-specific resilience profile. | Open; before any optional remote integration is enabled |

# 14. References

1. ISO/IEC/IEEE 29148:2018, *Systems and software engineering — Life cycle processes — Requirements engineering*. https://www.iso.org/standard/72089.html
2. ISO/IEC/IEEE 42010:2022, *Software, systems and enterprise — Architecture description*. https://www.iso.org/standard/74393.html
3. ovikrai, *SRS-Template-IEEE*. https://github.com/ovikrai/SRS-Template-IEEE
4. GitHub Docs, documentation for Markdown, Issues and repository version control. https://docs.github.com/
5. DēGlitch Software Requirements Specification v1.2 — Expanded Features and Cost Baseline, 26 October 2026.
6. Firebase documentation and security references; verify current platform behavior and security guidance before release.
7. Vendor terms, product/privacy policies, dependency licenses, platform API documentation and deployment-specific security references are recorded in the relevant design or delivery artifact.
8. W3C, *Web Content Accessibility Guidelines (WCAG) 2.2*, Success Criterion 1.4.3 and 1.4.11, for text and non-text contrast criteria. https://www.w3.org/TR/WCAG22/

# Appendix A. Change record

```text
Change ID:
Requested by / date:
Affected requirements and use cases:
Reason / user need:
Proposed change:
Impact on architecture, interfaces, data, security/privacy, tests and cost:
Compatibility / migration / rollback:
Decision and rationale:
Owner / decision date:
Version and evidence links:
```

# Appendix B. Peer-review correction coverage

This appendix maps the 44 findings received on SRS v1.4 to the corresponding v1.5 specification changes. The final disposition for each finding is **Accepted**. This is a document-correction coverage record only; it does not claim that the software has been implemented, that runtime tests have passed, or that security and platform verification are complete. Those activities belong to the later system-completion and final-review stage.

| Reviewer | Finding | Review concern | SRS v1.5 correction location | Disposition |
|---|---|---|---|---|
| Group C | E-01 | Release scope unbounded and contradictory | §1.2, §2.2–§2.3, §3.3, §4.12–§4.13, §5, §§11–13 | **Accepted** |
| Group C | E-02 | Priority scale mixed with applicability; Must dependencies invert | §4.12–§4.13; dependency register | **Accepted** |
| Group C | E-03 | Quality targets not measurable | §4.3, §4.12, D-09, TC-32, TC-23 | **Accepted** |
| Group C | E-04 | Requirement counts and traceability allocations contradict | Document Control, §4.12, §10.2–§10.3 | **Accepted** |
| Group C | E-05 | Ambiguous and unverifiable wording | §2.3, §§4.1–4.13, §5, §6, §10.2 | **Accepted** |
| Group C | E-06 | Untraced behavior and shall statements outside requirement tables | §4, §5, §§6–9, §10.2 | **Accepted** |
| Group C | E-07 | PDF expected-results column missing; placeholder test procedures | §10.2–§10.4; 80 test cases with expected results | **Accepted** |
| Group C | E-08 | Platform/provider/region decisions lack owners/status/defaults | §2.3, §4.12, §13, D-01–D-15 | **Accepted** |
| Group C | E-09 | Use cases boilerplate, inconsistent alternatives and bundled goals | §3.3–§3.4, §5, UC-01–UC-24 | **Accepted** |
| Group C | E-10 | Tunnel secret protection only Should / vague | §2.4, §4.1, §4.3, §4.12, §9.1, §10.2 | **Accepted** |
| Group C | E-11 | Project/process requirements written as product requirements | §4.4, §4.13, §5 (UC-10) | **Accepted** |
| Group C | E-12 | Actor lists, titles and diagrams inconsistent | §2.2, §3.3–§3.4, §5, context/use-case diagrams | **Accepted** |
| Group C | E-13 | Design leakage and inconsistent architecture/data diagrams | §3.1, §§7–8; companion Architecture Description | **Accepted** |
| Group C | E-14 | Undefined and overloaded terminology | §1.4, §§2–5, §§7–8 | **Accepted** |
| Group C | E-15 | Rationale/source/dependencies/state promised but absent | §3.2, §4.12, §10.3, Appendix C | **Accepted** |
| Group C | E-16 | Cost/procurement material out of SRS; Scenario B mismatch | §11–§13; detailed cost/procurement material excluded from the SRS | **Accepted** |
| Group C | E-17 | Localization matrix and Krio framework fallback unclear | §2.3, §4.10, §5 (UC-11/UC-18), TC-51, TC-69–TC-70 | **Accepted** |
| Group C | E-18 | PDF/source formatting defects | Document Control, TOC, tables, figures, captions and rendered output | **Accepted** |
| Team D | Finding 1 | REQ-PERF-001 lacks response threshold | §4.3, §4.12, D-09, TC-32 | **Accepted** |
| Team D | Finding 2 | REQ-REL-001 lacks state-update timing threshold | §4.3, §4.12, D-09, TC-23 | **Accepted** |
| Team D | Finding 3 | Baseline/TBD priority entries unresolved | §1.2, §4.12–§4.13, §13 | **Accepted** |
| Team D | Finding 4 | Chapter 6 quality objectives are narrative, not uniquely identified | §4.3, §6 | **Accepted** |
| Team D | Finding 5 | Traceability matrix missing/inaccessible | §3.5, §4.12, §10.3 | **Accepted** |
| Team D | Finding 6 | REQ-ML-001 approval owner unspecified | §4.5, §4.11, §4.13, D-08 | **Accepted** |
| Team D | Finding 7 | UC-11–24 diagram/template inconsistency | §3.3, §5, UC-01–UC-24 flow diagrams | **Accepted** |
| Team D | Finding 8 | UC-10 title and actor inconsistency | §3.3, §4.13, §5 (UC-10) | **Accepted** |
| Team D | Finding 9 | Generic preconditions for UC-11–24 | §5, UC-11–UC-24 | **Accepted** |
| Team D | Finding 10 | Main flows and alternate branches not linked | §5, UC-01–UC-24 alternate/failure flows | **Accepted** |
| Team D | Finding 11 | Conditional/vague steps in selected use cases | §4.1–§4.13, §5 | **Accepted** |
| Team D | Finding 12 | Architecture/ERD details belong in design document | §3.1, §§7–8; companion Architecture Description | **Accepted** |
| Team D | Finding 13 | Historical spend/server cost/delivery info outside SRS | §11–§13; cost/procurement estimates excluded | **Accepted** |
| Team D | Finding 14 | Unmeasurable requirement wording | §4.1–§4.13, §5, §6, §10.2 | **Accepted** |
| Team D | Finding 15 | No platform support matrix | §2.3, §4.2, §4.12, §10.2 | **Accepted** |
| Team D | Finding 16 | Lite Mode activity list absent | §4.2, §4.12, §5 (UC-06), TC-78–TC-80 | **Accepted** |
| Team D | Finding 17 | Network Boost conditions/samples/success undefined | §4.9, §5 (UC-20), D-14, TC-49 | **Accepted** |
| Team D | Finding 18 | Bundled requirements | §4.2, §§4.6–4.10, §4.13; decomposed behavior IDs | **Accepted** |
| Team D | Finding 19 | Localization matrix missing | §4.10, §5 (UC-18), TC-51, TC-69–TC-70 | **Accepted** |
| Team D | Finding 20 | Production footprint vs not-deployed scope contradiction | §1.2, §2.3, §3.3, §4.12, §§11–13 | **Accepted** |
| Team D | Finding 21 | Rationale/dependency fields missing | §3.2, §4.12, §10.3 | **Accepted** |
| Team D | Finding 22 | 62 vs 63 requirement count | Document Control, §4, §4.12, §10.3 | **Accepted** |
| Team D | Finding 23 | Actor list differs across sections | §2.2, §3.3–§3.4, §5 | **Accepted** |
| Team D | Finding 24 | Context diagram omits identity/notification/admin actors | §2.2, §3.1, §3.4, system-context diagram | **Accepted** |
| Team D | Finding 25 | Use-case titles differ between table and figure | §3.3, §5, UC-01–UC-24 flow diagrams | **Accepted** |
| Team D | Finding 26 | Lifecycle states defined twice inconsistently | §1.4, Appendix C | **Accepted** |

**Coverage total:** Group C — 18 Accepted; Team D — 26 Accepted; combined — 44 Accepted. Every finding uses the professor’s two-position disposition rule, and all 44 are recorded as Accepted. The detailed explanations of why a specific remedy was adapted remain in the original review-thread responses and the separate disposition clarification record.

# Appendix C. Status definitions

- **Planned:** included in scope but implementation has not been evidenced.
- **Implemented:** code/configuration exists; acceptance is not yet implied.
- **Tested:** a recorded test has executed and has an outcome; this status alone does not mean the acceptance criterion passed.
- **Verified:** the requirement or test has passed its defined verification criteria for the recorded configuration, with a reviewable result and evidence.
- **Verified for release:** the requirement has been verified and its evidence accepted for a named release configuration; all applicable release gates and known limitations have been dispositioned.
- **Specified:** the requirement text, acceptance criterion, applicability and verification method have been defined in the SRS. Specified does not imply implemented, tested or verified.

A specification describes required product behavior. It does not, by itself, demonstrate that production infrastructure, an identity provider, an AI service, a custom trained model or any particular platform integration has been deployed. Every production claim must be backed by release-specific evidence.