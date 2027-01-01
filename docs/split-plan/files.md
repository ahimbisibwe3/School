# Per-file actions

Codes are defined in README.md. Numbers in brackets are lines. Tick a box only after its checks pass.

## .github/workflows (2)

- [ ] `.github/workflows/build-android.yml` (189) A: move long run blocks to tool/ci/*.sh or composite actions. Verify by a CI run. Never print secrets.
- [ ] `.github/workflows/build-windows.yml` (134) A: same as the Android workflow; share the school configure step.

## Tests (96)

- [ ] `rules-tests/firestore.rules.test.js` (6459) T: do not split. Old copy: move tests missing from rules-tests/test/ (59 names differed), then delete.
- [x] `test/publish_rules_test.dart` (630) T: split into about 8 files by group or scenario.
- [ ] `test/auth_provider_position_test.dart` (493) T: split into about 6 files by group or scenario. X: left, see RISKY.md.
- [x] `rules-tests/test/05_coursework_and_published_results.test.js` (448) T: split into about 5 files by group or scenario.
- [x] `test/course_catalogue_test.dart` (349) T: split into about 4 files by group or scenario.
- [x] `test/admission_test.dart` (348) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/06_attendance.test.js` (319) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/09_terminating_staff.test.js` (319) T: split into about 4 files by group or scenario.
- [ ] `rules-tests/test/12_phase_t_trash_and_the_semester_date.test.js` (313) T: split into about 4 files by group or scenario. X: left, see RISKY.md.
- [x] `test/circular_pdf_test.dart` (299) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/14_phase_3_uhpab_sittings_and_registration.test.js` (296) T: split into about 4 files by group or scenario.
- [ ] `test/student_directory_test.dart` (294) T: split into about 4 files by group or scenario. X: left, see RISKY.md.
- [ ] `rules-tests/test/21_leadership_of_the_directors.test.js` (291) T: split into about 4 files by group or scenario. X: left, see RISKY.md.
- [ ] `test/pending_action_test.dart` (288) T: split into about 4 files by group or scenario. X: left, see RISKY.md.
- [x] `rules-tests/test/29_phase_3_5_student_reads_need_a_link_and.test.js` (287) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/03_public_space_public_posts.test.js` (283) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/25_signed_documents_plan_1_phase_5.test.js` (281) T: split into about 4 files by group or scenario.
- [x] `worker/test/staff_notices.test.js` (281) T: split into about 4 files by group or scenario.
- [ ] `rules-tests/test/_helpers.js` (277) T: split into about 4 files by group or scenario. X: left, see RISKY.md.
- [x] `test/reentry_test.dart` (273) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/07_phase_a_ownership_split.test.js` (271) T: split into about 4 files by group or scenario.
- [x] `rules-tests/test/08_phase_d_assistant_verification.test.js` (261) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/16_phase_4_publishing_results.test.js` (258) T: split into about 3 files by group or scenario.
- [x] `test/offline_test.dart` (258) T: split into about 3 files by group or scenario.
- [ ] `test/staff_access_test.dart` (255) T: split into about 3 files by group or scenario. X: left, see RISKY.md.
- [ ] `test/student_provider_test.dart` (246) T: split into about 3 files by group or scenario. X: left, see RISKY.md.
- [x] `rules-tests/test/04_timetables_registrar_builds_everyone_rea.test.js` (245) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/17_phase_5_re_entry_and_the_movement_histor.test.js` (242) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/02_deputy_principal_in_the_rest_of_the_app.test.js` (238) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/19_school_bio_and_director_profiles.test.js` (238) T: split into about 3 files by group or scenario.
- [ ] `rules-tests/test/18_directors_the_school_owners.test.js` (235) T: split into about 3 files by group or scenario. X: left, see RISKY.md.
- [x] `rules-tests/test/26_closing_registration_plan_2_phase_1.test.js` (233) T: split into about 3 files by group or scenario.
- [ ] `worker/test/_student_bearer_helpers.js` (226) T: split into about 3 files by group or scenario. X: left, see RISKY.md.
- [x] `rules-tests/test/10_a_leaver_s_work_files_held_by_the_school.test.js` (219) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/27_phase_5_batch_4_students_status_bio_data.test.js` (214) T: split into about 3 files by group or scenario.
- [x] `test/uhpab_attempts_test.dart` (210) T: split into about 3 files by group or scenario.
- [x] `worker/test/circular.test.js` (205) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/24_staff_applications.test.js` (204) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/01_staff_collection.test.js` (202) T: split into about 3 files by group or scenario.
- [x] `worker/test/activation.test.js` (197) T: split into about 3 files by group or scenario.
- [x] `worker/test/_admissions_helpers.js` (189) T: split into about 3 files by group or scenario.
- [x] `rules-tests/test/28_phase_5_last_batch_trash_moves_and_the_d.test.js` (188) T: split into about 3 files by group or scenario.
- [x] `test/balance_suggestion_test.dart` (186) T: split into about 3 files by group or scenario.
- [x] `worker/test/admissions_7.test.js` (177) T: split into about 2 files by group or scenario.
- [x] `rules-tests/test/11_teaching_progress_tutors_mark_topics_0_t.test.js` (174) T: split into about 2 files by group or scenario.
- [x] `worker/test/placements.test.js` (173) T: split into about 2 files by group or scenario.
- [x] `worker/test/admissions_6.test.js` (167) T: split into about 2 files by group or scenario.
- [x] `worker/test/rollover_2.test.js` (166) T: split into about 2 files by group or scenario.
- [x] `test/student_bearer_services_test.dart` (163) T: split into about 2 files by group or scenario.
- [ ] `worker/test/_uhpab_helpers.js` (161) T: split into about 2 files by group or scenario. X: left, see RISKY.md.
- [x] `rules-tests/test/20_director_reports_released_by_the_princip.test.js` (160) T: split into about 2 files by group or scenario.
- [x] `test/document_marks_test.dart` (159) T: split into about 2 files by group or scenario.
- [x] `worker/test/admissions_2.test.js` (157) T: split into about 2 files by group or scenario.
- [x] `rules-tests/test/23_admission_numbers_the_public_way_in_and_no.test.js` (156) T: split into about 2 files by group or scenario.
- [ ] `worker/test/_worker_helpers.js` (153) T: split into about 2 files by group or scenario. X: left, see RISKY.md.
- [x] `test/trash_item_test.dart` (152) T: split into about 2 files by group or scenario.
- [x] `test/rollover_preview_test.dart` (151) T: split into about 2 files by group or scenario.
- [ ] `worker/test/_circular_worker_helpers.js` (148) T: split into about 2 files by group or scenario. X: left, see RISKY.md.
- [x] `worker/test/recovery.test.js` (146) T: split into about 2 files by group or scenario.
- [x] `test/result_document_test.dart` (140) T: split into about 2 files by group or scenario.
- [x] `worker/test/suggestions.test.js` (139) T: split into about 2 files by group or scenario.
- [x] `test/student_draft_test.dart` (138) T: split into about 2 files by group or scenario.
- [x] `test/admission_number_suggester_test.dart` (136) T: split into about 2 files by group or scenario.
- [ ] `tool/seed_mock_school.test.js` (133) T.
- [x] `test/discipline_figures_test.dart` (132) T: split into about 2 files by group or scenario.
- [x] `worker/test/trash_2.test.js` (131) T: split into about 2 files by group or scenario.
- [x] `test/entry_access_test.dart` (130) T: split into about 2 files by group or scenario.
- [x] `test/circular_models_test.dart` (128) T: split into about 2 files by group or scenario.
- [x] `test/class_catalogue_test.dart` (127) T: split into about 2 files by group or scenario.
- [x] `test/semester_calendar_test.dart` (127) T: split into about 2 files by group or scenario.
- [x] `worker/test/admissions_3.test.js` (126) T: split into about 2 files by group or scenario.
- [x] `worker/test/devices_2.test.js` (126) T: split into about 2 files by group or scenario.
- [x] `worker/test/admissions_5.test.js` (125) T: split into about 2 files by group or scenario.
- [x] `worker/test/worker.test.js` (124) T: split into about 2 files by group or scenario.
- [x] `worker/test/devices_3.test.js` (123) T: split into about 2 files by group or scenario.
- [x] `worker/test/director_events_3.test.js` (122) T: split into about 2 files by group or scenario.
- [x] `test/circular_check_test.dart` (121) T: split into about 2 files by group or scenario.
- [x] `test/signed_document_test.dart` (121) T: split into about 2 files by group or scenario.
- [x] `rules-tests/test/13_phase_2_intakes_admission_and_sets.test.js` (119) T: split into about 2 files by group or scenario.
- [x] `worker/test/notification_recipients.test.js` (119) T: split into about 2 files by group or scenario.
- [x] `rules-tests/test/30_phase_6_student_questions.test.js` (116) T: split into about 2 files by group or scenario.
- [x] `worker/test/_account_lock_helpers.js` (114) T: split into about 2 files by group or scenario.
- [x] `worker/test/student_bearer.test.js` (114) T: split into about 2 files by group or scenario.
- [x] `worker/test/student_email.test.js` (114) T: split into about 2 files by group or scenario.
- [x] `worker/test/admissions_4.test.js` (110) T: split into about 2 files by group or scenario.
- [x] `worker/test/notifications.test.js` (110) T: split into about 2 files by group or scenario.
- [x] `rules-tests/test/39_suspension.test.js` (109) T: split into about 2 files by group or scenario.
- [x] `rules-tests/test/40_tutor_role.test.js` (108) T: split into about 2 files by group or scenario.
- [x] `worker/test/questions.test.js` (108) T: split into about 2 files by group or scenario.
- [ ] `test/circular_view_test.dart` (107) T: split into about 2 files by group or scenario. X: left, see RISKY.md.
- [ ] `test/drawer_accordion_test.dart` (103) T: split into about 2 files by group or scenario. X: left, see RISKY.md.
- [x] `test/circular_receipts_test.dart` (102) T: split into about 2 files by group or scenario.
- [x] `worker/test/public.test.js` (102) T: split into about 2 files by group or scenario.
- [x] `test/notice_test.dart` (101) T: split into about 2 files by group or scenario.
- [x] `worker/test/form_link.test.js` (101) T: split into about 2 files by group or scenario.
- [x] `worker/test/uhpab.test.js` (101) T: split into about 2 files by group or scenario.

## firestore (7)

- [x] `firestore/01b_helpers_accounts_3_isstaffreinstatementbyleader.rules` (152) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).
- [x] `firestore/07_fees_2_student_fees.rules` (134) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).
- [x] `firestore/08m_deputy_terminations.rules` (129) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).
- [x] `firestore/06_content_2_content_items.rules` (121) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).
- [x] `firestore/01_helpers.rules` (119) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).
- [x] `firestore/08_academic_2_discipline_cases.rules` (118) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).
- [x] `firestore/01b_helpers_accounts_2_isprincipaltermination.rules` (114) F: cut at a function or match boundary into ordered fragments (names must sort correctly with LC_ALL=C).

## functions (1)

- [ ] `functions/index.js` (185) E: one module per trigger; index.js keeps the same exports names so deployed function names do not change. Initialise admin once in a shared module.

## hosting (1)

- [ ] `hosting/index.html` (132) A: move style and script blocks to separate files in hosting/; check hosting rules and any content security headers.

## lib/core/errors (1)

- [x] `lib/core/errors/app_failure.dart` (144) A: 144 lines of many small declarations. Group related ones into two part files.

## lib/core/router (2)

- [ ] `lib/core/router/app_routes.dart` (143) A/X: 112 constants in one class. Splitting into several classes changes call sites. Recommend leave; only split if an owner accepts renames.
- [ ] `lib/core/router/router_guard_router_guard.dart` (112) B2: split routerGuard (110) into named steps and, for dialogs, a separate widget.

## lib/core/utils (5)

- [x] `lib/core/utils/student_listing.dart` (140) D: move the body of the static sorted() to a private top-level function.
- [x] `lib/core/utils/fee_slips.dart` (135) A: move _header, statementLines to a part file; that alone reaches the target.
- [x] `lib/core/utils/class_catalogue.dart` (120) B2: split ClassGroup (30) into named steps and, for dialogs, a separate widget.
- [x] `lib/core/utils/circular_letter_text.dart` (109) B2: split _tw (15) into named steps and, for dialogs, a separate widget.
- [x] `lib/core/utils/circular_pdf.dart` (106) B2: split circularPdf (94) into named steps and, for dialogs, a separate widget.

## lib/data/models (27)

- [x] `lib/data/models/student_draft.dart` (189) A: move DraftBioRow to a part; C: group the other members of StudentDraft into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [ ] `lib/data/models/student_record.dart` (181) C: delegate StudentRecord.fromFirestore (42) to part functions; group the other members of StudentRecord into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/circular_issue.dart` (162) C: group the other members of CircularIssue into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/director_report.dart` (156) C: delegate missingPeriods (39) to part functions; group the other members of DirectorReport into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [ ] `lib/data/models/pending_action_pending_type.dart` (145) C: enum values cannot be split across files. Move methods/getters to an extension in a part. If the values alone exceed 100, X.
- [x] `lib/data/models/circular.dart` (144) C: delegate Circular.fromMap (32) to part functions; group the other members of Circular into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/uhpab_attempt.dart` (142) C: group the other members of UhpabAttempt into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/circular_reminder.dart` (139) A: move PendingItem to a part; C: delegate CircularReminder.compute (33) to part functions; group the other members of CircularReminder into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/student_entry.dart` (138) A: move FeeSummary to a part; C: delegate build (67) to part functions; group the other members of StudentEntry into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/placement.dart` (136) C: group the other members of Placement into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/notice_target.dart` (135) A: move NoticeTargets, NoticeScope to a part file; that alone reaches the target.
- [x] `lib/data/models/timetable.dart` (134) C: delegate Timetable.fromMap (51) to part functions; group the other members of Timetable into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/balance_suggestion.dart` (128) C: delegate BalanceSuggestion.from (72) to part functions; group the other members of BalanceSuggestion into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/public_post.dart` (128) C: delegate PublicPost.fromFirestore (37) to part functions; group the other members of PublicPost into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/suggestion.dart` (124) A: move SuggestionReply to a part file; that alone reaches the target.
- [x] `lib/data/models/coursework_sheet.dart` (116) A: move MarkStatus to a part; C: group the other members of CourseworkSheet into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/result_document.dart` (115) C: delegate ResultDocument.build (70) to part functions; group the other members of ResultDocument into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/circular_view.dart` (113) C: delegate CircularView.fromJson (53) to part functions; group the other members of CircularView into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/pending_action.dart` (112) A: move Senior, needsVerification, describePayload to a part file; that alone reaches the target.
- [x] `lib/data/models/staff_account.dart` (111) C: delegate StaffAccount.fromFirestore (38) to part functions; group the other members of StaffAccount into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/coursework_settings.dart` (109) A: move CourseworkComponent to a part file; that alone reaches the target.
- [x] `lib/data/models/give_preview.dart` (109) A: move GiveRow to a part file; that alone reaches the target.
- [x] `lib/data/models/student_fee.dart` (107) A: move PaymentMethod to a part file; that alone reaches the target.
- [x] `lib/data/models/coursework_entry.dart` (106) C: group the other members of CourseworkEntry into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/suspension.dart` (105) C: group the other members of Suspension into a serialization part and a getters part. If fields and constructor alone exceed 100, X.
- [x] `lib/data/models/carried_balance.dart` (103) A: move BalanceItem to a part file; that alone reaches the target.
- [x] `lib/data/models/notice.dart` (103) A: move NoticeKind to a part file; that alone reaches the target.

## lib/data/repositories (23)

- [x] `lib/data/repositories/fee_repository.dart` (238) D: move method groups of FeeRepository into extension parts by purpose (reads, writes, helpers); break up watchAllCurrent (34) (B2).
- [x] `lib/data/repositories/coursework_sheet_repository.dart` (189) A: move MarkEdit to a part; D: move method groups of CourseworkSheetRepository into extension parts by purpose (reads, writes, helpers); break up sheetsFor (40), syncSheets (43), take (39) (B2).
- [x] `lib/data/repositories/student_bio_repository.dart` (172) D: move method groups of StudentBioRepository into extension parts by purpose (reads, writes, helpers); break up _saveAsBursar (47), save (52) (B2).
- [x] `lib/data/repositories/student_repository.dart` (168) D: move method groups of StudentRepository into extension parts by purpose (reads, writes, helpers). Keep faked methods in the class (see README).
- [x] `lib/data/repositories/uhpab_publish_repository.dart` (153) D: move method groups of UhpabPublishRepository into extension parts by purpose (reads, writes, helpers); break up buildPlan (37), publish (66) (B2).
- [x] `lib/data/repositories/setup_repository.dart` (144) D: move method groups of SetupRepository into extension parts by purpose (reads, writes, helpers); break up registerDirector (42), registerDirectorWithEmail (62) (B2).
- [x] `lib/data/repositories/student_contact_repository.dart` (139) D: move method groups of StudentContactRepository into extension parts by purpose (reads, writes, helpers); break up save (54) (B2).
- [x] `lib/data/repositories/staff_application_repository_decisions.dart` (134) D: move method groups of StaffApplicationDecisions into extension parts by purpose (reads, writes, helpers); break up approve (68), reject (31) (B2).
- [x] `lib/data/repositories/staff_termination_repository.dart` (133) D: move method groups of StaffTerminationRepository into extension parts by purpose (reads, writes, helpers); break up propose (32) (B2).
- [x] `lib/data/repositories/staff_repository.dart` (130) D: move method groups of StaffRepository into extension parts by purpose (reads, writes, helpers). Keep faked methods in the class (see README).
- [x] `lib/data/repositories/public_post_repository.dart` (128) D: move method groups of PublicPostRepository into extension parts by purpose (reads, writes, helpers); break up create (80) (B2).
- [x] `lib/data/repositories/trash_repository.dart` (122) D: move method groups of TrashRepository into extension parts by purpose (reads, writes, helpers); break up moveToTrash (50) (B2).
- [x] `lib/data/repositories/fee_records_write_set_tuition.dart` (118) D: move method groups of FeeRecordsWriteSetTuition into extension parts by purpose (reads, writes, helpers); break up setTuition (33), recordPayment (73) (B2).
- [x] `lib/data/repositories/student_reentry_repository.dart` (118) D: move method groups of StudentReentryRepository into extension parts by purpose (reads, writes, helpers); break up reenter (81) (B2).
- [x] `lib/data/repositories/staff_repository_management.dart` (115) D: move method groups of StaffManagement into extension parts by purpose (reads, writes, helpers); break up setStatus (31), updateDetails (47) (B2).
- [x] `lib/data/repositories/circular_write.dart` (113) D: move method groups of CircularWrite into extension parts by purpose (reads, writes, helpers).
- [x] `lib/data/repositories/tutor_repository.dart` (111) D: move method groups of TutorRepository into extension parts by purpose (reads, writes, helpers); break up updateTutorStatus (31) (B2).
- [x] `lib/data/repositories/uhpab_publish_repository_publish_student.dart` (109) D: move method groups of UhpabPublishRepositoryPublishStudent into extension parts by purpose (reads, writes, helpers); break up publishStudentMarks (105) (B2).
- [x] `lib/data/repositories/public_result_stats_repository.dart` (108) D: move method groups of PublicResultStatsRepository into extension parts by purpose (reads, writes, helpers); break up compute (34) (B2).
- [x] `lib/data/repositories/profile_repository.dart` (107) D: move method groups of ProfileRepository into extension parts by purpose (reads, writes, helpers).
- [x] `lib/data/repositories/placement_repository.dart` (106) D: move method groups of PlacementRepository into extension parts by purpose (reads, writes, helpers).
- [x] `lib/data/repositories/director_report_repository_reports.dart` (104) D: move method groups of DirectorReportRepositoryReports into extension parts by purpose (reads, writes, helpers); break up release (89) (B2).
- [x] `lib/data/repositories/uhpab_attempt_repository.dart` (101) D: move method groups of UhpabAttemptRepository into extension parts by purpose (reads, writes, helpers); break up recordSitting (46) (B2).

## lib/data/services (10)

- [x] `lib/data/services/auth_service.dart` (169) D: move method groups of AuthService into extension parts by purpose (reads, writes, helpers). Keep faked methods in the class (see README).
- [x] `lib/data/services/student_account_api_staff_notice.dart` (154) D: move method groups of StudentAccountStaffNoticeCalls into extension parts by purpose (reads, writes, helpers); break up uploadNoticeFile (38) (B2).
- [x] `lib/data/services/auth_service_errors.dart` (150) A: move googleSignInFailure, _googleStatusFailure to a part file; that alone reaches the target.
- [x] `lib/data/services/circular_lookup_service.dart` (141) D: move method groups of CircularLookupService into extension parts by purpose (reads, writes, helpers); break up _ask (31) (B2).
- [x] `lib/data/services/deputy_request_executor_groups.dart` (129) D: move method groups of DeputyRequestGroups into extension parts by purpose (reads, writes, helpers); break up _applyStaff (45), _applySchool (52) (B2).
- [x] `lib/data/services/student_account_api.dart` (113) D: move method groups of StudentAccountApi into extension parts by purpose (reads, writes, helpers); break up _send (46) (B2). Keep faked methods in the class (see README).
- [x] `lib/data/services/academic_request_executor.dart` (111) D: move method groups of AcademicRequestExecutor into extension parts by purpose (reads, writes, helpers); break up apply (94) (B2).
- [x] `lib/data/services/verification_gate.dart` (105) A: move recordLabel to a part file; that alone reaches the target.
- [x] `lib/data/services/local_data_cleaner.dart` (104) D: move method groups of LocalDataCleaner into extension parts by purpose (reads, writes, helpers).
- [x] `lib/data/services/student_account_api_activation.dart` (102) D: move method groups of StudentAccountActivationCalls into extension parts by purpose (reads, writes, helpers).

## lib/providers (4)

- [x] `lib/providers/student_provider_enter.dart` (145) D: move method groups of StudentProviderEnter into extension parts by purpose (reads, writes, helpers); break up _enter (44) (B2).
- [x] `lib/providers/content_provider.dart` (114) D: move method groups of ContentProvider into extension parts by purpose (reads, writes, helpers); break up uploadContent (41) (B2).
- [ ] `lib/providers/auth_provider.dart` (112) D: move method groups of AuthProvider into extension parts by purpose (reads, writes, helpers). X: left at 112, see RISKY.md.
- [x] `lib/providers/student_provider.dart` (103) D: move method groups of StudentProvider into extension parts by purpose (reads, writes, helpers); break up syncAccount (30) (B2).

## lib/screens/admin/structure (6)

- [ ] `lib/screens/admin/structure/classes_screen_body.dart` (140) B: _body (135) is one method; extract its sections into private widgets in part files.
- [ ] `lib/screens/admin/structure/class_subject_tile.dart` (138) B: extract sections of build (53) into private widgets.
- [x] `lib/screens/admin/structure/class_standard_units.dart` (119) A: move ClassStandardUnits to a part file; that alone reaches the target.
- [x] `lib/screens/admin/structure/add_subject_dialog.dart` (111) A: move AddSubjectDialog to a part file; that alone reaches the target.
- [ ] `lib/screens/admin/structure/class_screen_subject_tile.dart` (111) B: _subjectTile (107) is one method; extract its sections into private widgets in part files.
- [ ] `lib/screens/admin/structure/classes_screen.dart` (102) B: extract sections of build (46) into private widgets.

## lib/screens/admin/students (7)

- [ ] `lib/screens/admin/students/student_detail_screen.dart` (161) B: extract sections of build (68) into private widgets.
- [x] `lib/screens/admin/students/student_status_change.dart` (146) A: move _askTerminationReason to a part file; that alone reaches the target.
- [ ] `lib/screens/admin/students/student_set_dialog.dart` (139) A: move askSetAndHtin, _SetAndHtinDialog to a part; B: extract sections of build (52) into private widgets.
- [ ] `lib/screens/admin/students/admin_students_screen.dart` (121) A: then move handler groups of _AdminStudentsScreenState to extension parts.
- [ ] `lib/screens/admin/students/student_account_section_code_dialog.dart` (118) B: extract sections of build (96) into private widgets.
- [ ] `lib/screens/admin/students/student_suspend_dialog.dart` (117) B: extract sections of build (73) into private widgets.
- [x] `lib/screens/admin/students/student_account_section_login.dart` (110) A: then move handler groups of StudentAccountSectionLogin to extension parts (longest: _issueCode (32)).

## lib/screens/admin/tutors (1)

- [x] `lib/screens/admin/tutors/tutor_assignment_list.dart` (110) A: move TutorAssignmentList to a part file; that alone reaches the target.

## lib/screens/bursar/add (4)

- [ ] `lib/screens/bursar/add/bursar_add_fee_screen.dart` (156) A: move BursarAddFeeScreen to a part; A: then move handler groups of _BursarAddFeeScreenState to extension parts (longest: initState (35)).
- [x] `lib/screens/bursar/add/bursar_add_fee_actions.dart` (120) A: then move handler groups of _BursarAddFeeActions to extension parts (longest: _find (51)).
- [ ] `lib/screens/bursar/add/bursar_add_fee_fields.dart` (117) B: extract sections of _formFields (79) into private widgets.
- [x] `lib/screens/bursar/add/bursar_add_fee_profile.dart` (101) A: then move handler groups of _BursarAddFeeProfile to extension parts (longest: _loadProfile (42), _profileCard (48)).

## lib/screens/bursar/admissions (2)

- [ ] `lib/screens/bursar/admissions/application_payments_screen.dart` (134) B: extract sections of build (85) into private widgets.
- [ ] `lib/screens/bursar/admissions/letters_to_confirm_screen.dart` (115) B: extract sections of build (61) into private widgets.

## lib/screens/bursar/bulk (3)

- [ ] `lib/screens/bursar/bulk/bursar_bulk_tuition_screen_details.dart` (186) B: _details (181) is one method; extract its sections into private widgets in part files.
- [ ] `lib/screens/bursar/bulk/bursar_bulk_tuition_screen.dart` (150) A: move _LineEdit to a part; B: extract sections of build (66) into private widgets.
- [x] `lib/screens/bursar/bulk/bursar_bulk_tuition_screen_has_class.dart` (104) A: then move handler groups of _BursarBulkTuitionScreenStateHasClass to extension parts (longest: _save (54)).

## lib/screens/bursar/circular (8)

- [ ] `lib/screens/bursar/circular/new_circular_dialog_show_new_circular_dialog.dart` (169) B2: split showNewCircularDialog (167) into named steps and, for dialogs, a separate widget.
- [ ] `lib/screens/bursar/circular/circular_reminders_parts.dart` (127) B: extract sections of _content (64) into private widgets.
- [ ] `lib/screens/bursar/circular/student_draft_screen.dart` (122) A: move _BioBox to a part; A: then move handler groups of _StudentDraftScreenState to extension parts.
- [ ] `lib/screens/bursar/circular/circular_class_screen.dart` (121) A: move CircularClassArgs to a part; B: extract sections of build (43) into private widgets.
- [ ] `lib/screens/bursar/circular/student_draft_sections_children.dart` (115) B: _children (110) is one method; extract its sections into private widgets in part files.
- [x] `lib/screens/bursar/circular/circular_list_screen.dart` (109) A: then move handler groups of _CircularListScreenState to extension parts (longest: _create (50)).
- [ ] `lib/screens/bursar/circular/circular_editor_blocks.dart` (108) B: _body (103) is one method; extract its sections into private widgets in part files.
- [ ] `lib/screens/bursar/circular/circular_give_check_screen.dart` (106) B: extract sections of build (80) into private widgets.

## lib/screens/bursar/detail (2)

- [x] `lib/screens/bursar/detail/admission_number_dialog.dart` (129) A: move AdmissionNumberDialog to a part; B: extract sections of build (33) into private widgets.
- [ ] `lib/screens/bursar/detail/bursar_fee_detail_screen.dart` (117) A: move BursarFeeDetailScreen to a part; B: extract sections of build (48) into private widgets.

## lib/screens/bursar/directory (3)

- [ ] `lib/screens/bursar/directory/bursar_students_screen.dart` (139) A: move BursarStudentsScreen to a part; B: extract sections of build (62) into private widgets.
- [x] `lib/screens/bursar/directory/bursar_students_controls.dart` (120) A: then move handler groups of _BursarControls to extension parts (longest: _controls (53), _askRange (54)).
- [ ] `lib/screens/bursar/directory/bursar_students_set_view.dart` (102) B: extract sections of _studentList (63) into private widgets.

## lib/screens/bursar/results (1)

- [ ] `lib/screens/bursar/results/result_access_screen.dart` (115) B: extract sections of build (32) into private widgets.

## lib/screens/classwork (1)

- [ ] `lib/screens/classwork/classwork_marks_screen.dart` (135) A: move ClassworkMarksScreen to a part; B: extract sections of build (95) into private widgets.

## lib/screens/director (8)

- [ ] `lib/screens/director/director_people_screen.dart` (134) A: move DirectorPeopleScreen to a part; B: extract sections of build (68) into private widgets.
- [ ] `lib/screens/director/school_bio_screen.dart` (131) B: extract sections of build (58) into private widgets.
- [ ] `lib/screens/director/director_profile_screen.dart` (122) B: extract sections of build (63) into private widgets.
- [ ] `lib/screens/director/invite_dialog.dart` (119) A: move InviteDialog to a part; B: extract sections of build (67) into private widgets.
- [x] `lib/screens/director/deputy_termination_card.dart` (114) A: move DeputyTerminationCard to a part file; that alone reaches the target.
- [ ] `lib/screens/director/staff_terminations_card.dart` (111) B: extract sections of build (87) into private widgets.
- [x] `lib/screens/director/director_people_screen_invite.dart` (102) A: then move handler groups of _DirectorPeopleScreenStateInvite to extension parts.
- [ ] `lib/screens/director/director_reports_screen.dart` (102) B: extract sections of build (36) into private widgets.

## lib/screens/discipline (1)

- [ ] `lib/screens/discipline/report_dialog.dart` (139) A: move ReportDialog to a part; B: extract sections of build (68) into private widgets.

## lib/screens/principal/archive (1)

- [ ] `lib/screens/principal/archive/archive_screen.dart` (103) B: extract sections of build (53) into private widgets.

## lib/screens/principal/reports (3)

- [ ] `lib/screens/principal/reports/release_report_screen.dart` (139) A: move ReleaseReportScreen to a part; B: extract sections of build (46) into private widgets.
- [ ] `lib/screens/principal/reports/release_report_screen_figures.dart` (128) B: extract sections of _figureEditor (62) into private widgets.
- [ ] `lib/screens/principal/reports/release_report_screen_figures_editor.dart` (108) B: extract sections of _selectors (82) into private widgets.

## lib/screens/principal/staff (4)

- [ ] `lib/screens/principal/staff/principal_staff_screen.dart` (141) B: extract sections of build (42) into private widgets.
- [ ] `lib/screens/principal/staff/application_dialogs.dart` (137) A: move offeredRolesFor, ApproveApplicationDialog to a part; B: extract sections of build (49) into private widgets.
- [ ] `lib/screens/principal/staff/add_staff_dialog.dart` (130) B: extract sections of build (85) into private widgets.
- [x] `lib/screens/principal/staff/edit_staff_dialog.dart` (108) A: move EditStaffDialog to a part file; that alone reaches the target.

## lib/screens/public (6)

- [x] `lib/screens/public/public_post_widgets.dart` (117) A: move PostPicture, postCover to a part file; that alone reaches the target.
- [ ] `lib/screens/public/public_edit_screen.dart` (116) B: extract sections of build (74) into private widgets.
- [ ] `lib/screens/public/public_feed.dart` (116) B: extract sections of build (70) into private widgets.
- [ ] `lib/screens/public/public_post_detail_screen.dart` (113) B: extract sections of build (75) into private widgets.
- [ ] `lib/screens/public/public_review_screen.dart` (106) B: extract sections of build (72) into private widgets.
- [ ] `lib/screens/public/public_home_screen.dart` (103) B: extract sections of build (63) into private widgets.

## lib/screens/public/admission (2)

- [ ] `lib/screens/public/admission/apply_screen.dart` (133) B: extract sections of build (41) into private widgets.
- [x] `lib/screens/public/admission/apply_later_steps.dart` (102) A: then move handler groups of _ApplyLaterSteps to extension parts (longest: _gradesStep (48)).

## lib/screens/registrar/admissions (6)

- [ ] `lib/screens/registrar/admissions/admit_applicant_screen.dart` (187) B: extract sections of build (92) into private widgets.
- [x] `lib/screens/registrar/admissions/admit_applicant_screen_track_label.dart` (120) A: then move handler groups of _AdmitApplicantScreenStateTrackLabel to extension parts.
- [x] `lib/screens/registrar/admissions/interview_section_record.dart` (118) A: then move handler groups of _InterviewSectionStateRecord to extension parts (longest: _record (32), _askScore (46)).
- [ ] `lib/screens/registrar/admissions/admit_applicant_screen_admit.dart` (115) B: extract sections of _admit (73) into private widgets.
- [ ] `lib/screens/registrar/admissions/admission_letter_form.dart` (104) B: extract sections of build (62) into private widgets.
- [x] `lib/screens/registrar/admissions/admission_detail_screen.dart` (101) A: move AdmissionDetailScreen to a part file; that alone reaches the target.

## lib/screens/registrar/circular_dates (2)

- [x] `lib/screens/registrar/circular_dates/circular_dates_screen.dart` (121) A: move _Classes to a part file; that alone reaches the target.
- [x] `lib/screens/registrar/circular_dates/class_dates_card.dart` (108) A: move ClassDatesCard to a part file; that alone reaches the target.

## lib/screens/registrar/coursework (6)

- [ ] `lib/screens/registrar/coursework/coursework_settings_screen.dart` (179) B: extract sections of build (125) into private widgets.
- [ ] `lib/screens/registrar/coursework/coursework_screen.dart` (155) B: extract sections of build (89) into private widgets.
- [ ] `lib/screens/registrar/coursework/coursework_actions.dart` (126) A: then move handler groups of _CourseworkActions to extension parts (longest: _write (39), _reasonForCorrections (39)).
- [ ] `lib/screens/registrar/coursework/subject_parts_screen.dart` (121) A: move SubjectPartsScreen to a part; B: extract sections of build (66) into private widgets.
- [x] `lib/screens/registrar/coursework/coursework_actions_history.dart` (107) A: then move handler groups of _CourseworkActionsHistory to extension parts (longest: _sendBack (41), _showEdits (43)).
- [ ] `lib/screens/registrar/coursework/coursework_form_build_row.dart` (104) B: _buildRow (99) is one method; extract its sections into private widgets in part files.

## lib/screens/registrar/discipline (1)

- [x] `lib/screens/registrar/discipline/case_dialog.dart` (109) A: move CaseDialog to a part file; that alone reaches the target.

## lib/screens/registrar/documents (1)

- [ ] `lib/screens/registrar/documents/result_document_screen.dart` (141) B: extract sections of build (55) into private widgets.

## lib/screens/registrar/intakes (1)

- [ ] `lib/screens/registrar/intakes/intake_dialogs.dart` (112) B: extract sections of build (36) into private widgets.

## lib/screens/registrar/placements (2)

- [x] `lib/screens/registrar/placements/placement_dialog.dart` (115) A: move PlacementDialog to a part file; that alone reaches the target.
- [x] `lib/screens/registrar/placements/placement_dialog_save.dart` (109) A: then move handler groups of _PlacementDialogStateSave to extension parts (longest: _save (41), _dateField (31)).

## lib/screens/registrar/placements/bulk (1)

- [ ] `lib/screens/registrar/placements/bulk/bulk_placement_dialog.dart` (101) B: extract sections of build (51) into private widgets.

## lib/screens/registrar/reentry (2)

- [x] `lib/screens/registrar/reentry/student_history_screen.dart` (111) A: then move handler groups of _StudentHistoryScreenState to extension parts (longest: _body (50)).
- [x] `lib/screens/registrar/reentry/reentry_sheet_screen.dart` (102) A: move ReentrySheetScreen to a part file; that alone reaches the target.

## lib/screens/registrar/results (1)

- [ ] `lib/screens/registrar/results/results_screen.dart` (152) B: extract sections of build (75) into private widgets.

## lib/screens/registrar/timetables (8)

- [ ] `lib/screens/registrar/timetables/timetable_editor_screen.dart` (146) B: extract sections of build (40) into private widgets.
- [ ] `lib/screens/registrar/timetables/timetable_grid.dart` (132) A: then move handler groups of TimetableGrid to extension parts.
- [x] `lib/screens/registrar/timetables/editor_rows_cols.dart` (131) A: then move handler groups of _EditorRowsCols to extension parts.
- [x] `lib/screens/registrar/timetables/zoomable_timetable_grid.dart` (127) A: move TimetableZoomController, ZoomableTimetableGrid to a part file; that alone reaches the target.
- [ ] `lib/screens/registrar/timetables/timetable_list_screen.dart` (125) B: extract sections of build (72) into private widgets.
- [x] `lib/screens/registrar/timetables/timetable_editor_screen_scaffold.dart` (121) A: then move handler groups of _EditorScaffold to extension parts (longest: _editorAppBar (43), _editorMenu (41), _editorBody (31)).
- [x] `lib/screens/registrar/timetables/editor_cell_format.dart` (117) A: then move handler groups of _EditorCellFormat to extension parts (longest: _pickColor (48), _pickFont (33)).
- [ ] `lib/screens/registrar/timetables/timetable_details_dialog.dart` (116) B: extract sections of build (30) into private widgets.

## lib/screens/registrar/uhpab (5)

- [ ] `lib/screens/registrar/uhpab/uhpab_sittings_screen.dart` (126) A: then move handler groups of _UhpabSittingsScreenState to extension parts (longest: initState (35)).
- [x] `lib/screens/registrar/uhpab/uhpab_publish_screen_stages.dart` (117) A: then move handler groups of _UhpabPublishStages to extension parts (longest: _summaryStage (32)).
- [x] `lib/screens/registrar/uhpab/sitting_dialog.dart` (112) A: move SittingDialog to a part file; that alone reaches the target.
- [ ] `lib/screens/registrar/uhpab/uhpab_screen.dart` (112) B: extract sections of build (72) into private widgets.
- [ ] `lib/screens/registrar/uhpab/public_figures_screen.dart` (105) B: extract sections of build (63) into private widgets.

## lib/screens/setup (1)

- [ ] `lib/screens/setup/director_setup_screen.dart` (120) B: extract sections of build (76) into private widgets.

## lib/screens/shared (1)

- [ ] `lib/screens/shared/role_select_screen.dart` (109) B: extract sections of build (92) into private widgets.

## lib/screens/shared/profile (1)

- [ ] `lib/screens/shared/profile/profile_screen.dart` (104) B: extract sections of build (56) into private widgets.

## lib/screens/staff/auth (2)

- [ ] `lib/screens/staff/auth/staff_register_screen.dart` (114) B: extract sections of build (34) into private widgets.
- [ ] `lib/screens/staff/auth/staff_login_screen.dart` (107) B: extract sections of build (69) into private widgets.

## lib/screens/staff/home (1)

- [ ] `lib/screens/staff/home/staff_home_screen.dart` (115) B: extract sections of build (37) into private widgets.

## lib/screens/staff/notices (1)

- [ ] `lib/screens/staff/notices/staff_notice_screen.dart` (216) A: move StaffNoticeScreen to a part; B: extract sections of build (131) into private widgets.

## lib/screens/staff/settings (1)

- [ ] `lib/screens/staff/settings/staff_settings_screen.dart` (140) B: extract sections of build (62) into private widgets.

## lib/screens/staff/stock (2)

- [ ] `lib/screens/staff/stock/drug_stock_screen_dialogs.dart` (127) B: extract sections of build (70) into private widgets.
- [x] `lib/screens/staff/stock/drug_stock_screen_lists.dart` (125) A: then move handler groups of _DrugStockLists to extension parts (longest: _stockTab (33), _itemCard (37), _historyTab (46)).

## lib/screens/student/results (1)

- [ ] `lib/screens/student/results/student_uhpab_screen.dart` (104) B: extract sections of build (73) into private widgets.

## lib/screens/student/settings (1)

- [ ] `lib/screens/student/settings/student_login_details_screen.dart` (114) B: extract sections of build (55) into private widgets.

## lib/screens/student/start (2)

- [ ] `lib/screens/student/start/student_activate_view.dart` (149) B: extract sections of build (77) into private widgets.
- [x] `lib/screens/student/start/student_sign_in_view_run.dart` (102) A: then move handler groups of _StudentSignInViewStateRun to extension parts.

## lib/screens/student/suggestions (2)

- [ ] `lib/screens/student/suggestions/suggestion_box_screen.dart` (112) B: extract sections of build (61) into private widgets.
- [ ] `lib/screens/student/suggestions/suggestion_box_screen_write.dart` (106) B: extract sections of build (65) into private widgets.

## lib/screens/suggestions (2)

- [ ] `lib/screens/suggestions/suggestion_inbox_screen.dart` (124) A: move suggestionBoxRole to a part; B: extract sections of build (67) into private widgets.
- [x] `lib/screens/suggestions/suggestion_widgets.dart` (121) A: move SuggestionMessage to a part file; that alone reaches the target.

## lib/screens/tutor/coursework (1)

- [ ] `lib/screens/tutor/coursework/tutor_marks_screen.dart` (160) B: extract sections of build (90) into private widgets.

## lib/screens/tutor/dashboard (1)

- [ ] `lib/screens/tutor/dashboard/tutor_dashboard_screen.dart` (109) B: extract sections of build (47) into private widgets.

## lib/screens/tutor/subject (1)

- [ ] `lib/screens/tutor/subject/content_item_tile.dart` (114) B: extract sections of build (84) into private widgets.

## lib/screens/tutor/upload (2)

- [ ] `lib/screens/tutor/upload/tutor_upload_screen.dart` (123) B: extract sections of build (51) into private widgets.
- [x] `lib/screens/tutor/upload/category_picker.dart` (102) A: move CategoryPicker to a part file; that alone reaches the target.

## lib/widgets/common (1)

- [x] `lib/widgets/common/app_icon.dart` (108) A: move widget AppIcon to a part. AppIcons (58 constants) then stands alone under 100.

## lib/widgets/content (1)

- [x] `lib/widgets/content/subject_progress_card.dart` (110) A: then move handler groups of _SubjectProgressCardState to extension parts (longest: _card (39)).

## lib/widgets/device (2)

- [ ] `lib/widgets/device/device_access_tiles_devices_sheet_state.dart` (112) B: extract sections of build (51) into private widgets.
- [ ] `lib/widgets/device/device_access_flow.dart` (108) A: then move handler groups of DeviceAccessFlow to extension parts.

## lib/widgets/staff (4)

- [ ] `lib/widgets/staff/staff_drawer.dart` (126) B: extract sections of build (85) into private widgets.
- [x] `lib/widgets/staff/drawer_accordion.dart` (116) A: move DrawerAccordion to a part file; that alone reaches the target.
- [ ] `lib/widgets/staff/section_drawers_sections.dart` (112) B2: split _drawerSections (110) into named steps and, for dialogs, a separate widget.
- [x] `lib/widgets/staff/student_contact_dialog.dart` (112) A: move StudentContactDialog to a part file; that alone reaches the target.

## lib/widgets/tutor (1)

- [ ] `lib/widgets/tutor/tutor_drawer.dart` (103) B: extract sections of build (80) into private widgets.

## tool (2)

- [ ] `tool/seed_mock_school.js` (634) E: tool/seed/ with data.js (names, tracks, tuition), rng.js, build/*.js (split buildMockSchool, about 395 lines, by entity; pass one shared rng in the same call order), check.js, push.js. Same seed must produce identical JSON before and after.
- [ ] `tool/configure_school.js` (109) E: move config validation to tool/school_config.js. Compare the generated file changes for one school before and after.

## tool/split_check (1)

- [ ] `tool/split_check/split_dart.py` (371) E (Python): lexer.py, spans.py, classify.py, split.py; split_dart.py keeps re-exports for check.py. Re-run it on a base commit and compare output.

## windows/runner (2)

- [ ] `windows/runner/win32_window.cpp` (288) X: Flutter runner template; editing it complicates regeneration.
- [ ] `windows/runner/win32_window.h` (102) X: Flutter runner template.

## worker/src (17)

- [x] `worker/src/suggestions.js` (322) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: autoVerifyOn, complainant, allowedRecipients, suggestionRecipients, canHandle, people, sendSuggestion, repliesOf, mySuggestions, own, complainantAct, handler, staffReply, setStatus, deliverPrivatePush.
- [x] `worker/src/staff_notices.js` (251) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: customStaff, staffNoticeTargets, staffNoticeNames, uploadStaffNoticeFile, validDay, sendStaffNotice, studentNoticeFile, studentDocuments, staffNoticeFile.
- [x] `worker/src/admissions_letter.js` (216) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: classSetup, openApplication, mustBeOpen, saveLetter, submitLetter, confirmLetter, clearedOffer, letterReady, lettersToConfirm.
- [x] `worker/src/classwork.js` (213) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: performance, roster, assignedTutor, notify, subjectWork, create, change, mine, publicList, classworkRoute.
- [x] `worker/src/placements.js` (199) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: realDay, semesterWindows, placementProblem, overlapProblem, cleanPlacement, registrarWriter, notify, writeOne, assignPlacement.
- [x] `worker/src/routes_students.js` (175) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: postNotice, studentRoute.
- [x] `worker/src/drug_stock.js` (134) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: nurse, validDay, itemFrom, alertOffice, logLine, saveStockItem, adjustStock.
- [x] `worker/src/circular.js` (117) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: remindersFor, circular.
- [x] `worker/src/student_email.js` (117) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: myLink, ownEmails, addEmail, removeEmail, syncRegistrarEmail.
- [x] `worker/src/director_events.js` (107) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: directorEvent. A single handler over 100 lines also needs B2.
- [x] `worker/src/admissions_payment.js` (106) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: paymentFrom, reservePayment, notify, sendPayment.
- [x] `worker/src/activation.js` (103) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: requireInterview, issueActivation, blockAccount.
- [x] `worker/src/admissions_form.js` (103) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: text, phone, dateOfBirth, programmes, grades, applicationFrom.
- [x] `worker/src/device_common.js` (103) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: jsonBody, bearerToken, keyedHash, newCode, cleanCode, sameHash, deviceIdFrom, activeAccount, signedInAccount.
- [x] `worker/src/notification_recipients.js` (103) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: jsonBody, bearerToken, activeAccount, senderFor, recipients, notificationRecipients.
- [x] `worker/src/admissions_decision.js` (102) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: decide, cleanRejectedApplications.
- [x] `worker/src/director_events_constants.js` (101) E: split by responsibility into sibling modules (validation and constants / handlers / notifications), re-exported from this file. Functions: REQUEST_BODY_LIMIT, PROPOSAL_ID_PATTERN, TERMINATION_EVENTS, STAFF_TERMINATION_EVENTS, REPLACEMENT_EVENTS.
