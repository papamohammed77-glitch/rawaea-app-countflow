## 2026-12-19 — Recovery of direct unknown branch/shelf context migration source

Live project: `rawaea-staging` (`hfzznsiprnwkpayskzhu`).

| Live ledger version | Live ledger name | Recovered source |
|---|---|---|
| `20261211214853` | `20261211231900_countflow_direct_unknown_context_entries_v1` | `20261211214853_countflow_direct_unknown_context_entries_v1.sql` |

The exact single SQL statement was recovered from `supabase_migrations.schema_migrations.statements[1]`. It replaces `counting_private.set_count_entry_unit_factor()` and `counting_private.guard_unknown_count_entry_scope()` to permit zero-quantity branch/shelf context markers while enforcing active session, active Counter membership, registered device, and session/assignment subtree scope.

The file is named with the **already-applied ledger version** (`20261211214853`), not the different time prefix embedded in the ledger `name`. This is intentional so the recovered source maps to the existing applied version rather than appearing as a new migration. Its SQL body was checked against the exact live ledger statement.

**Source recovery only. Do not apply/replay this file on the initialized staging database.** The live ledger already contains this version. Its `rollback` field is NULL; no rollback SQL has been fabricated. No database writes, schema changes, or QA data were performed during recovery.

The direct Counter REST/JWT path remains a separate open test: the existing `tests/countflow-direct-unknown-entry-rollback.sql` uses `count_record_unknown_entry` RPC, whereas the Counter source inserts directly through PostgREST.

---

## 2026-12-14 — Platform Owner DELETE access to the global catalogue

Live project: `rawaea-staging` (`hfzznsiprnwkpayskzhu`).

Applied migration ledger:
- Version: `20261214172742`
- Name: `countflow_platform_owner_catalog_product_delete_v1`
- Source: `20261214172742_countflow_platform_owner_catalog_product_delete_v1.sql`

The migration adds the authenticated Owner-only DELETE route for `public.count_catalog_products`:
- RLS remains enabled.
- Policy `Owner delete catalog products` is `FOR DELETE TO authenticated USING (counting_private.is_platform_owner())`.
- Table DELETE is granted to `authenticated`; RLS remains the row-level authorization boundary. No DELETE is granted to PUBLIC/anon and no service_role route is used.
- Existing column-level `SELECT(id)` privilege was sufficient for the targeted delete predicate; no wider SELECT grant was added.

The policy was used to remove the one trigger-created QA global catalog master after its project-scoped `count_products` reference was removed. The associated QA project, session, entries, expected balance, location, members, device, assignment and barcode identifier were also cleaned. A scan over 113 public base tables returned zero `QA_P2_` rows.

The migration is applied on staging and its exact SQL is tracked in this directory. Do not reapply blindly to an already initialized database.

---

## 2026-12-11 — Pending field-intake visibility in Counter My Log and Supervisor

This is a UI-only integration over the existing LVE-847 contract; no database migration or permission change was made.

- Counter `countflow.html`: the existing `سجلي` summary now includes the current member's own server-saved pending intakes, filtered by project, selected session and member ID, alongside the pre-existing local offline queue status. Unknown entries remain read-only and explicitly excluded from approved totals until the reviewer resolves them.
- Team supervisor `Countflow-supervisor.html`: the Today cockpit shows pending site/shelf/product captures for the currently selected session only, with original counter/device/time/quantity/unit/context and resolution state. Unknown records use yellow/red styling; duplicate detection remains separate.
- Reviewer `countflow-control.html`: remains the sole UI for linking/creating entities and approving pending records. Supervisor read-only visibility does not grant `count.pending.resolve`; auditor does not gain `count.entry.create`.
- Existing RLS policies already allow the counter to read its own rows and team supervisors with `team.manage` to read project pending rows. No policy, grant, function or role changed.
- Browser Unit/E2E additions are in `tests/unit/countflow-quality.test.mjs` and `tests/e2e/smoke.spec.ts`. CI must be checked on the commit containing those code/test changes.
- No persistent Supabase QA data was created; UI fixtures are in Playwright browser mocks.

---

The latest successful code verification was run against commit `c1cfb96cc1c5882939d1508c3192a16e41186fab`:
- CountFlow quality gate run `48645235785`: 271 source/unit PASS, 48 Playwright PASS, 4 protected-secret tests skipped; SUCCESS.
- CountFlow Counter Quality run `48645235479`: 271 source/unit PASS, 46 Playwright PASS, 5 protected-secret tests skipped; SUCCESS.
Deno type-check, XLSX/source validation, Cloudflare Pages build and public production shell parity passed. Field scanner/camera acceptance remains a separate unverified operational test.

## 2026-12-10 — LVE-847 Unknown field intake and delayed approval

Live project: `rawaea-staging` (`hfzznsiprnwkpayskzhu`). CountFlow only.

Unknown site/branch, shelf and product barcodes are accepted as append-only field intakes. Records preserve the raw scan, original counter, device, timestamp, quantity, raw unit and hierarchy context. Pending quantities are excluded from approved count totals.

The auditor resolves dependencies in order. The server-side approval resolver verifies the original counter's final shelf assignment, links or creates actual entities, registers project-scoped barcode aliases and appends one count entry attributed to the original counter. The raw unit remains immutable; `approved_unit` is separately validated, stored in the resolution ledger and used for final count conversion. Session lifecycle blocks `review` and `completed` while an intake is unresolved.

### Applied migration ledger — reconciled on staging; do not replay blindly
| `20261210193935` | `countflow_pending_intake_capture_resolution_lve_847` |
| `20261210194645` | `countflow_pending_intake_assignment_scope_direction_fix_v1` |
| `20261210195856` | `countflow_pending_intake_legacy_product_barcode_alias_v1` |
| `20261210200006` | `countflow_pending_intake_known_site_navigation_scope_v1` |
| `20261210200037` | `countflow_pending_intake_resolved_shelf_descendant_scope_v1` |
| `20261210200310` | `countflow_pending_intake_auditor_atomic_count_entry_v1` |
| `20261210200645` | `countflow_pending_intake_product_alias_all_resolution_paths_v1` |
| `20261210200754` | `countflow_pending_intake_alias_direct_access_deny_v1` |
| `20261210201029` | `countflow_pending_intake_shelf_parent_selection_v1` |
| `20261210201607` | `countflow_pending_intake_lifecycle_barrier_v1` |
| `20261210202239` | `countflow_pending_intake_approved_unit_override_v1` |

### Current-schema reference
`20261210_countflow_pending_unknown_intake_current_snapshot.sql` is a cumulative schema/function reference, not a numbered migration or an executable update for an already initialized database.
The applied source for the final approval-unit migration is tracked at `20261210202239_countflow_pending_intake_approved_unit_override_v1.sql`. It is already applied on `rawaea-staging`; do not reapply it there.

### Verification artifacts
- `tests/countflow-pending-intake-rollback.sql`: rollback-only server tests for capture, idempotency, no early posting, auditor-only approval, original-counter attribution, raw/approved unit split, aliases, subtree scope, shelf parent and lifecycle barrier.
- `tests/unit/countflow-quality.test.mjs`: source contracts for unknown intake, queue order, aliases, monitor, duplicate marker and approved-unit split.
- `tests/e2e/smoke.spec.ts`: counter offline → reconnect and monitor branch → shelf → product approval sequences.

---

## 2026-12-10 — LVE Assignment subtree and authenticated RLS/Storage integration

Live project: `rawaea-staging` (`hfzznsiprnwkpayskzhu`). CountFlow scope only.

The following live migrations were reconciled against `supabase_migrations.schema_migrations` and their SQL sources are tracked in this repository:

| Version | Applied migration | Source |
|---|---|---|
| `20261210121353` | `countflow_counter_assigned_subtree_scope_v1` | `20261210121353_countflow_counter_assigned_subtree_scope_v1.sql` |
| `20261210121827` | `countflow_assignment_overlap_serialization_v1` | `20261210121827_countflow_assignment_overlap_serialization_v1.sql` |
| `20261210123549` | `countflow_counter_entry_image_rls_scope_v1` | `20261210123549_countflow_counter_entry_image_rls_scope_v1.sql` |
| `20261210124152` | `countflow_counter_authenticated_invoker_helpers_v1` | `20261210124152_countflow_counter_authenticated_invoker_helpers_v1.sql` |
| `20261210175414` | `countflow_break_counter_rls_recursion_v1` | `20261210175414_countflow_break_counter_rls_recursion_v1.sql` |
| `20261210175859` | `countflow_entry_returning_rls_predicate_v1` | `20261210175859_countflow_entry_returning_rls_predicate_v1.sql` |
| `20261210180531` | `countflow_revoke_obsolete_entry_read_helper_v1` | `20261210180531_countflow_revoke_obsolete_entry_read_helper_v1.sql` |
| `20261210180827` | `countflow_hierarchical_shelf_image_storage_v1` | `20261210180827_countflow_hierarchical_shelf_image_storage_v1.sql` |

These are source copies for migrations already applied to staging. Do not reapply blindly; reconcile the live migration ledger first.

### Rollback suites
- `tests/countflow-authenticated-counter-rollback.sql`: **9/9 PASS** under the real `authenticated` role.
- `tests/countflow-completed-results-rollback.sql`: **5/5 PASS** through pause, queue acknowledgment, reconciliation, review, completion and device revocation.
- `tests/countflow-hierarchical-storage-rollback.sql`: **5/5 PASS** for descendant shelf photo upload, sibling-scope denial, evidence upload, and historical image read after completion/revocation.

All three files were fetched from Git and executed against staging; each finishes with ROLLBACK. Post-run checks returned zero QA rows and Storage objects.

### Final contract
An assigned location grants its own node and descendants within the operation root; ancestors are navigation-only; siblings/out-of-operation nodes are excluded. A container cannot be used as a final count shelf. Parent/child assignment overlaps are rejected server-side under transaction advisory lock. Counter entry/evidence/shelf image RLS and Storage policies use the same hierarchical assignment helpers. Completed sessions remain historically readable for done assignments after device revocation.

Main execution report: `Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-10-ASSIGNMENT-SUBTREE-INTEGRATION.md`.

---

## 2026-12-08 — LVE-845 Supervisor assignment rotation

Tracked source: `20261208000226_countflow_supervisor_team_rotation_v1.sql`.

Live Supabase migration ledger:
- Version: `20261208000226`
- Name: `countflow_supervisor_team_rotation_v1`

The migration adds `public.count_rotate_session_member(uuid,uuid,uuid,text,uuid)` for supervisor-only `pause`, `resume`, and `replace` actions at one operation/location assignment scope. It requires an authenticated actor with both `team.manage` and `operation.manage`, validates active count-capable replacement members and overlapping scopes, and updates assignment/team snapshots in one transaction. It never deletes assignments or count entries. The function is SECURITY DEFINER with an empty search_path; EXECUTE is granted only to authenticated, with PUBLIC, anon and service_role revoked.

Read-only verification file: `tests/countflow_supervisor_rotation_rpc_acl.sql`. It checks function existence, SECURITY DEFINER, empty search_path, the permission/history guards, and EXECUTE ACLs using catalog metadata only. It was executed successfully against `rawaea-staging`.

Transactional behavior was also tested against the live schema using `QA_LVE845` session/location/team/assignment fixtures inside explicit BEGIN/ROLLBACK transactions. Operation-wide and location-scoped replacement, plus pause/resume and team-snapshot transitions, passed. Post-rollback catalog/data checks confirmed zero QA sessions, locations, teams, assignments, or snapshots remain. No persistent operational rows were changed.

# CountFlow database migrations

## 2026-11-28 — LVE-793 CountFlow foreign-key index coverage

Tracked source: `20261128000731_countflow_fk_performance_indexes_v1.sql`.

Live Supabase migration ledger:
- Version: `20261128000731`
- Name: `countflow_fk_performance_indexes_v1`

The migration adds 12 non-unique B-tree indexes to the child-side assignment/team/queue foreign-key columns in CountFlow only. It does not alter table rows, constraints, RLS, grants, RPC bodies, or ERP objects. The change was first rehearsed inside an explicit transaction and rolled back; a post-rollback catalog query confirmed zero persisted rehearsal indexes. The permanent migration was then applied once through the Supabase migration tool.

Read-only verification file: `tests/countflow-fk-indexes-verify.sql`. It verifies all 12 exact index definitions and that every public CountFlow base table has RLS enabled with at least one policy. It creates no fixtures and changes no data. The test was executed successfully against `rawaea-staging`: 37/37 CountFlow tables passed; 12 expected indexes were present.

The Supabase Performance Advisor no longer reports an unindexed foreign key on a CountFlow table. Its remaining 19 findings belong to other public tables outside this repository's CountFlow scope and must not be remediated by this project.


Live project: Supabase rawaea-staging (hfzznsiprnwkpayskzhu). Scope is CountFlow objects only.

## Selected SQL migration sources documented here (18 entries; 41 SQL files tracked at LVE-749)

1. 20261119190750_countflow_revoke_unsafe_anon_and_ddl_privileges.sql
2. 20261119191119_countflow_reconciliation_approved_recount_override_v1.sql
3. 20261119191232_countflow_unit_conversion_snapshots_and_effective_totals_v1.sql
4. 20261119191603_countflow_remove_exposed_security_definer_helpers.sql
5. 20261119191833_countflow_automatic_anomaly_alerts_v1.sql
6. 20261119191854_countflow_fix_repeat_alert_uuid_aggregate.sql
7. 20261119192509_countflow_approval_requires_all_positions_counted.sql
8. 20261119192958_countflow_live_kpi_and_alert_index_tuning_v1.sql
9. 20261119193513_countflow_assignments_nulls_not_distinct_unique_scope_v1.sql
10. 20261119193620_countflow_expected_balance_snapshot_guard_v1.sql
11. 20261119194632_countflow_admin_audit_triggers_v1.sql
12. 20261119194738_countflow_audit_skip_service_member_provision_v1.sql
13. 20261119195303_countflow_rpc_and_immutable_ledger_acl_hardening_v1.sql
14. 20261119195630_countflow_import_batch_sku_lookup_index_v1.sql
15. 20261120170000_countflow_platform_owner_verified_email.sql
16. 20261120171000_countflow_license_settings_unbounded_emails.sql
17. 20261120200000_countflow_atomic_engagement_and_operation_create.sql
18. 20261121145000_countflow_p1_owner_only_admin_and_counter_only.sql

## Live migration ledger reconciliation — 2026-11-19

Read-only comparison of the Supabase migration ledger against the current Git folder found:

- Latest read-only ledger query (2026-11-20): **56** applied `countflow_*` entries and **12** earlier `counting_*` entries, **68 combined CountFlow/Counting migration entries**.
- **41** SQL migration files are tracked in the repository tree as of 2026-11-21; the 18 entries above are a selected, non-exhaustive subset.
- The three new migration names are present in the live ledger. The connector generated live version timestamps `20261119232523`, `20261119232615`, and `20261120004422` for the named owner, license-settings and atomic-engagement migrations respectively; do not infer ledger version from the filename.
- **51** applied CountFlow/Counting ledger entries have no standalone one-to-one SQL source in the current Git folder. The previously recorded 7-foundation/60-total figure in the 2026-11-19 archive is retained as historical evidence but is superseded by this latest catalog query, which identifies 12 `counting_*` and 56 `countflow_*` names.
- The current folder is therefore NOT a complete replayable migration history or a clean-install baseline.

### Applied ledger entries without a standalone Git SQL artifact (39)

The missing entries are preserved below exactly as reported by the live ledger; do not recreate them from memory or reapply them blindly.

1. 20261119182050 countflow_enterprise_data_model_v1
2. 20261119182153 countflow_enterprise_security_storage_v1
3. 20261119182705 countflow_import_pipeline_v1
4. 20261119182926 countflow_import_pipeline_hardening_v1
5. 20261119183711 countflow_reconciliation_recount_presence_v1
6. 20261119183721 countflow_presence_rls_self_scope_fix
7. 20261119183927 countflow_import_image_and_presence_stream_v1
8. 20261119184026 countflow_fk_indexes_and_device_policy_consolidation
9. 20261119184103 countflow_import_uuid_location_lookup_fix
10. 20261119184201 countflow_kpis_and_anomaly_alert_engine_v1
11. 20261119184224 countflow_alerts_and_recount_realtime_publication
12. 20261119184230 countflow_import_image_reference_validation
13. 20261119184250 countflow_recount_entry_secure_rpc_v1
14. 20261119184532 countflow_recount_idempotency_retry_fix
15. 20261119184632 countflow_private_realtime_broadcast_architecture_v1
16. 20261119184706 countflow_recount_review_and_reconciliation_approval_v1
17. 20261119185002 countflow_evidence_owner_cleanup_policy
18. 20261119185027 countflow_session_project_broadcast_event
19. 20261119185123 countflow_import_mapping_relation_and_raw_source_preservation
20. 20261119185154 countflow_single_default_import_mapping_per_format
21. 20261119185210 countflow_all_location_assignment_uniqueness
22. 20261119185240 countflow_server_side_device_and_product_scope_enforcement
23. 20261119185300 countflow_assignment_scope_rls_and_enforcement
24. 20261119185320 countflow_device_realtime_broadcast
25. 20261119185755 countflow_member_data_isolation_and_audit_write_restriction
26. 20261119185811 countflow_evidence_storage_member_scope
27. 20261119185920 countflow_append_only_insert_policy_full_validation
28. 20261119185943 countflow_device_status_supervisor_only
29. 20261119190029 countflow_first_device_autoapproval_and_new_device_supervisor_gate
30. 20261119190037 countflow_persist_pending_device_registration
31. 20261119190249 countflow_fk_and_duplicate_index_advisor_fixes
32. 20261119190309 countflow_realtime_evidence_and_location_updates
33. 20261119190448 countflow_idempotent_retries_after_member_pause
34. 20261119192305 countflow_reconciliation_approval_freeze_v1
35. 20261119192405 countflow_atomic_reconciliation_freeze_watermark_v1
36. 20261119192409 countflow_approved_session_insert_error_order_fix
37. 20261119192427 countflow_count_entry_guard_definer_lock_fix
38. 20261119195107 countflow_location_hierarchy_guard_and_session_heatmap_v1
39. 20261119195202 countflow_session_heatmap_helper_contract_fix_v1

### Special mappings / caveats

- The four approval/freeze entries 19192305, 19192405, 19192409, and 19192427 are described in the existing migration documentation as consolidated into the final tracked contract 19192509. Their ledger entries still exist; the consolidated file is not proof that the original SQL text is preserved.
- The location hierarchy/heatmap migrations 19195107 and 19195202 are applied in Supabase but absent from Git. Their exact original SQL must be recovered from execution artifacts if available. Do not invent a replacement migration from the current catalog.
- The tracked source file 19195630_countflow_import_batch_sku_lookup_index_v1.sql corresponds by name to live ledger version 20261119195750. The index exists in the live catalog. Record this as timestamp mapping drift; do not rename or reapply without a reviewed lineage decision.
- The prior README listed only 12 files and stated 19194738 as latest. That statement was stale as of this audit.

## Safety rules

- Do not rerun these migrations blindly against a database with existing objects.
- Do not apply DDL, ACL, RLS, GRANT, REVOKE, or Edge deployment without a specific approved Change Set.
- Rollback tests must begin with BEGIN and finish with ROLLBACK; prove no residual CountFlow rows or Auth identities.
- CountFlow SQL must not write to ERP inventory, sales, treasury, customer/supplier ledgers, or accounting tables.
- No legacy ERP table/function/policy in rawaea-staging may be changed under this CountFlow scope.


## 2026-11-19 — live migration-ledger recovery

A read-only reconciliation against `supabase_migrations.schema_migrations` in `rawaea-staging` recovered the exact recorded SQL for all **60** migrations belonging to the CountFlow/Counting system: 7 earlier `counting_*` foundation rows plus 53 `countflow_*` rows.

- The current folder still contains 14 standalone SQL files. There are 46 applied ledger rows without a one-to-one standalone file (39 within the `countflow_*` set plus the 7 foundation rows).
- The exact applied statements are preserved in [COUNTFLOW_APPLIED_MIGRATION_LEDGER_ARCHIVE_20261119.md](../COUNTFLOW_APPLIED_MIGRATION_LEDGER_ARCHIVE_20261119.md).
- **The archive is evidence only. Do not apply or replay it.** The ledger has no rollback SQL recorded for these 60 rows.
- A whitespace/comment-insensitive SQL-token comparison found 4 of the 14 tracked files equivalent to their matching ledger statement; the other 10 require semantic reconciliation before anyone treats the tracked file as the exact applied source.
- `20261119195630_countflow_import_batch_sku_lookup_index_v1.sql` maps to live ledger version `20261119195750`; this is timestamp drift. `20261119192509_countflow_approval_requires_all_positions_counted.sql` is a consolidated source for incremental finality changes, not a one-to-one copy of a single ledger row.

Do not replay, rename, or rewrite any migration based only on its filename. Use the live schema and the archived applied statements as separate evidence sources.


## 2026-11-20 — CountFlow engagement and operation workflow additions

The following CountFlow-only migrations were applied and their source files committed:

- `20261120170000_countflow_platform_owner_verified_email.sql`: global owner identity gate bound to the confirmed Auth email `owner@rawaea.com`.
- `20261120171000_countflow_license_settings_unbounded_emails.sql`: owner-only license/contact email settings; no application-level list cap.
- `20261120200000_countflow_atomic_engagement_and_operation_create.sql`: SECURITY INVOKER RPC to atomically create the contracting-party engagement workspace and its first named count operation.

The latest function/ACL verification confirmed authenticated EXECUTE=true and anon EXECUTE=false for `public.count_create_engagement(text,text,text)`. No test engagement or Auth identity was created. These migrations do not touch ERP objects.


## 2026-11-21 — LVE-749 P1 owner-only administration and counter-only capture

Applied in `rawaea-staging` as `countflow_p1_owner_only_admin_and_counter_only`; source: `20261121145000_countflow_p1_owner_only_admin_and_counter_only.sql`.

- Verified project and engagement creation plus project bootstrap require the confirmed `owner@rawaea.com` platform identity.
- CountFlow Admin write policies previously allowing supervisors now require `counting_private.is_platform_owner()`; assignment, self-presence, audit and device workflow policies remain separately scoped.
- Product import RPCs and reconciliation/session lifecycle RPCs are owner-only.
- Direct entry INSERT, primary/recount RPCs and recount assignment require active `counter`; `auditor` cannot record counts.
- A non-owner denial probe ran within a transaction ending in `ROLLBACK`; no project, member or session rows were created.

Historical paragraphs below retain their original audit dates; earlier file counts are superseded by the 2026-11-21 Git tree count above.

## 2026-11-21 — LVE-755 queue-barrier and finality migration reconciliation

A further **read-only** reconciliation against the live migration ledger and CountFlow schema on `rawaea-staging` found 16 applied ledger entries after the P1 migration `20261121180246 countflow_p1_owner_only_admin_and_counter_only`. This addendum is an inventory only; it does not authorize replay.

### Live applied entries after P1

| Live ledger version | Live migration name | Tracked source / status |
|---|---|---|
| `20261121181642` | `countflow_import_row_level_location_validation` | No one-to-one SQL file found in current Git tree; recover exact SQL from ledger archive before any replay |
| `20261121184957` | `countflow_recount_generation_computed_counter_only` | Source `20261121195000_countflow_recount_generation_computed_counter_only.sql` (filename timestamp differs) |
| `20261121185757` | `countflow_session_device_queue_barrier` | Source `20261121202000_countflow_session_device_queue_barrier.sql` |
| `20261121185842` | `countflow_owner_helper_signature_fix` | Source `20261121201500_countflow_owner_helper_signature_fix.sql` |
| `20261121190030` | `countflow_queue_waiver_owner_helper_fix` | Source `20261121202500_countflow_queue_waiver_owner_helper_fix.sql` |
| `20261121190130` | `countflow_owner_alert_resolution` | Source `20261121203000_countflow_owner_alert_resolution.sql` |
| `20261121190239` | `countflow_device_queue_missing_presence_guard` | Source `20261121204000_countflow_device_queue_missing_presence_guard.sql` |
| `20261121190329` | `countflow_alert_status_rpc_null_and_idempotency` | Source `20261121203500_countflow_alert_status_rpc_null_and_idempotency.sql` |
| `20261121190455` | `countflow_approval_requires_paused_session` | Source `20261121204500_countflow_approval_requires_paused_session.sql` |
| `20261121190711` | `countflow_device_queue_waiver_audit_key_fix` | Source `20261121204500_countflow_device_queue_waiver_audit_key_fix.sql` |
| `20261121190914` | `countflow_queue_waiver_reject_clear_device` | Source `20261121205000_countflow_queue_waiver_reject_clear_device.sql` |
| `20261121191421` | `countflow_approval_rpc_security_definer_fix` | Source `20261121211000_countflow_approval_rpc_security_definer_fix.sql` |
| `20261121191944` | `countflow_two_phase_approval_queue_barrier` | No standalone source file found; historical/intermediate experimental ledger entry; do not reconstruct from memory |
| `20261121192051` | `countflow_two_phase_approval_security_definer` | No standalone source file found; historical/intermediate experimental ledger entry; do not reconstruct from memory |
| `20261121192512` | `countflow_restore_pause_first_queue_approval` | Source `20261121212000_countflow_restore_pause_first_queue_approval.sql`; final source contract is pause-first |
| `20261121194759` | `countflow_import_normalized_lookup_indexes` | Source `20261121212500_countflow_import_normalized_lookup_indexes.sql` (filename timestamp differs); all three live index definitions verified |

### Verified live behavior — read only

- The current `count_report_device_queue(uuid,text,integer,text)` RPC is SECURITY DEFINER, has an empty `search_path`, is executable by authenticated but not anon, and accepts only an active Counter membership plus its approved active device. It records pending queue count/digest and the current lifecycle version.
- The current `count_waive_device_queue(uuid,uuid,text,text)` RPC is SECURITY DEFINER, empty `search_path`, authenticated EXECUTE / anon denied, and checks the confirmed platform owner identity inside the body. It requires a documented reason and preserves count/digest details in the audit log.
- `count_approve_reconciliation(uuid)` is SECURITY DEFINER only so it can call the server-private queue assertion; it has an empty `search_path`, authenticated EXECUTE / anon denied, explicit owner gate, and requires a latest computed run with a paused session. It checks unchanged count snapshot, counted imported products, reviewed recounts, resolved critical alerts and device queue acknowledgements before approval.
- `count_generate_recount_tasks` requires a computed (not approved) reconciliation and assigns only to an active `counter`, never an `auditor`.
- `count_presence` RLS remains self-scoped for insert/update to the active authenticated member; read is limited to supervisor/owner scope or the row owner.
- The application `countflow.html` calls `count_report_device_queue` after queue changes/synchronization, after device presence heartbeat, on reconnect, and periodically. The owner-only system master renders each device queue and exposes the documented waiver action. Queue reporting is a device self-attestation: the server stores the reported digest and blocks finality until the device reports zero at the current lifecycle version or the owner records an explicit waiver; it cannot independently read browser IndexedDB.
- The current lifecycle trigger contains additive `queue_barrier_action`, `queue_barrier_run_id` and `queue_barrier_requested_at` columns from the experimental two-phase migrations. The final public approval RPC was restored to the pause-first contract by `countflow_restore_pause_first_queue_approval`; these columns remain additive historical schema. No destructive cleanup was attempted.

### Import lookup indexes — APPLIED AND VERIFIED

Tracked source: `20261121212500_countflow_import_normalized_lookup_indexes.sql`.

Live Supabase migration ledger entry:
- Version: `20261121194759`
- Name: `countflow_import_normalized_lookup_indexes`
- The filename timestamp differs from the migration ledger version; do not rename or replay it on that basis.

A read-only `pg_indexes` query confirmed all three definitions exist in `rawaea-staging` and match the tracked SQL expressions:

1. `count_import_rows_batch_sku_location_ci_idx` on `(batch_id, lower(btrim(sku)), nullif(btrim(location_code),'')) WHERE sku IS NOT NULL`.
2. `count_import_rows_batch_barcode_location_idx` on `(batch_id, btrim(barcode), nullif(btrim(location_code),'')) WHERE barcode IS NOT NULL`.
3. `count_locations_project_code_idx` on `(project_id, code)`.

The migration is therefore **APPLIED / source present / catalog definitions verified**. No reapplication or destructive index maintenance is required. Query-plan improvement and 5k/90k database throughput have not been measured; the presence of indexes alone is not a benchmark.

### Current tracked SQL source inventory

- Git tree at LVE-755 contains **54** `.sql` migration files.
- The latest live CountFlow/Counting ledger inventory includes the original 68 entries at the LVE-749 audit plus P1 and **16 post-P1** entries above. Four of the 16 entries have no standalone one-to-one SQL artifact (the import row-level location validation entry and two experimental two-phase entries; note the remaining timestamp/source mapping discrepancies). The repository is still not a clean-install/replayable baseline.
- No SQL test in `tests/` was executed during LVE-755. The 5k and 90k rollback scripts are source artifacts only; their existence is not proof of database/RPC performance.
- All current CountFlow business tables queried in the same read-only check remained at zero rows; the one confirmed `owner@rawaea.com` Auth identity remains present.

Do not replay, rename, delete, or reconstruct any of these migration entries based on filenames alone. Treat the live ledger, tracked SQL artifacts and current schema as separate evidence sets.

### Resumable large-import commit — APPLIED / read-only contract verified 2026-11-21

Tracked SQL sources:
- `20261121213000_countflow_import_commit_duplicate_lookup_indexes.sql`
- `20261121214000_countflow_import_commit_chunked_batches.sql`

Live Supabase migration ledger:
- `20261121200720` — `countflow_import_commit_duplicate_lookup_indexes`
- `20261121201407` — `countflow_import_commit_chunked_batches`

**Important:** Both live ledger versions differ from the timestamp prefixes of the tracked filenames. This is an existing source/ledger mapping, not a reason to rename or replay either file. Read-only queries on 2026-11-21 confirmed both ledger names, both duplicate-lookup indexes, and the live chunked function behavior. No migration was applied or re-applied by the LVE-757 continuation.

The active commit contract observed read-only:
- `public.count_commit_import_batch(uuid)` is a SQL wrapper with empty `search_path`; its EXECUTE ACL includes `authenticated`, `service_role` and `postgres`, not `anon`.
- `counting_private.count_commit_import_batch_impl(uuid)` is `SECURITY DEFINER`, checks the confirmed platform owner identity, and only accepts batches in `preview` or `committing` (with `committed` returning an idempotent success).
- At most 1,000 staged rows are selected with `ORDER BY row_number,id LIMIT 1000 FOR UPDATE` per RPC invocation.
- If staged rows remain, the function persists cumulative accepted/rejected counts and returns `status=committing` plus `remaining_rows`. It finalizes expected balances, cost snapshots, batch completion and audit only when no staged rows remain.
- A failed later chunk keeps an initially `committing` batch resumable; a failure in the first transition from `preview` leaves the batch failed.

The Admin UI now calls the same commit RPC sequentially from both catalog and operation imports. The history views expose **استكمال الاعتماد** for batches still in `committing`; a resumed request continues from the staged rows without uploading or parsing the original file again. The UI does not display raw batch IDs or RPC errors.

### 5k/90k rollback script limitation

- `tests/import_5k_rollback.sql` and `tests/import_90k_rollback.sql` now loop over the commit RPC until the server reports `committed`, with a bounded maximum of 100 additional calls and final row/product assertions.
- Each script still has one outer `BEGIN` and a final `ROLLBACK`. Repeated function invocations in this harness occur inside that single database transaction; therefore these scripts can test chunk selection, row-state transitions and final results, but **cannot prove independent HTTP transaction durability, recovery after a real network interruption, or production 90k throughput**.
- Neither script was executed in the LVE-757 continuation. The LVE-747 governance hold still blocks new database write tests until explicitly reconciled. Do not remove `ROLLBACK` or convert either script to a persistent seed.

Do not replay either import migration, rename files to force version matching, or infer live state from filenames. The Supabase ledger and read-only live function/index catalog are the authority for current applied state.


## 2026-11-21 — LVE-761 platform owner read and private image Storage

- `20261121220000_countflow_platform_owner_read_and_image_storage_access.sql` was applied to `rawaea-staging`; Supabase ledger version: `20261121205438`.
- The migration adds the confirmed platform-owner predicate to 22 CountFlow SELECT policies while preserving the existing member/supervisor/self access branches for all other identities.
- It also adds the canonical owner to the private product-image read/upload/update policies, still restricted to the `counting-product-images` bucket and existing CountFlow project paths.
- Post-apply verification identified an unqualified `name` reference resolving to `count_projects.name` inside a nested storage policy subquery. This was corrected by follow-up migration `20261121210000_countflow_storage_owner_path_qualifier_fix.sql`, ledger version `20261121205720`, explicitly using `storage.foldername(objects.name)`.
- Verified read-only: 22/22 owner-aware public read policies; all three image policies owner-aware and using `objects.name`; no bad `p.name` path reference; bucket remains private (`public=false`).
- No business data DML, Auth user changes, images uploaded/deleted, stock/finance/accounting changes, or field-app changes.
## 2026-11-23 — Product image reference hardening (LVE-764)

Live Supabase ledger entries:
- Version 20261123182553 — countflow_product_image_reference_hardening_v1
- Version 20261123182644 — countflow_reject_ephemeral_product_image_urls_v1

Tracked SQL sources:
- 20261123182553_countflow_product_image_reference_hardening_v1.sql
- 20261123182644_countflow_reject_ephemeral_product_image_urls_v1.sql

public.count_products.image_url already existed as nullable text; no duplicate column or data backfill was required. The counting-product-images bucket remains private. Its policies now allow only <project UUID>/products/<single filename> while preserving owner/supervisor/member role gates. The server validator accepts safe HTTPS references or same-project private product keys, rejects signed/temporary URLs, traversal and cross-folder references, and verifies committed Storage objects are JPEG/PNG and at most 1 MiB. Import staging validates path shape; import commit checks object existence. A trigger protects direct product writes and imports.

Read-only live verification:
- Valid project/products path accepted for staging; missing object rejected for commit.
- Wrong folder, traversal, HTTP/FTP, userinfo URLs and temporary signed Storage URLs rejected.
- Bucket remains public=false; zero Storage objects; zero products changed.
- No Storage metadata tables were written; file operations must use Storage API.

Open end-to-end gate: authenticated image upload, Admin thumbnail, Counter thumbnail and Client Balance XLSX embedded-image verification. The available browser connector is read-only and there is no Storage upload API action in the current tool set. Do not insert into storage.objects directly. Keep this phase open and do not merge/deploy until those E2E checks pass.

---

## 2026-11-25 — LVE-774: استعادة مصادر الترحيلات المطبقة إلى main

تمت قراءة سجل `supabase_migrations.schema_migrations` في `rawaea-staging` فقط، واستعادة 16 ملف SQL إلى `database/migrations/` بأرقام الإصدارات الفعلية المسجلة. نُقلت نصوص `statements[1]` كما أعادها السجل؛ جميعها تحوي statement واحدة و`rollback_count=0`.

- `20261123211241_countflow_shelf_image_camera_mvp_v1.sql`
- `20261123211841_countflow_shelf_image_integrity_and_cleanup_v1.sql`
- `20261124182140_countflow_auditor_read_only_control_scope_v1.sql`
- `20261124182507_countflow_auditor_evidence_read_v1.sql`
- `20261124183136_countflow_control_safe_reconciliation_views_and_owner_realtime_redaction_v1.sql`
- `20261124184201_countflow_hide_owner_actor_columns_from_clients_v1.sql`
- `20261124184611_countflow_hide_owner_actor_audit_columns_v1.sql`
- `20261124194925_countflow_rbac_custom_role_guard_and_operation_policy_fix_v1.sql`
- `20261124195207_countflow_catalog_image_isolation_control_view_rls_and_fk_indexes_v1.sql`
- `20261124195257_countflow_client_admin_isolation_audit_and_atomic_dynamic_permissions_v1.sql`
- `20261124200322_countflow_catalog_image_link_upsert_role_permission_and_admin_provision_fix_v1.sql`
- `20261124200430_countflow_dynamic_role_permissions_in_field_rpc_and_recount_v1.sql`
- `20261124200647_countflow_hide_platform_owner_activity_from_client_audit_v1.sql`
- `20261124201102_countflow_role_permission_rpc_column_least_privilege_fix_v1.sql`
- `20261124201132_countflow_client_product_upsert_narrow_definer_rpc_v2.sql`
- `20261124201230_countflow_new_tenant_operation_catalog_column_grants_v1.sql`

### ضوابط الاستعادة
- هذه الملفات توثق ترحيلات مطبقة بالفعل؛ لم تُنفذ خلال LVE-774 ولم يحدث أي DDL/DML أو تعديل صلاحيات.
- طوابع الخمسة ملفات الخاصة بـControl وRBAC أصبحت مطابقة لقيم `version` في سجل Supabase؛ تم تحديث مسارات الاختبار إلى الأسماء المعتمدة.
- ملفا Camera MVP وintegrity موجودان على main ومطبقان في سجل Supabase. نُقلت واجهة التصوير إلى `countflow.html` في LVE-794 مع تحذير خصوصية واضح؛ تبقى تجربة الهاتف المصادق واختبارات الرفض مفتوحة. لا تعِد تطبيق الترحيلين.
- لا تعِد تشغيل هذه الملفات على `rawaea-staging` أو أي بيئة. تحقق من سجل الإصدار قبل أي إجراء مستقبلي.
- هذه الاستعادة تغلق فجوة مصادر إصدارات 2026-11-23/24 المذكورة هنا، ولا تدّعي أن كل تاريخ CountFlow الأقدم صار baseline قابلاً لإعادة الإنشاء؛ الأرشيف التاريخي السابق يظل مرجعاً مستقلاً.


## 2026-11-26 — LVE-790: Client catalog import upsert and unit-of-measure parity

LVE-790 added a bounded owner-only batch RPC for importing an institution's item file into the unified CountFlow catalogue. The RPC resolves global identity by canonical SKU, primary barcode, registered catalog identifier, alternate-UoM barcode, or an existing institution-local identifier. A matched global product is never updated by this path. Missing global products are created through the existing global-master triggers and then linked to the selected client. Institution-specific differences are saved in `count_client_products`.

### Source SQL files and live ledger mappings

| Repository source file | Live Supabase migration version | Live ledger name |
|---|---:|---|
| `20261126190000_countflow_client_catalog_import_upsert_v1.sql` | `20261126185715` | `countflow_client_catalog_import_upsert_v1` |
| `20261126190500_countflow_client_catalog_import_upsert_row_atomicity_v2.sql` | `20261126185813` | `countflow_client_catalog_import_upsert_row_atomicity_v2` |
| `20261126191000_countflow_client_catalog_import_uom_override_v3.sql` | `20261126191110` | `countflow_client_catalog_import_uom_override_v3` |

The timestamps above intentionally distinguish the Git filename prefix from the version actually recorded by Supabase. Always use the live ledger version when referring to applied state; do not rename or replay these files to make timestamps match.

### RPC contract and safeguards

- RPC: `public.count_upsert_client_catalog_chunk(uuid,jsonb)`; accepts 1–500 rows per call.
- Runs with `SECURITY DEFINER` and an empty `search_path`; checks a non-null `auth.uid()`, `counting_private.is_platform_owner()`, and an active `count_clients` target before processing any row.
- Execute privilege: `authenticated` only; `PUBLIC` and `anon` are revoked. Anonymous execute was verified false; authenticated execute verified true. The platform-owner check is enforced inside the function and must not be removed.
- Advisory transaction locks serialize concurrent imports of SKU, barcode, alternate-unit barcode, and institution identifier keys before resolving the canonical product.
- If identity resolves to more than one global product, the row is rejected as ambiguous instead of guessing.
- Existing global rows remain immutable in this import path. Differences in name/category/SKU/barcode/base unit are expressed as client overlays where supported.
- Alternate-unit name, factor and barcode differences are compared semantically and stored in the client's `units_override` rather than replacing global `units`.
- New global products are inserted only after no existing identity match is found; a new master must have a name and base unit. Existing products may be linked with identity fields even when the institution file omits a repeated global base-unit value.
- Client overlay insert/update is atomic per row via `ON CONFLICT (client_id,catalog_product_id) DO UPDATE`. Duplicate counters and the per-chunk seen-product set are updated only after the overlay write succeeds.
- Result counters distinguish new global masters, matched global products, new client links, updated client links, duplicates ignored, and rejected rows.

### Data and operational boundary

- The import RPC writes only `count_catalog_products` and `count_client_products`; it does not write `count_products`, expected balances, count entries, reconciliation, costs, or inventory ledgers.
- No import RPC was called during LVE-790. No client records, catalog rows, mappings, operational test data, or QA90K rows were created or modified.
- Latest read-only check during LVE-790 found 0 rows in `count_catalog_products`, 0 in `count_client_products`, 41,000 in `count_products`, 0 in `count_entries`, and 0 clients (0 active clients). Consequently the client-import workflow is implemented and its database contract/security verified, but a real customer-file import could not be end-to-end exercised without an active client and an approved business file.
- The CountFlow counter's existing `count_record_entry` and recount RPC contracts accept the selected unit name; the installed `count_entries` trigger snapshots `unit_factor_to_base` and `base_quantity`. The browser must send the entered quantity in its selected unit and must not multiply it by the conversion factor.


### Follow-up source verification and operational attachment — 2026-11-26

Two additional CountFlow-only migrations were applied after source review of the complete flow from client import to the field counter:

| Repository source file | Live Supabase migration version | Live ledger name |
|---|---:|---|
| `20261126191500_countflow_client_import_identity_alias_resolution_v4.sql` | `20261126194742` | `countflow_client_import_identity_alias_resolution_v4` |
| `20261126192000_countflow_catalog_attach_open_session_guard_v1.sql` | `20261126194745` | `countflow_catalog_attach_open_session_guard_v1` |

- **Identity alias resolution (v4):** If the file maps its SKU/barcode to a client-specific column, the server also checks those values against global canonical SKU, primary barcode, alternate-UoM barcode and registered catalog identifiers before creating a new master. Advisory locks cover the same alias keys. The client values remain local overrides when they do not equal the global identity.
- **Project attachment:** Existing RPC `public.count_attach_catalog_product(project_id,client_product_id,expected_qty)` is the only supported bridge from the client catalogue into the project-scoped `count_products` read by the field counter. It copies the effective local/global name, SKU/barcode, base unit and units JSONB. It retains the existing client/project scope and permission checks.
- **Open-session guard:** The existing private implementation `counting_private.count_attach_catalog_product_impl` now locks the project row and rejects catalogue attachment while a project session is `active`, `paused`, or `review`. The public wrapper and its existing ACL remain unchanged. The Admin UI also hides/disables the action outside a matching client scope and while an open session is shown.
- The Admin passes `p_expected_qty: null`. Linking a catalogue item therefore does not create a reference balance; it is not an inventory movement or a count entry.
- The field counter's unit selector now displays the barcode alongside each alternative unit and its `factor_to_base`. The scanned unit name, raw entered quantity and scanned barcode are sent to the existing record-entry RPC. The browser does not multiply the quantity.
- This attachment action is available only when the selected client equals the selected project's `client_id`, and an active `count_client_products` row exists. Projects without a client scope (the current live project has none) will not show the action.

A fresh read-only schema/function/grant check confirmed the two migrations are in the live ledger, both import and attachment public RPCs remain executable by `authenticated` and not `anon`, and the import RPC retains its internal platform-owner gate. Do not expose the private implementation as a new public RPC.


### LVE-790 source-review hardening — live ledger 2026-11-26

| Repository source file | Live Supabase migration version | Live ledger name |
|---|---:|---|
| `20261126191500_countflow_client_import_identity_alias_resolution_v4.sql` | `20261126194742` | `countflow_client_import_identity_alias_resolution_v4` |
| `20261126192000_countflow_catalog_attach_open_session_guard_v1.sql` | `20261126194745` | `countflow_catalog_attach_open_session_guard_v1` |

- The v4 import resolver matches both canonical and client-mapped SKU/barcode values against global canonical SKU, primary barcode, alternate-UoM barcode and registered catalogue identifiers before deciding to create a master. Advisory transaction locks cover the same identity aliases.
- The attachment guard changes only the existing private implementation `counting_private.count_attach_catalog_product_impl(uuid,uuid,numeric)`. It locks the project row, checks permissions and matching active client mapping, then rejects attachment while any project session is `active`, `paused`, or `review`. The public invoker wrapper and its ACL are unchanged.
- The Admin uses the existing public `count_attach_catalog_product(uuid,uuid,numeric)` RPC, only for a matching selected client/project and an active mapping; it passes `p_expected_qty=null`. No manual insert into `count_products` is used by this attachment action.
- The counter option label now shows each alternative UoM barcode beside its factor-to-base. The selected unit name, raw quantity and actual scanned barcode continue through the existing recording RPC and server conversion trigger.

Live schema/function/ACL verification confirmed both migrations in the Supabase ledger. For both public RPCs, `authenticated` execute is true and `anon` execute is false. These source migrations must not be replayed; consult the live migration ledger first.


| Repository source file | Live Supabase migration version | Live ledger name |
|---|---:|---|
| `20261126192500_countflow_client_import_uom_barcode_primary_conflict_v5.sql` | `20261126195037` | `countflow_client_import_uom_barcode_primary_conflict_v5` |

The v5 import guard prevents a barcode that matches the global primary barcode or one of the matched global product's alternate-UoM barcodes from being written into `count_client_products.client_barcode`. The code remains the primary identity or the alternate-unit barcode in the appropriate source. This avoids a project attachment promoting a carton barcode to the product's primary barcode while retaining the same barcode on an alternate UoM, which the project master trigger correctly rejects.

These migrations are additive and preserve the existing three catalogue scopes: global catalogue, client overlays, and project-scoped `count_products`. Do not create a parallel `count_products_master` or `count_product_units` model.


### 2026-11-26 — LVE-791 purchase-unit factor integrity

Source migration: `20261126213000_countflow_purchase_unit_factor_integrity_v1.sql`.

- Adds the private trigger function `counting_private.validate_purchase_cost_unit_snapshot()`.
- Both `count_import_rows` and `count_session_product_costs` now validate the submitted `purchase_unit` against the product's configured base/alternate UoM through the existing `counting_private.unit_factor_to_base(product_id, unit)` contract.
- A mismatch is preserved as source data and annotated with `PURCHASE_UNIT_FACTOR_MISMATCH`; it is not silently converted, overwritten, or used for a value calculation.
- Correcting the purchase unit/factor removes that warning automatically.
- The function is SECURITY DEFINER with an empty search_path. The initial v1 grant was subsequently removed by the trigger-only ACL migration; its final ACL denies EXECUTE to PUBLIC, anon, authenticated and service_role.
- Test file: `tests/cost-unit-integrity-rollback.sql`; it exercises insert/update on the existing QA90K project inside an explicit transaction and ends with ROLLBACK. It must not be committed as live data.

### 2026-11-26 — LVE-791 trigger-only ACL hardening

Source migration: `20261126215000_countflow_purchase_cost_trigger_acl_v1.sql`.

- `counting_private.validate_purchase_cost_unit_snapshot()` is bound only as a BEFORE INSERT/UPDATE trigger function on `count_import_rows` and `count_session_product_costs`.
- A rollback-only database probe revoked EXECUTE from PUBLIC, anon, authenticated and service_role, then inserted an intentionally mismatched QA cost row as the database owner; trigger logic and the mismatch warning still executed correctly.
- EXECUTE is therefore revoked persistently from all client/service roles. The function is not a PostgREST RPC and is not intended for direct invocation.
- The trigger owner remains postgres; the function keeps an empty search_path and uses schema-qualified helper references.


### 2026-11-28 — LVE-794: Port shelf-photo capture to main

- The migrations `20261123211241_countflow_shelf_image_camera_mvp_v1` and `20261123211841_countflow_shelf_image_integrity_and_cleanup_v1` were already applied in `rawaea-staging`; this task did not replay or alter them.
- `countflow.html` now contains a dedicated shelf-photo file-capture panel directly beneath the barcode input. It remains distinct from the live `BarcodeDetector` camera used to scan item codes.
- The UI validates an active Counter membership, active session, selected location in the member's authorized location list, online status, JPEG/PNG/WebP MIME, and the 10 MiB maximum before upload. The Storage object path is scoped by project/session/member/location.
- The original browser `File` is uploaded unchanged with `upsert:false`; after upload, a row is registered in `count_shelf_images`. If registration fails, the app attempts to remove the unregistered Storage object.
- The `shelf-images` bucket is public. The interface warns the counter that anyone holding an object URL can view the image. The client does not print public URLs or object paths to the browser console.
- Service Worker cache build is `countflow-sw-20261128-1`.
- Automated source regression coverage is in `tests/unit/countflow-quality.test.mjs`; the barcode-camera isolation test now scopes its assertion to the barcode scanner lifecycle, not the entire page.
- No SQL, DDL, DML, Storage setting, RLS, grant, Edge Function, Auth user, CountFlow count event, stock, or accounting data was changed.
- Authenticated phone capture/upload, register creation, negative authorization cases and visual review remain OPEN; no active QA session/location assignment existed during this port.


## 2026-11-30 — Unified item identity and capacity migrations (ledger source recovery)

A read-only reconciliation against `rawaea-staging` confirmed that the ten versions below were already applied. Their exact SQL statements were recovered from `supabase_migrations.schema_migrations.statements[1]` and restored as source files in this directory:

| Applied version | Live ledger name | Recovered source file |
|---|---|---|
| `20261130191219` | `countflow_items_unified_identity_v1` | `20261130191219_countflow_items_unified_identity_v1.sql` |
| `20261130191438` | `countflow_items_unified_identity_fix_v1` | `20261130191438_countflow_items_unified_identity_fix_v1.sql` |
| `20261130192046` | `countflow_items_unified_identity_fix_v2` | `20261130192046_countflow_items_unified_identity_fix_v2.sql` |
| `20261130202005` | `countflow_items_unified_identity_scope_capacity_v3` | `20261130202005_countflow_items_unified_identity_scope_capacity_v3.sql` |
| `20261130202311` | `countflow_master_alias_generated_normalized_fix_v1` | `20261130202311_countflow_master_alias_generated_normalized_fix_v1.sql` |
| `20261130202422` | `countflow_item_identity_existing_item_update_fix_v2` | `20261130202422_countflow_item_identity_existing_item_update_fix_v2.sql` |
| `20261130202747` | `countflow_identity_resolver_indexed_scoped_lookups_v1` | `20261130202747_countflow_identity_resolver_indexed_scoped_lookups_v1.sql` |
| `20261130203052` | `countflow_identity_resolver_branch_scoped_performance_v2` | `20261130203052_countflow_identity_resolver_branch_scoped_performance_v2.sql` |
| `20261130203348` | `countflow_master_capacity_lock_scaling_v1` | `20261130203348_countflow_master_capacity_lock_scaling_v1.sql` |
| `20261130203620` | `countflow_master_identifier_index_probe_fix_v1` | `20261130203620_countflow_master_identifier_index_probe_fix_v1.sql` |

**Important:** these are archival copies of migrations already applied to the live database. This commit does not execute or reapply them. Do not replay them or create replacements by inference. The live ledger contains zero rollback statements for all ten; rollback SQL must not be improvised. Always reconcile the live ledger before any future schema action.


## 2026-11-30 — QA90K import-resume performance corrections

Two additional migrations were applied through the Supabase migration API after a failed QA90K chunk was confirmed fully rolled back:

| Live version | Migration | Source |
|---|---|---|
| `20261130213858` | `countflow_item_barcode_guard_partial_index_predicates_v1` | `20261130213858_countflow_item_barcode_guard_partial_index_predicates_v1.sql` |
| `20261130214400` | `countflow_identity_resolver_partial_index_predicates_v1` | `20261130214400_countflow_identity_resolver_partial_index_predicates_v1.sql` |

Both changes add explicit non-null/nonblank predicates already implied by identity normalization, so PostgreSQL can use existing scoped partial indexes in the barcode uniqueness guard and legacy/master identity resolver. They do not change identity scope, matching precedence, row values, ACLs, or table structure. The guard remains SECURITY DEFINER with an empty search_path; the public resolver remains executable by authenticated and not anon, while its private implementation is not directly executable by authenticated. EXPLAIN verified index scans for project barcode and SKU probes. Neither migration was replayed; exact live versions are recorded above.


## 2026-11-30 — QA90K commit-path performance corrections

The following three additive function replacements were applied using the Supabase migration API and exact source SQL restored in Git:

| Live version | Name | Source file |
|---|---|---|
| `20261130220850` | `countflow_import_commit_indexed_state_counts_v1` | `20261130220850_countflow_import_commit_indexed_state_counts_v1.sql` |
| `20261130221143` | `countflow_identity_linked_project_lookup_index_plan_v1` | `20261130221143_countflow_identity_linked_project_lookup_index_plan_v1.sql` |
| `20261130222059` | `countflow_import_commit_separate_indexed_identity_probes_v1` | `20261130222059_countflow_import_commit_separate_indexed_identity_probes_v1.sql` |

- The 1,000-row commit path counts `staged`, `committed` and `rejected` independently through the existing covering `(batch_id,row_status,row_number)` index rather than aggregating the entire batch heap after each chunk.
- The linked project SKU/barcode identity resolver uses selective identifier indexes by filtering the aggregate to non-null catalog links, instead of forcing a low-selectivity catalog-link index scan.
- The import commit's SKU and barcode lookups are separate indexed probes, followed by de-duplication of matching product IDs. This preserves the original conflict semantics.
- These changes do not weaken identity uniqueness, alter project/client scopes, change row status semantics, or modify permissions. All three changes were tested in rollback-only DDL transactions before applying; query plans were checked with EXPLAIN ANALYZE.
- The first failed commit attempts were atomic rollbacks. The live QA batch remains resumable and is being continued in 1,000-row transactions.


## 2026-11-30 — Skip unnecessary alternate-UoM GIN probes

Live version `20261130231345` (`countflow_item_barcode_guard_skip_empty_uom_gin_v1`) was applied after repeated QA90K chunk attempts showed that the project uniqueness guard always queried the alternate-unit GIN index—even when the incoming item had no alternate-unit barcodes. The exact source is archived as `20261130231345_countflow_item_barcode_guard_skip_empty_uom_gin_v1.sql`.

- The guard now determines once whether the incoming unit array contains any nonblank unit barcode.
- Primary barcode checks remain unconditional.
- Alternate-unit barcode collision checks remain mandatory when at least one alternate barcode is supplied.
- This preserves collision semantics while avoiding redundant GIN probes for an empty/no-barcode unit array. SECURITY DEFINER and empty search_path remain unchanged.
- First resumed 1,000-row chunk after the migration completed successfully. No table, row, ACL or RLS changes were made by this function replacement.


## 2026-11-30 — Item read-policy owner-gate InitPlan optimization

Applied live as `20261130232211_countflow_item_read_policy_owner_initplan_v1`; exact source: `20261130232211_countflow_item_read_policy_owner_initplan_v1.sql`.

- The SELECT policies on `count_products`, `count_catalog_products`, `count_catalog_product_identifiers`, and `count_client_products` now evaluate uncorrelated platform-owner/catalog-browse gates through scalar subqueries (InitPlans).
- Row-scoped project membership, client catalog permission and project catalog permission predicates remain unchanged.
- No policy was dropped, no role was added, no GRANT/REVOKE was issued, and RLS remains enabled.
- Rollback-only EXPLAIN ANALYZE showed the owner catalog first-page query fall from 10.68 seconds to 41 ms, and the project final-page query from 1.62 seconds to about 215 ms. A non-owner probe still returned zero rows from all four tables.


## 2026-12-01 — Unified client task creation

The following live migrations were applied to rawaea-staging (hfzznsiprnwkpayskzhu) and their source is tracked here:

| Live version | Name | Source file |
|---|---|---|
| 20261201142128 | countflow_client_workspace_and_atomic_task_creation_v1 | 20261201142128_countflow_client_workspace_and_atomic_task_creation_v1.sql |
| 20261201142722 | countflow_task_priority_smallint_contract_fix_v1 | 20261201142722_countflow_task_priority_smallint_contract_fix_v1.sql |

- count_ensure_client_workspace returns the existing canonical client workspace, reuses a sole legacy workspace, creates one when none exists, and refuses to silently merge multiple historical workspaces.
- count_create_task_for_client validates the task, creates/reuses its branch under the client workspace with a transaction advisory lock, then delegates task/team/member snapshot creation to the existing session RPC in the same database transaction.
- Both functions are SECURITY DEFINER, use an empty search_path, require an authenticated caller and the existing client/project permissions, and are executable by authenticated only (no anon/PUBLIC execute grant).
- The second migration fixes the explicit smallint priority argument required by the existing session-creation routine. The initial migration is retained unchanged in history; the corrective migration records the final live routine.
- No CountFlow tables or duplicate stats views were created; existing count_projects, count_sessions, count_locations, team snapshots and count_operation_overview remain the source of truth.
- The owner-authenticated rollback E2E script is tests/operations-task-create-rollback.sql; it creates only transaction-local QA rows and ends with ROLLBACK.


## 2026-12-04 — LVE-818 account-first user identity and optional engagement membership

**Source migration:** `20261204100000_countflow_account_first_user_identity_v1.sql`  
**Supabase project:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`)  
**Source status at this commit:** tracked in Git; live application and post-application verification are recorded in the LVE-818 execution report.

The CountFlow account and engagement membership are separate entities:

- `auth.users` remains the authentication identity; `public.count_user_accounts` stores the CountFlow display name, reusable default role and global account status. It does not require a client or project.
- `public.count_members` remains an engagement-scoped operational membership with a required `project_id`. It is created only when a standalone account is explicitly linked to an engagement.
- A specific count operation is still represented by `count_assignments` / team-operation snapshots. Creating an account or an engagement membership does not fabricate an operation assignment.
- Reusable global custom roles use `count_roles.scope='project'`, `client_id IS NULL`, `is_system=false`. Existing built-in system roles and client-scoped custom roles remain distinct.
- Owner-only RPCs expose the account directory and update the account display name, default role and status. Direct authenticated clients receive read-only access to `count_user_accounts`; authorization changes are performed through the guarded RPC / Edge Function paths.
- Pausing a CountFlow account blocks project/client permissions, prevents new team and operation assignments, and preserves account and historical membership records.
- The migration backfills account profiles from all existing CountFlow membership rows, including users whose prior memberships are removed, without modifying their Auth credentials or historical memberships.

The migration does not alter unrelated ERP/legacy tables, and it creates no QA user or project. Do not make `count_members.project_id` nullable: doing so would conflate an account directory record with an engagement membership and weaken the existing operation data model.


## 2026-12-04 — LVE-818 account-table ACL correction

**Live migration:** `20261204171613` — `countflow_account_table_privilege_hardening_v1`  
**Tracked source:** `20261204101500_countflow_account_table_privilege_hardening_v1.sql`  
**Project:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`)

A post-application privilege probe found that the first account-table migration left effective authenticated write privileges. This follow-up revokes all privileges from PUBLIC, anon and authenticated, then grants authenticated SELECT only. Effective privileges were rechecked after application:

| Table | authenticated SELECT | INSERT | UPDATE | DELETE | anon SELECT/INSERT | service_role INSERT |
|---|---:|---:|---:|---:|---:|---:|
| `count_user_accounts` | true | false | false | false | false / false | true |
| `count_user_audit_log` | true | false | false | false | false / false | true |

The owner-only SECURITY DEFINER RPCs retain the account-management path. The provisioning Edge Function uses service_role for controlled writes. No test Auth users, clients, projects or membership records were created.


## 2026-12-04 — LVE-818 effective application-permission display

**Live migration:** `20261204172414` — `countflow_account_directory_effective_application_permissions_v1`  
**Tracked source:** `20261204172414_countflow_account_directory_effective_application_permissions_v1.sql`

The account directory now aggregates application/screen permissions from the default account role and **active** project memberships only. A paused membership remains visible in the engagement-association list but no longer contributes app launch or screen permissions. The project member directory likewise exposes application permissions only when both the project membership and the CountFlow account are active. This changes display projections only; actual access was already gated by the permission functions. No membership, role grant, assignment, account or count data was modified.

## 2026-12-04 — Separate account default roles from project membership roles

**Live migration:** `20261204173135` — `countflow_separate_account_default_and_membership_roles_v1`  
**Tracked source:** `20261204173000_countflow_separate_account_default_and_membership_roles_v1.sql`

The owner-only `count_set_user_default_role` RPC updates only `count_user_accounts.default_role_id` and the account audit log. It deliberately does not update `count_members.role_id` or `count_members.role`. The account's reusable role is a default for future associations; each existing engagement membership keeps its explicitly selected project/client role. This prevents changing the default from overwriting client-specific authorization. The RPC continues to validate platform-owner authority, the protected owner identity, and application permission dependencies. Effective ACL verification: anon EXECUTE=false, authenticated EXECUTE=true behind the owner guard; direct authenticated UPDATE/INSERT on account and audit tables remains false.

## 2026-12-05 — LVE-2026-12-04-COUNTER-UPGRADE expected-balance RPC hardening

| Version | Applied migration | Repository source |
|---|---|---|
| `20261203170920` | `countflow_counter_expected_balance_scoped_read_v1` | `20261203170920_countflow_counter_expected_balance_scoped_read_v1.sql` |
| `20261205024911` | `countflow_counter_expected_balance_private_rpc_v2` | `20261205024911_countflow_counter_expected_balance_private_rpc_v2.sql` |
| `20261205025406` | `countflow_counter_expected_balance_service_role_acl_v1` | `20261205025406_countflow_counter_expected_balance_service_role_acl_v1.sql` |

The first source file was restored by comparing the live migration ledger and function definition; it was not re-applied. The v2 function definition was verified using `pg_get_functiondef` after application. The v3 revocation removes the inherited `service_role` grant from the public wrapper.

**Effective ACL after v3:** public wrapper and private implementation: authenticated EXECUTE=true, anon=false, service_role=false. Public wrapper SECURITY INVOKER; private implementation SECURITY DEFINER; both use an empty search path. Authenticated has USAGE on `counting_private`; anon does not. The table's owner/supervisor RLS policies and existing table grants were not changed.

Read-only verification source: `tests/countflow_counter_expected_balance_rpc_acl.sql`. It completed against `rawaea-staging` without raising an exception. The current table contains zero expected-balance rows; no QA balance or other business row was created.


## 2026-12-05 — Whole-session Counter cart quantity totals

Migration `20261205031033_countflow_counter_cart_session_unit_totals_v1` adds `public.count_get_counter_cart_totals(uuid,text)`, a SECURITY INVOKER RPC with an empty search path. It derives the caller's active Counter membership, validates the approved active device, and groups only that member's append-only count entries by unit (`count(*)`, `sum(quantity)`). Existing `count_entries` RLS remains enforced because the function runs as SECURITY INVOKER.

Effective privileges: authenticated EXECUTE=true, anon=false, service_role=false. The Counter now shows whole-session committed totals by unit plus local pending queue quantities and the current unsaved draft. The visible record list remains paginated; the displayed total no longer represents just the latest loaded page. If the aggregate RPC is unavailable, the UI explicitly identifies that the full persisted total is unavailable.


The read-only verification guard is tracked at `tests/countflow_counter_cart_totals_rpc_acl.sql`. It was executed against `rawaea-staging` and completed without exceptions. The existing index `count_entries_member_idx(session_id, member_id, counted_at DESC)` supports the per-member session range; no additional index or business-data mutation was required. The Counter refreshes this aggregate again immediately after the first successful device-presence approval, so a new/pending device does not leave the cart displaying a stale or unavailable aggregate after approval.

## 2026-12-05 — Canonical UoM correction for Counter cart aggregation

Migration `20261205033142_countflow_counter_cart_totals_base_unit_canonical_v2` supersedes the first aggregate's grouping by entered-unit label. The same label such as `case` can have different conversion factors across products, so summing entered quantities by label is not dimensionally valid. The corrected SECURITY INVOKER RPC joins each member-scoped entry to its project product, groups by `count_products.base_unit`, and sums the server-generated `count_entries.base_quantity`. The function signature and ACL remain unchanged; effective grants are still authenticated-only (anon and service_role denied). The UI converts local pending and draft rows using each row's own product-unit factor and reports an explicit error rather than guessing when product/unit metadata is missing. E2E fixtures include two products both called `case`, with factors 12 and 10; 45 test rows total 496 pcs (23×12 + 22×10), proving the UI does not sum incompatible carton labels.


## 2026-12-11 — Trigger-based unknown count entries (Option B)

**Live Supabase migrations on `rawaea-staging` (`hfzznsiprnwkpayskzhu`):**

| Version | Live migration | Purpose |
|---|---|---|
| `20261211021057` | `countflow_trigger_based_unknown_count_entries_v1` | Nullable foreign keys, raw item/shelf/branch identifiers, scoped auto-link triggers, invoker RPC for unknown count events, generated-quantity/unit guards, and matching alerts. |
| `20261211021254` | `countflow_unknown_entry_rls_scope_correction_v1` | Preserves the exact existing 17-argument INSERT policy helper signature, tightens assignment/scope validation, and prevents ambiguous location auto-linking. |

The checked-in `20261211021254_countflow_unknown_entry_rls_scope_correction_v1.sql` is an idempotent consolidated final-state snapshot of the contract after both live versions. It includes the current function definitions, trigger registrations, columns and indexes so the applied result is reproducible without inventing table migrations. It is a state snapshot, not a request to reapply migrations to the already-migrated staging database. No new table was created; the legacy pending-intake tables were retained untouched.

**Important implementation details:** `count_locations.code` is the location barcode field (there is no `count_locations.barcode`); matching is project-scoped and refuses ambiguous duplicate location codes. `count_entries.base_quantity` is generated and is never directly written. Unresolved raw count rows keep their original quantity/unit; their base conversion is recalculated only after a valid product link. The INSERT policy helper keeps its exact pre-existing argument signature.

## 2026-12-19 — Task B-closure: Realtime broadcast alias fix and recovery

**Project:** \`rawaea-staging\` (\`hfzznsiprnwkpayskzhu\`).

| Live migration version | Name | Repository source |
|---|---|---|
| \`20261219211513\` | \`countflow_broadcast_record_alias_conflict_fix_v1\` | \`20261219211513_countflow_broadcast_record_alias_conflict_fix_v1.sql\` |
| \`20261219211558\` | \`countflow_broadcast_record_alias_conflict_fix_recovery_v2\` | \`20261219211558_countflow_broadcast_record_alias_conflict_fix_recovery_v2.sql\` |

The first migration was applied with a manually reconstructed function body whose payload drifted from the reviewed source (several \`TG_SCHEMA\` tokens and one owner-redaction assignment were incorrect). The recovery migration immediately restored the exact original \`pg_get_functiondef\` body, with only the two intended \`count_members\` query aliases changed to \`cm\`. Both actual SQL statements are preserved here from \`supabase_migrations.schema_migrations.statements\` so the repository accurately reflects the live migration ledger. Do not treat v1 alone as the final state; v2 is required to reach the verified function definition.

**Verified final state after v2:** two query aliases use \`cm\`; no \`TG_SCHEMA\` remains; owner = \`postgres\`; ACL = \`{postgres=X/postgres,service_role=X/postgres}\`; \`SECURITY DEFINER\` remains enabled; \`search_path\` remains empty; all registered broadcast triggers remain enabled. No trigger was disabled, no RLS policy or table privilege was weakened, and no schema/table was added.

The trigger fix unblocked the assignment INSERT path and was exercised by the Task B-closure Golden QA. The QA fixture used two existing active Counter identities, and the complete fixture was subsequently removed with a zero-row proof. Details are in \`Reports/TASK_B_CLOSURE_REPORT.md\`.


## 2026-12-25 — Restore six applied operation-availability migration sources

The following SQL files were restored verbatim from the already-applied
`supabase_migrations.schema_migrations.statements[1]` values on
`rawaea-staging` (`hfzznsiprnwkpayskzhu`). Each version/name pair was
matched to the live ledger before writing the Git source:

| Version | Applied migration | Restored source |
|---|---|---|
| `20261225001043` | `countflow_single_active_operation_assignment_v1` | `20261225001043_countflow_single_active_operation_assignment_v1.sql` |
| `20261225002245` | `countflow_member_directory_operation_availability_v1` | `20261225002245_countflow_member_directory_operation_availability_v1.sql` |
| `20261225162633` | `countflow_account_membership_assignment_semantics_v2` | `20261225162633_countflow_account_membership_assignment_semantics_v2.sql` |
| `20261225163312` | `countflow_removed_operation_state_contract_v3` | `20261225163312_countflow_removed_operation_state_contract_v3.sql` |
| `20261225163652` | `countflow_atomic_member_release_from_operations_v1` | `20261225163652_countflow_atomic_member_release_from_operations_v1.sql` |
| `20261225171957` | `countflow_member_directory_separate_account_membership_availability_v5` | `20261225171957_countflow_member_directory_separate_account_membership_availability_v5.sql` |

**Recovery only:** these are exact source restorations for migrations already
applied on Staging. They were not applied or replayed during this recovery.
The Git reconciliation does not claim that the entire historical ledger is a
complete clean-install migration baseline; previously documented consolidated
or missing historical entries remain separate work.


## 2026-12-25 — G10-FIX applied migration sources

These four migrations were applied to `rawaea-staging` and their exact SQL sources are present in `main`:

| Version | Migration |
|---|---|
| `20261225192938` | `countflow_global_single_open_operation_assignment_guard_g10_fix` |
| `20261225193213` | `countflow_import_batch_project_checksum_idempotency_g10_fix` |
| `20261225193310` | `countflow_count_entry_update_delete_audit_trigger_g10_fix` |
| `20261225194309` | `countflow_global_supervisor_and_recount_assignment_guard_g10_fix_v2` |

The December 25 CountFlow ledger therefore has 15 matching migration source files in `database/migrations/`. No new table or existing-table column was added by G10-FIX. The six restored historical migrations above this section came from the live Staging ledger; G10-FIX migrations were recorded after applying the corresponding SQL on Staging.
