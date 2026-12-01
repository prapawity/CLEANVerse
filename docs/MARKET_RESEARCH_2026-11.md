# Market research: storage cleanup flow and feature direction

Research date: 2026-11-30. Status: proposal for discussion, not a product decision or a claim that features are implemented. Research is based on public documentation, not hands-on testing, interviews, market share or measured performance. Vendor versions, pricing and platform policies can change. Sources describe vendor behavior; recommendations and hypotheses below are our synthesis.

## Owner clarification: developer cleanup is the core job

The owner clarified that CLEANVerse should help developers actually reclaim space from local dependencies and other generated material that can be fetched or built again, with enough context to delete confidently. This clarification supersedes the earlier general-storage positioning and priority order below where they conflict. The product outcome is **review and clean developer artifacts**, not only discover them. Existing safety rules and the platform validation gate still apply; they are implementation requirements for reaching that outcome, not a reason to define the product as permanently read-only.

### Proposed primary flow

1. **Find developer storage:** Home offers one clear scan action with visible project roots and separate global-cache scope; choose folders and exclusions, cancel, and see incomplete results. Expand discovery across authorized roots, not silently across an entire device.
2. **Review by project:** Group candidates by project and ecosystem, sort by observed size, show path, kind, modified date (not last used), project marker and detection confidence. Show generated build outputs separately from project dependencies and shared caches. Each row explains the impact, possible network/authentication need and how the developer can restore it; present a suggested restore command only when tool and package manager can be identified reliably, otherwise say unknown. Do not run restore automatically.
3. **Select explicitly:** Start with nothing selected. Users choose individual candidates or explicitly select a group after seeing its contents and implications. Exclude source, lockfiles, credentials, archives, volumes and unrecognized data from generic cleanup. Never describe an entire class as guaranteed safe merely because its folder name matches.
4. **Review and clean:** Show the exact selected items, their project, size, cleanup method, recovery limitations and rebuild impact. Recheck identity, exclusions, active-use signals and eligibility immediately before execution; skip uncertain or changed items. Confirm explicitly. Use a validated native Trash operation where available and never silently switch to permanent deletion. Show per-item success, failure and skipped reasons, and measured free-space change separately from logical item size.
5. **Resume development:** Show recovery guidance appropriate to each project, including that private registries, unavailable package versions, locally edited dependencies or network access may prevent a clean reinstall. Do not promise an exact restoration without evidence.

### Candidate boundaries and evidence

| Category | Examples | Decision and impact |
| --- | --- | --- |
| Project-local dependencies | `node_modules`, `Pods` with project markers | Highest-value candidate for a focused first cleanup slice. Project association and package manager must be verified; user may have edited installed files. `npm ci` requires an appropriate lockfile and removes existing `node_modules`; it can run project lifecycle scripts, so it is guidance rather than a universal safe restore command. [npm ci](https://docs.npmjs.com/cli/commands/npm-ci/), [npm scripts](https://docs.npmjs.com/using-npm/scripts.html/) |
| Project-generated state and build outputs | `.dart_tool`, Rust `target`, Gradle build output | Separate by tool and marker; build regeneration may take time or need a network. A `build` directory is not sufficient proof that all its contents are disposable. Gradle supports custom build directories. [Gradle directory layout](https://docs.gradle.org/current/userguide/gradle_directories.html), [Dart pub get](https://dart.dev/tools/pub/cmd/pub-get) |
| Shared tool caches | npm, Dart/pub, Gradle, pnpm stores | Shared across projects, may support offline builds or private artifacts; explain reach and prefer the tool's documented management mechanism after a separately reviewed design. npm says its cache is self-healing and clearing it is generally unnecessary except for space. [npm cache](https://docs.npmjs.com/cli/commands/npm-cache/), [Dart pub cache](https://dart.dev/tools/pub/cmd/pub-cache) |
| Docker | Build cache, images, containers, volumes | Separate workflow with actual active Docker context and precise target. `docker system prune` reaches more than build cache; volumes may hold unique data. Do not offer a generic all-inclusive clean as the first action. [Docker prune](https://docs.docker.com/reference/cli/docker/system/prune/) |
| User data and releases | Source, lockfiles, Xcode archives, simulator data, databases, credentials | Exclude from generic dependency cleanup; handle only under a separately designed, explicit workflow. |

### Revised delivery order

- **First:** reconcile current app behavior and docs, audit existing removal paths, then validate discovery and review for project-local dependencies with temporary fixtures and named desktop platforms. Specify allowlists, identity checks, nested project behavior, symlink/hard-link handling, inaccessible files, active tools and Trash outcomes. A single ecosystem with reliable project association is a sensible first vertical slice; choose it based on observed user projects rather than guessing.
- **Next:** enable actual reviewed recoverable cleanup for the validated slice, with explicit confirmation and per-item outcomes; this delivers the owner's intended result. Validate recovery and behavior on each supported filesystem. Do not use destructive tests on personal files.
- **Then:** expand to additional ecosystems, tool-specific global-cache management and independently designed Docker cleanup. Progressively cover custom paths and shared stores; keep uncertain candidates visible but not actionable until verified.
- **Later:** optional scheduled reminders and richer project insights, only after the core cleanup works. Do not schedule or remove automatically.

The scan/review/cleanup interaction should be tested against realistic synthetic projects: multiple projects using one store, private or missing packages, local dependency edits, active builds, nested projects and inaccessible locations. Measure whether participants can identify what will be removed, its consequences and how to resume work, not only how quickly they click Clean.

## Executive recommendation

Position CLEANVerse around **understanding storage and making an informed choice**, with an optional developer-storage specialty. Keep one clear start and concise findings; make the scope, completeness, meaning of bytes and the next action explicit. Prioritize a trustworthy read-only journey and platform-specific validation before broadening cleanup. Do not import competitors' automatic selection, permanent deletion or bundled security claims into this proposal.

The strongest opportunity is a single path from “where did my space go?” to “I understand this specific item and my options”, including developers' rebuild costs. This is a hypothesis, not demonstrated demand or evidence that competitors lack these capabilities.

## Baseline and discrepancy to resolve first

- [PRODUCT.md](PRODUCT.md) defines a read-only first milestone with selected content, largest files, exact duplicate candidates, limitations and cancellation; removal is a later gated milestone. [PRODUCT_FLOW.md](PRODUCT_FLOW.md) describes a Home scan, findings, Storage, Cleanup, Apps and Developer areas, and says every removal control is disabled.
- [ROADMAP.md](ROADMAP.md) also reports cleanup, permanent-removal modes, tool commands and a macOS uninstaller as done. A narrow source inspection confirms that `apps/cleanverse/lib/src/features/cleanup/removal_dialog.dart` contains permanent-removal choices and that `apps/cleanverse/lib/src/data/removal.dart` contains deletion code. This is evidence of code paths, not a full runtime or safety audit. `apps/cleanverse/README.md` still describes the desktop preview as read-only.
- Before a release or product promise, reconcile these conflicting documents against actual UI reachability, supported platform behavior and safety tests. Treat existing destructive paths as requiring a separate audit; this research does not approve them or assert a vulnerability.

## Competitive landscape

| Product / baseline | Documented flow or feature | Product implication |
| --- | --- | --- |
| [CleanMyMac Smart Care](https://macpaw.com/support/cleanmymac/knowledgebase/smart-care) | One scan combines multiple modules into reviewable tasks; some cleanup and threats are selected automatically. Its [large-files flow](https://cms-static.macpaw.com/support/cleanmymac/knowledgebase/large-and-old) lets users choose scope, review and filter; it says those files are not preselected and its current removal bypasses Trash. | Summary → category review is useful. Maintain zero preselection for personal content; clearly communicate the actual removal mode if ever enabled. |
| [DaisyDisk](https://web.daisydiskapp.com/guide/disks-overview) | Volume overview → scan volume/folder → drill down map. Its [Collector](https://web.daisydiskapp.com/guide/deleting-files) holds a reviewable selection before permanent deletion. Snapshots can delay free-space gains. | Offer a clear scope and review list; accessible list and keyboard navigation should remain first-class. Collector is an interaction reference, not a recommendation for permanent deletion. |
| [Czkawka/Krokiet](https://github.com/qarmin/czkawka/blob/master/instructions/Instruction_Krokiet.md) | Separate tools and duplicate match methods; full-content hash is the default. [FAQ](https://github.com/qarmin/czkawka/blob/master/instructions/FAQ.md) documents prehash/full-hash stages, hard-link handling, cache and limitations. | Distinguish size candidates from content-hash matches; expose incomplete scan and hard-link limitations. Similar images need a separate, explicitly approximate workflow. |
| [Windows Storage Sense](https://support.microsoft.com/en-us/windows/experience/storage-filemanagement/manage-drive-space-with-storage-sense) | OS settings offer automated management and explicit options for Downloads and cloud content. | Built-in tools already cover baseline cleanup; link users to relevant OS tools where they are better suited, and explain cloud/offline consequences. Avoid automatic cleanup in current scope. |
| [macOS Storage](https://support.apple.com/en-az/guide/mac-help/sysp4ee93ca4/27/mac/27) | System recommendations distinguish cloud/offline storage and let users decide which optimization to use. | Explain local versus cloud status and avoid treating online-only logical size as freeable local bytes. |

No pricing or popularity ranking is included: offers and adoption data need a separate dated, region-specific study. We have not verified competitor behavior in the running products, accessibility, or every edition.

## Proposed user journey

1. **Home / choose scope.** Default to the user's home folder only where supported; visibly state the path/scope and which separate cache locations will be checked before starting. Offer “Choose folder” and explain that scan is read-only. Ask for access at the point of use, with a useful limited-access path if denied. Do not imply whole-device coverage.
2. **Scan / understand progress.** Show stage and observed count or bytes where measurable, not fabricated percentage or time. Give Cancel; retain usable partial results and state which stages/locations were skipped, denied, capped or cancelled. Distinguish a failed module from an empty module.
3. **Results / choose an outcome.** Show a small number of actionable findings: biggest files, folders, duplicate candidates, developer storage when found. Each card identifies its scope, scan status, the meaning of its number and one review action. Do not add category totals together if scopes overlap. Offer a clear empty state and retry for incomplete areas.
4. **Review / understand an item.** Show name, path, logical size, modification date labelled as such, reason for inclusion and limitations; search/sort, reveal in native file manager, and preview when safe and supported. For duplicates show a group and match basis, all accessible copies, and missing/omitted results. Nothing is selected by default.
5. **Future action / explicitly review.** Only after the product and platform safety gates: selected items → detailed review with per-item destination and consequences → explicit confirmation → per-item outcome and recovery instructions. Revalidate changed files and protected copy before execution; skip unsupported or uncertain operations, never silently fall back to permanent deletion. This is a future design, not permission to enable removal.
6. **Afterward.** Report moved-to-Trash and verified free-space change separately; do not present selected logical bytes as savings. Refresh only when measured and show why snapshots, hard links, cloud placeholders and Trash can make figures differ.

Suggested navigation: Home, Storage (Files / Folders / Duplicates), Cleanup, Apps where supported, Developer, Settings. Preserve the current simple menu until usability testing demonstrates a better arrangement; don't add new top-level destinations for every scanner. Sample data should remain discoverable before granting access.

## Prioritization and acceptance criteria

| Priority | Proposal | Outcome and testable acceptance criteria | Dependencies / trade-offs |
| --- | --- | --- | --- |
| P0 | Reconcile actual behavior, docs and safety boundary | Trace each cleanup/uninstall/command entry point to execution and supported OS; record what is enabled, confirmation, recovery, tests and unresolved risks. Align user-facing claims and milestone docs with owner decision. | Separate safety review; no behavior change is authorized by this research. |
| P0 | Honest scan scope and completeness | Before scan identify scope; after scan show completed/partial/cancelled/denied/capped and actionable retry or limitations per module. Validate cancelled, empty and permission-denied cases. | Requires consistent status model across scan adapters. |
| P0 | Understandable sizes | Label logical sizes and avoid summing overlapping categories; never claim reclaimable bytes unless measured and supported. Test hard links, partial scans and differing volume results with fixtures. | Physical allocation is platform-specific; defer estimates until validated. |
| P1 | Files and folders review | Users can find a large item, identify location and modified date, navigate folder hierarchy, search, sort and reveal it; 200% text and keyboard support. | Preview and reveal need native capability checks; do not open or download cloud content implicitly. |
| P1 | Exact duplicate review | Group by verified full-content match, show scope, count and incomplete status; keep selections empty. Explain limits including hard links, caps and file changes. | Existing implementation caps file matching; correctness and identity validation before any removal. |
| P1 | Developer storage explanations | Show tool/project, discovery reason, last modification, likely rebuild/download impact and uncertainty; link to official tool guidance where appropriate. | Validate cache locations and active-project protections on each OS; no new destructive commands as part of this proposal. |
| P2 | Accessible visual storage map | Prototype a map alongside the list, compare completion time, errors and keyboard/screen-reader access. Ship only if it improves comprehension without losing the list. | Costs complexity and risks misleading size comparisons; validate after the basic journey. |
| P2 | Opt-in local comparison | Compare only compatible completed scans of the same scope; disclose stored path/size data, retention and deletion. Mark changes as observed logical size, not causal proof. | Existing roadmap reports an implementation; confirm behavior and privacy before relying on it. |
| Later | Recoverable actions, app uninstall, cloud and similar media | Separate platform designs, threat review and tests; similar media is never labelled exact. | High risk, permissions, sync and platform differences. Malware scanning and automatic cleanup require separate product decisions. |

## Prototype and research plan

**Questions.** Can a new user explain what is scanned? Can they find a large file without mistaking its size for guaranteed savings? Can they distinguish exact matches from lookalikes? Can a developer decide whether a cache is worth rebuilding? Do users understand what remains unscanned?

**Study.** Conduct moderated usability sessions with a small purposive sample of everyday desktop users and developers, including keyboard and assistive-technology users. Use synthetic data only. Compare current Home → Storage with a scope/status-first prototype; give the same tasks and counterbalance ordering. A small qualitative sample identifies problems, not market prevalence.

**Tasks and measures.** (1) Find a large download and explain its location and size; (2) inspect a duplicate group and identify a copy to keep without actually deleting; (3) explain a denied-folder partial scan; (4) identify a developer cache and its rebuild implications; (5) explain why moving to Trash may not free space. Record task completion, time, wrong interpretation, unsafe selections, accessibility blockers and confidence. Set numerical success thresholds before testing; do not invent baseline metrics.

**Edge-case validation.** Exercise cancellation, permission denial, external/network volume, cloud placeholder, symlink, hard link, concurrent changes, very long path, 200% text and keyboard/screen-reader navigation on named OS versions. Use temporary fixtures; never test deletion on personal files. For future actions validate actual recovery and failure results per platform, including cloud sync.

**Decision gate.** First resolve the baseline discrepancy, then prototype and test P0/P1. Rank observations by severity and frequency; revise the flow and roadmap only after evidence and explicit product decisions. Record untested devices and versions.

## Source notes and limitations

Sources accessed 2026-11-30 are linked in the comparison table. Vendor documentation is primary evidence of advertised/documented flow, not independent proof of safety or measured performance. Windows and macOS built-ins are included as substitutes; the selection is directional, not an exhaustive market census. Policies and operating-system behavior must be rechecked immediately before release; see [RESEARCH.md](RESEARCH.md) for the existing platform source matrix. No screenshots, proprietary assets, personal scan data, user interviews or telemetry were collected.
