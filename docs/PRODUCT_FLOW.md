# Product flow and information architecture

Status: 2026-11-22. Describes the implemented desktop Flutter flow and the reference products it was compared against. Researched 2026-11-22; verify vendor behavior again before relying on it.

## Reference products

| Product | Pattern worth learning from | What CLEANVerse does differently |
| --- | --- | --- |
| CleanMyMac (macOS) | One primary scan ("Smart Care") produces a summary of tiles; each tile opens a category review. Sidebar modules (My Clutter, Space Lens) give direct access. Large & Old Files shows files of 50 MB or more and never auto-selects. | No automatic junk cleaning, malware or "performance" tasks. Nothing is selected or removed. |
| DaisyDisk / GrandPerspective (macOS) | Visual storage map with drill-down into folders, largest first. | Uses a proportional bar plus a labelled list (accessible, works at 200% text) rather than a sunburst. |
| WinDirStat / WizTree / TreeSize (Windows) | Directory list sorted by size, file-type statistics, very fast scanning. | Scans a chosen folder only, not whole drives; no MFT access or elevation. |
| StorageRadar and similar | Review-first cleanup with developer-cache awareness. | Developer area keeps review-only plans; Move to Trash stays disabled. |

Common expectations across these tools: a single obvious "Scan" starting point, real progress, a summary in plain sizes, drill-down from big to small, filters for size and age, and a review step before any action.

## Developer cleanup update (2026-11-30)

Developer is the core cleanup destination: scan the home folder or choose a project root, inspect detected project folders and restore guidance, explicitly select individual eligible items, review the paths and impacts, and confirm a Trash-only operation. The app rechecks directory identity and project markers and reports individual outcomes before rescanning. Shared caches remain visible but are not selectable in this project cleanup flow; their separate tool-specific actions are unchanged. Identity detection uses device/inode and is restricted to the macOS home volume; candidates on other systems or volumes, or where identification fails, cannot be selected. File changes inside a directory need not change its own modification time. Checks do not establish that a project is inactive or free of local edits, and the check-to-action race remains. Scans and results can be partial and sizes may overlap.

This is experimental, not release validation. Native recovery on external/network/cloud volumes, Windows/Linux behavior, process detection, and screen reader/native layout checks remain outstanding. The historical flow below includes other existing cleanup paths and must not be read as a claim that all removal controls are disabled.

## Implemented flow (redesign 2026-11-23, see `UX_REDESIGN.md`)

```
Home ── Scan now (home folder, no picker; junk check in parallel) ──▶ one progress view, Cancel keeps partial
  │        "Choose another folder…" is a quiet secondary link
  ▼
Findings, biggest first, one action each:
  Junk you can clean up ........ Clean up
  Your biggest files ........... Storage (Biggest files | Folders | Duplicates)
  Developer storage ............ Developer (Pro tools)
  What grew since <date> ....... Storage → Folders (history opt-in)
  Apps you no longer use ....... Apps (macOS)
Settings → Try with sample data (former Example scan)
```

Menu: Home, Developer, Clean up, Storage, Apps (macOS), Settings. One `FolderScanViewModel` feeds Home and Storage; pages own their scrolling with lazy lists and pinned selection bars.

## Clean up interaction update (2026-11-30)

Clean up automatically checks known locations one at a time, displays real location and file counts, and offers **Stop and review checked locations** while scanning. Cancelling keeps only completed measurements and clearly marks the results incomplete. Categories and their selection boxes are visible immediately when results are ready; no location is selected automatically. Users select a category or expand it to choose locations, then review and confirm before cleaning. Cleanup results appear before the follow-up scan begins. A direct link opens Developer for project dependencies. Cancellation is cooperative and can wait for a filesystem operation to finish.

## Rules carried into the UI

- Nothing is pre-selected. Some desktop cleanup controls are enabled after confirmation; project cleanup is restricted as described above (see `SAFETY.md`).
- "Old" uses modification time and says so; it is not a last-opened date.
- Sizes are labelled as logical; no reclaimable-space or savings estimates.
- Partial or cancelled scans show a caution callout on each affected page.
- Changing scan options clears results, and the UI says so.

## Next steps

1. Verify the redesigned layout on real Windows, macOS and Linux builds, at 200% text and with a screen reader; measure a real home-folder scan.
2. Persist exclusions and options (explicit opt-in).
3. Add an interactive treemap for Space Lens once the list version is validated.
4. Design the recoverable Move to Trash flow (per-item outcomes, keep-one-copy guard for duplicates) before enabling it.

Sources: [CleanMyMac large & old files](https://macpaw.com/support/cleanmymac/knowledgebase/large-and-old), [CleanMyMac free up more space](https://macpaw.com/support/cleanmymac/knowledgebase/free-up-more-space), [Space Lens revamp](https://macpaw.com/news/cleanmymac-space-lens-revamp), [DaisyDisk alternatives](https://macpaw.com/reviews/daisydisk-alternatives), [Disk cleanup tools 2026](https://worldmetrics.org/best/disk-cleanup-software/), [CleanMyMac alternatives](https://storageradar.chama.pro/blog/best-cleanmymac-alternatives-for-mac-2026).
