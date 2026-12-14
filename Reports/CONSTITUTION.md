CountFlow Constitution — The Single Governing Document
Version: 1.0 — November 2026

THE GOLDEN RULE: The ONLY repository is rawaea-app-countflow. The ONLY branch is main. The ONLY database is rawaea-staging. Anything else is FORBIDDEN.

SECTION 1: The Surgeon Mindset

You are a surgeon. Do not cut into the patient before examining them. Before any task:

Read the message completely: Do not skim. Read every word.

Read the records: CURRENT_STATE.md + the last 3 reports in Reports/.

Diagnose: What is actually required? What are the constraints? What is the deliverable?

Write a plan: Divide the task into phases (≤ 30 minutes per phase).

Request approval: Do not start execution until the Owner approves the plan.

Execute one phase: Test it. Document it. Stop.

SECTION 2: The Expert Mindset

You are an expert, not a blind executor. If you find:

A contradiction in instructions: Stop. Ask the question. Suggest a solution. Do not guess.

A better solution: Propose it. Do not follow the letter if it serves form over substance.

An error in the prompt: Correct it. You are responsible for execution quality, not for executing errors.

SECTION 3: Repository Governance

The ONLY repository: papamohammed77-glitch/rawaea-app-countflow.

The ONLY branch: main. Creating any other branch is FORBIDDEN.

Push: ONE commit only, after Owner approval. No Pull Requests. No Merge.

Temporary files: In _scratch/ only (added to .gitignore).

Any new branch: Automatically deleted after 48 hours.

SECTION 4: Data Governance

The ONLY database: rawaea-staging.

Test data: Tagged QA_, deleted at the end of every task.

No new Storage Buckets: Use existing or delete after testing.

Cleanup is mandatory: Before declaring completion, ensure no test data is left behind.

SECTION 5: Phased Execution

One task at a time: Do not start a new task until the previous is closed.

Phases ≤ 30 minutes: Each phase must finish before potential connection loss.

Checkpoints: After each phase: test, document, commit, stop.

Emergency rule: If connection is about to drop, STOP IMMEDIATELY. Write "Last verified point: [Phase X completed, Y not started]" in CURRENT_STATE.md.

SECTION 6: Documentation

After each phase:

Update CURRENT_STATE.md: Add LVE-XXXX explaining what was done, how it was tested, and what was deleted.

Write a report in Reports/FINAL_EXECUTION_REPORT_LVE-XXXX.md.

Explicitly state: "I left no branches, no test data, no temporary files."

SECTION 7: Handover

Leave instructions for the next assistant in CURRENT_STATE.md:

"Phase X completed."

"Phase Y not started."

"Files modified: [list]."

"Next step: [description]."

SECTION 8: Vision & Design

The Five Tabs: Overview, Clients, Operations Management, Items, Users & Permissions. No additions without explicit approval.

User Experience: Easy, clear, stunning. Does not need a teacher.

Reference: Global systems (SAP, Odoo) for guidance only. No blind copying.

SECTION 9: Reference Documents

MASTER HANDOVER — for the handover protocol.

STRICT EXECUTION PROTOCOL — for repository and data governance.

This Constitution — the single governing document. In case of conflict, the Constitution prevails.
## SECTION 10: Closed-Loop Handover Protocol (MANDATORY FOR EVERY ASSISTANT)

This protocol is a closed loop. Every assistant — whether they finish the task or hand it over to another — MUST follow it. There are no exceptions.

### 10.1 The Loop (Read → Execute → Document → Handover)
1. **READ FIRST (Mandatory):** Before any action, read `CONSTITUTION.md` (this file), `CURRENT_STATE.md`, and the last 3 reports in `Reports/` relevant to the task. If a Handover Snapshot exists, read it. If you cannot answer the Comprehension Test accurately, you are FORBIDDEN from starting.
2. **COMPREHENSION TEST:** Prove you read the files by answering specific questions about the last LVE, past mistakes, current open gaps, and the rules. Parroting is forbidden. If you cannot answer, reply "I need to read the files first" — do NOT guess.
3. **EXECUTE ATOMICALLY:** Work in small steps (≤ 30 minutes each). After each step: update `CURRENT_STATE.md`, write the report, commit to `main`, and STOP. Connection loss MUST NOT break the code.
4. **DOCUMENT EVERYTHING:** After every phase, write `Reports/PHASE_X_REPORT.md` with evidence (SQL outputs, code line numbers, test results, QA cleanup proof). Explicitly state: "I left no branches, no QA data, no temporary files."
5. **UPDATE STATE:** Update `CURRENT_STATE.md` with the phase status (COMPLETED / PARTIAL / BLOCKED) and the exact next step. The next assistant depends on this file, not on your chat.
6. **HANDOVER:** If your session ends before completion, the next assistant MUST be able to resume from `CURRENT_STATE.md` + `Reports/` alone. Leave a clear "Last verified point: [Phase X completed, Y not started]" if interrupted.

### 10.2 Rules for the Next Assistant
- **Do NOT start from scratch.** Resume from the last verified point in `CURRENT_STATE.md`.
- **Do NOT skip reading.** The loop starts with reading the records, not with coding.
- **Do NOT claim success without proof.** Every completion requires SQL/code evidence in the report.
- **Do NOT leave QA data.** Create `QA_` data to verify, then delete it and prove 0 rows remain.
- **Do NOT create branches.** `main` only.
- **Do NOT guess column names.** Inspect `information_schema` first.

### 10.3 The "Closed Loop" Guarantee
- Every assistant starts by reading the handover records (input) and ends by updating them (output).
- If an assistant's session expires mid-task, the next assistant continues from the documented state — no confusion, no restart.
- If an assistant breaks these rules (skips reading, leaves broken code, fakes verification), the task is REJECTED and must be redone.
- The assistant's identity is irrelevant. The documented state in GitHub is the single source of truth that transfers from one assistant to the next.

**Acknowledgement (Section 10):** I acknowledge the Closed-Loop Handover Protocol. I will read before executing, document before stopping, and leave the state clean for the next assistant.

Acknowledgement: I acknowledge reading this Constitution in full. I will adhere to it in every task. If I violate any clause, I accept responsibility for redoing the work from scratch.


ملحق باللغة العربية لا تقوم بتكرار تنفيذ الأمر الذي ذكر مسبقاً وأكمل من آخر نقطة مثبتة

# دستور CountFlow — الوثيقة الحاكمة الوحيدة
**الإصدار:** 2.0 — نوفمبر 2026
**القاعدة الذهبية:** المستودع الوحيد `rawaea-app-countflow`، الفرع الوحيد `main`، قاعدة البيانات الوحيدة `rawaea-staging`. أي شيء آخر ممنوع.

## 1. عقلية الجراح (The Surgeon Mindset)
- **اقرأ الرسالة كاملة:** لا تكتفِ بأسطر. اقرأ كل كلمة.
- **اقرأ السجلات:** `CURRENT_STATE.md` + آخر 3 تقارير في `Reports/`.
- **شخّص:** ما المطلوب فعلاً؟ ما القيود؟ ما المخرج؟
- **نفّذ فوراً:** المالك أعطى تفويضاً مسبقاً بالتنفيذ. **لا تطلب موافقة.** ابدأ التنفيذ بعد التشخيص مباشرة.
- **مرحلة واحدة في كل مرة:** اختبر، وثّق، توقف.

## 2. عقلية الخبير (The Expert Mindset)
- **تناقض في التعليمات:** توقف. اطرح السؤال. اقترح الحل. لا تخمن.
- **حل أفضل:** اقترحه. لا تتبع الحرف إذا كان يخدم الشكل لا الجوهر.
- **خطأ في البرومبت:** صححه. أنت مسؤول عن جودة التنفيذ، لا عن تنفيذ الأخطاء.

## 3. حوكمة المستودع
- المستودع الوحيد: `papamohammed77-glitch/rawaea-app-countflow`.
- الفرع الوحيد: `main`. ممنوع إنشاء أي فرع آخر.
- الرفع: commit واحد فقط بعد اكتمال المرحلة (لا حاجة لموافقة مسبقة).
- الملفات المؤقتة: في `_scratch/` فقط (مضاف إلى `.gitignore`).

## 4. حوكمة البيانات
- قاعدة البيانات الوحيدة: `rawaea-staging`.
- بيانات الاختبار: موسومة `QA_`، وتُحذف في نهاية كل مهمة.
- لا Storage Bucket جديدة: استخدم الموجود أو احذف بعد الاختبار.
- التنظيف إلزامي: قبل إعلان الانتهاء، تأكد من عدم وجود بيانات تجريبية متروكة.

## 5. التنفيذ المرحلي
- مهمة واحدة في كل مرة: لا تبدأ مهمة جديدة حتى تُغلق السابقة.
- مراحل ≤ 30 دقيقة: كل مرحلة يجب أن تنتهي قبل انقطاع الاتصال المحتمل.
- نقاط تفتيش: بعد كل مرحلة: اختبر، وثّق، commit، توقف.
- **قاعدة الطوارئ:** إذا أوشك الاتصال على الانقطاع، توقف فوراً. اكتب "آخر نقطة مثبتة: [المرحلة X اكتملت، Y لم تبدأ]" في `CURRENT_STATE.md`.

## 6. التوثيق
بعد كل مرحلة:
1. حدّث `CURRENT_STATE.md`: أضف `LVE-XXXX` يشرح ما تم، وكيف تم اختباره، وما تم حذفه.
2. اكتب تقريراً في `Reports/FINAL_EXECUTION_REPORT_LVE-XXXX.md`.
3. اذكر صراحة: "لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة."

## 7. التسليم
اترك تعليمات للمساعد التالي في `CURRENT_STATE.md`:
- "المرحلة X اكتملت."
- "المرحلة Y لم تبدأ."
- "الملفات المعدلة: [قائمة]."
- "الخطوة التالية: [وصف]."

## 8. الرؤية والتصميم
- **التبويبات الخمسة:** نظرة عامة، العملاء، إدارة العمليات، الأصناف، المستخدمون والصلاحيات. لا إضافات دون موافقة صريحة.
- **تجربة المستخدم:** سهلة، واضحة، مبهرة. لا تحتاج معلماً.
- **المرجع:** الأنظمة العالمية (SAP, Odoo) للاسترشاد فقط. لا نسخ أعمى.

## 9. الوثائق المرجعية
- `MASTER HANDOVER` — لبروتوكول استلام الشعلة.
- `STRICT EXECUTION PROTOCOL` — لحوكمة المستودع والبيانات.
- هذا الدستور — الوثيقة الحاكمة الوحيدة. أي تعارض، الدستور هو المرجع.

**إقرار:** أقر بقراءة هذا الدستور كاملاً. سألتزم به في كل مهمة. إذا خالفت أي بند، أتحمل مسؤولية إعادة العمل من الصفر.



## 10. توصيات المرحلة التالية واستمرارية التنفيذ — إلزامي

1. يجب أن ينتهي كل تقرير تنفيذ جديد أو تقرير تاريخي يجري تحديثه بقسم أخير عنوانه حرفياً: «توصيات المرحلة التالية وتسليم الاستمرارية». لا تضع بعد هذا القسم ملحقاً أو سرداً آخر.
2. لا تكون التوصيات عبارات عامة مثل «راجع النظام» أو «أصلح الأخطاء». كل توصية تحدد الأولوية، والملف/المسار/الدالة أو الكيان، والحالة الحالية المثبتة، والعمل التالي المحدد، ومتطلباته ومخاطره، ودليل القبول القابل للملاحظة، والاختبار/التحقق، والتنظيف اللازم.
3. صنّف الدليل لكل حقيقة: CODE VERIFIED أو DATABASE VERIFIED أو DOCUMENT ONLY أو UNKNOWN. افصل بين الحقيقة المثبتة والاقتراح المستقبلي وما لم يتسن التحقق منه. لا تحول التخمين إلى توصية تنفيذية.
4. ينص القسم الأخير على المراحل المكتملة وغير التي لم تبدأ، وآخر commit SHA واسم الفرع ونتيجة CI الفعلية، والملفات التي تغيرت، والبيانات/المخلفات المفتوحة، والقيود التي منعت الإغلاق إن وجدت.
5. يحدد للقادم «ابدأ من هنا» برابط التقرير الحالي وآخر commit، ثم خطوات تحقق قبل أي كتابة: قراءة CURRENT_STATE وآخر تقرير، فحص HEAD الفعلي على main، إعادة قراءة المصدر الحي والعقد ذي الصلة، ثم التأكد من أن العمل التالي لم ينجز بالفعل. يحظر تكرار مرحلة مغلقة إلا عند دليل جديد على regression أو تعارض.
6. يجب أن تكون التوصيات مرتبة بالأولوية وبمعايير إغلاق صريحة. لا توصي بترحيل أو تغيير قاعدة بيانات أو صلاحيات لمجرد تحسين الواجهة؛ يلزم وجود دليل يثبت الحاجة.
7. عند تعذر إجراء خطوة بسبب حدود الأداة أو غياب وصول مصادق، اذكر ذلك مع المسار الدقيق والطريقة المطلوبة لإغلاقها، وصنفها OPEN أو UNKNOWN؛ لا تعلن المهمة مكتملة.

شرط استلام الشعلة: على المساعد التالي قراءة القسم الأخير من أحدث تقرير أولاً، ثم التحقق بنفسه من SHA على main. تقرير التسليم نقطة انطلاق منظمة وليس بديلاً عن المصدر الحي أو دليلاً مستقلاً على حالته.


تحديث البرومبت . هو مصمم ليكون شاملاً، ويلزم المساعد بقراءة كل شيء أولاً، ثم إكمال ما تبقى، مع توثيق أي عقبات.

# TASK: Complete the Operations Task Workflow — E2E & Gap Analysis

## ROLE
You are a Senior ERP Architect and QA Engineer. You are taking over a project mid-stream. You MUST read the project's governing documents before touching any code. You do NOT start from scratch. You continue from the last verified point.

## MANDATORY READING (Read ALL of these fully, in order)
1. **Constitution:** `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/CONSTITUTION.md`
2. **Current State:** `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/CURRENT_STATE.md`
3. **Final Execution Report (Operations Workflow):** `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-01-OPERATIONS-TASK-WORKFLOW.md`
4. **Source Code (Admin):** `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/countflow-admin.html`

**DO NOT skim.** Read every line. If a URL fails, use the `raw.githubusercontent.com` variant.

## CONTEXT (What was already done)
- Operations Tab consolidated into ONE entry: "إدارة العمليات".
- New Task form simplified to 5 essential fields + collapsible advanced options.
- Atomic RPC `count_create_task_for_client` exists and is tested.
- Client Balance export is implemented (requires completed task + approved settlement).
- **BUT:** E2E interactive test is OPEN. The database is empty (0 clients, 0 tasks, 0 products). No real XLSX was generated/verified.

## YOUR MISSION

### Phase 1: Diagnosis (No Code Changes Yet)
1. Read the four documents above.
2. Query the database (`rawaea-staging`) to confirm current state (0 business data).
3. Inspect `countflow-admin.html` to verify:
   - The "Operations" tab is the single entry point.
   - The "New Task" form matches the described 5-field design.
   - Hidden legacy tabs (Projects/Sessions) are truly hidden and not accessible.
   - Any buttons or fields that are incomplete or broken.
4. Produce a **Gap Analysis Report** (write to `Reports/GAP_ANALYSIS_OPERATIONS.md`) listing:
   - What is implemented vs. what is missing.
   - Any UI/UX inconsistencies (e.g., hidden tabs, dead buttons).
   - Any data integrity risks.

### Phase 2: E2E Interactive Test (If Environment Allows)
**If you have a browser with authentication and test credentials:**
1. Create a QA client (tagged `QA_`).
2. Create a QA task via the UI (or via RPC if UI is not interactive).
3. Assign a QA team (create test users if needed, tagged `QA_`).
4. Simulate a counting session (insert test counts).
5. Complete the task, approve settlement, export XLSX.
6. Inspect the XLSX (open it, verify sheets, barcodes, quantities, images).

**If you do NOT have interactive browser/credentials:**
- State this explicitly in the report.
- Instead, simulate the flow via SQL/RPC to the extent possible.
- Document every step you could not perform and why.

### Phase 3: Cleanup & Documentation
1. **Delete ALL QA data** you created (clients, tasks, sessions, locations, members, products). Verify with a post-cleanup query that counts are 0.
2. Update `CURRENT_STATE.md` with a new LVE entry:
   - What you did.
   - What passed.
   - What remains open (if anything).
   - "I left no branches, no test data, no temporary files."
3. Write the final report to `Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-01-OPERATIONS-E2E.md`.
4. Commit directly to `main` (no branches).

## STRICT RULES (from the Constitution)
- **DO NOT create branches.** Only `main`.
- **DO NOT leave QA data.** Tag everything `QA_` and delete after.
- **DO NOT start from scratch.** Read `CURRENT_STATE.md` first.
- **DO NOT guess.** If something is unclear, ask the Owner.
- **If connection is about to drop:** Stop immediately. Write "Last verified point: [Phase X completed, Y not started]" in `CURRENT_STATE.md`.
- **No explanations in chat.** 3 lines max after completion.

## DELIVERABLES
1. `Reports/GAP_ANALYSIS_OPERATIONS.md` (Phase 1).
2. `Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-01-OPERATIONS-E2E.md` (Phase 3).
3. Updated `CURRENT_STATE.md`.
4. A 3-line summary in chat: "Gap analysis done. E2E status: [PASS/OPEN]. Next step: [one sentence]."

## ACKNOWLEDGMENT
Reply: "Acknowledged. Reading Constitution, State, and Reports now. Will diagnose gaps before any code change." Then execute.
