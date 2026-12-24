# Operations Edge Function — export
`counting-export-session` ACTIVE v19, `verify_jwt=true`, SHA256 `3680e7bb9cb0eba9db2fa5f9ddf3f67b27d370935f8f6703ef28b7496b903823`.
المقاطع حرفية من bundle النشط.

### Bearer auth وOwner binding والجلسة وسجل التصدير — Edge index.ts L299–L380

```ts
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);
  if (!SUPABASE_URL || !SUPABASE_ANON_KEY || !SUPABASE_SERVICE_ROLE_KEY) {
    return json({ error: "SERVER_CONFIGURATION_MISSING" }, 500);
  }

  let exportId: string | null = null;
  let storagePath: string | null = null;
  let admin: any = null;
  try {
    const authorization = req.headers.get("Authorization") || "";
    if (!authorization.startsWith("Bearer ")) return json({ error: "AUTHORIZATION_REQUIRED" }, 401);

    const userClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: userData, error: userError } = await userClient.auth.getUser();
    if (userError || !userData?.user) return json({ error: "INVALID_USER_TOKEN" }, 401);
    const user = userData.user;

    const body = await req.json().catch(() => ({}));
    const sessionId = String(body?.session_id || "");
    const format = String(body?.format || "xlsx").toLowerCase();
    const scope = String(body?.scope || "full").toLowerCase();
    if (!/^[0-9a-f-]{36}$/i.test(sessionId)) return json({ error: "INVALID_SESSION_ID" }, 400);
    if (!["xlsx", "csv"].includes(format)) return json({ error: "UNSUPPORTED_EXPORT_FORMAT" }, 400);
    if (!["full", "client_balance"].includes(scope)) return json({ error: "UNSUPPORTED_EXPORT_SCOPE" }, 400);
    if (scope === "client_balance" && format !== "xlsx") return json({ error: "CLIENT_BALANCE_REQUIRES_XLSX" }, 400);

    admin = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: ownerBinding, error: ownerBindingError } = await admin
      .from("count_platform_settings")
      .select("owner_user_id")
      .eq("id", 1)
      .maybeSingle();
    if (ownerBindingError || !ownerBinding?.owner_user_id) {
      console.error("CountFlow immutable owner binding lookup failed", ownerBindingError?.message || "missing row");
      return json({ error: "PLATFORM_OWNER_BINDING_UNAVAILABLE" }, 500);
    }
    const isPlatformOwner =
      user.id === String(ownerBinding.owner_user_id) &&
      Boolean(user.email_confirmed_at);
    if (!isPlatformOwner) return json({ error: "PLATFORM_OWNER_REQUIRED" }, 403);

    const { data: session, error: sessionError } = await admin.from("count_sessions")
      .select("id,project_id,name,status,started_at,closed_at,branch_location_id,planned_start_at,schedule_timezone")
      .eq("id", sessionId).maybeSingle();
    if (sessionError || !session) return json({ error: "SESSION_NOT_FOUND" }, 404);

    const { data: exportRow, error: createError } = await admin.from("count_exports").insert({
      project_id: session.project_id,
      session_id: session.id,
      requested_by: user.id,
      export_format: format,
      export_scope: scope,
      status: "processing",
      metadata: { requested_at: new Date().toISOString(), engine: "counting-export-session-v1" },
    }).select("id").single();
    if (createError || !exportRow) throw new Error("EXPORT_RECORD_CREATE_FAILED: " + (createError?.message || "unknown"));
    exportId = exportRow.id;


    if (scope === "client_balance") {
      if (session.status !== "completed") throw new Error("CLIENT_BALANCE_REQUIRES_COMPLETED_TASK");

      const runs = await fetchAll(admin,"count_reconciliation_runs",
        "id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,created_at,computed_at,approved_at",
        [["session_id","eq",sessionId]],10000,"run_number");
      const latestRun = [...runs].sort((a:any,b:any)=>Number(b.run_number)-Number(a.run_number))[0] || null;
      if (!latestRun || latestRun.status !== "approved") throw new Error("CLIENT_BALANCE_REQUIRES_APPROVED_RECONCILIATION");

      const {data:engagement,error:engagementError}=await admin.from("count_projects")
        .select("id,name,code,client_id").eq("id",session.project_id).maybeSingle();
      if(engagementError||!engagement)throw new Error("CLIENT_BALANCE_ENGAGEMENT_NOT_FOUND");
      if(!engagement.client_id)throw new Error("CLIENT_BALANCE_CLIENT_NOT_LINKED");
      const {data:client,error:clientError}=await admin.from("count_clients")
        .select("id,name,code").eq("id",engagement.client_id).maybeSingle();
      if(clientError||!client)throw new Error("CLIENT_BALANCE_CLIENT_NOT_FOUND");
```
### تحميل البيانات المقيدة بالجلسة — Edge index.ts L643–L675

```ts
    // Count the large relations before allocating their result arrays. The batch/run
    // headers are bounded metadata and are loaded first so dependent row counts can be scoped.
    const [runs,imports,entryCount,productCount,locationCount,memberCount,alertCount,recountCount] = await Promise.all([
      fetchAll(admin, "count_reconciliation_runs",
        "id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,entry_count_snapshot,created_at,computed_at,approved_at",
        [["session_id","eq",sessionId]], 10000),
      fetchAll(admin, "count_import_batches",
        "id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,completed_at,error_report",
        [["session_id","eq",sessionId]], 50000),
      countRows(admin,"count_entries",[["session_id","eq",sessionId]],MAX_ENTRIES),
      countRows(admin,"count_products",[["project_id","eq",session.project_id]],MAX_PRODUCTS),
      countRows(admin,"count_locations",[["project_id","eq",session.project_id]],MAX_LOCATIONS),
      countRows(admin,"count_members",[["project_id","eq",session.project_id]],10000),
      countRows(admin,"count_alerts",[["session_id","eq",sessionId]],50000),
      countRows(admin,"count_recount_tasks",[["session_id","eq",sessionId]],50000),
    ]);
    const latestRun = [...runs].sort((a,b) => Number(b.run_number)-Number(a.run_number))[0] || null;
    const lineCount = latestRun
      ? await countRows(admin,"count_reconciliation_lines",[["run_id","eq",latestRun.id]],MAX_LINES)
      : 0;
    const importBatchIds = imports.map((b:any) => b.id);
    let importErrorCount=0;
    for(let offset=0;offset<importBatchIds.length;offset+=500){
      const chunk=importBatchIds.slice(offset,offset+500);
      importErrorCount+=await countRows(admin,"count_import_rows",
        [["batch_id","in",chunk],["row_status","eq","rejected"]],100000-importErrorCount);
      if(importErrorCount>100000)throw new Error("EXPORT_LIMIT_count_import_rows:100000");
    }
    const [imageCount,presenceCount,deviceCount,auditDetailsCount,auditSessionCount]=await Promise.all([
      countRows(admin,"count_entry_images",[["project_id","eq",session.project_id]],50000),
      countRows(admin,"count_presence",[["session_id","eq",sessionId]],10000),
      countRows(admin,"count_devices",[["project_id","eq",session.project_id]],10000),
      countRows(admin,"count_audit_log",[["project_id","eq",session.project_id],["details->>session_id","filter_eq",sessionId]],100000),
```
### الرفع والرابط المؤقت والتدقيق والتنظيف — Edge index.ts L886–L931

```ts
    const digest = await crypto.subtle.digest("SHA-256",bytes);
    const sha256 = toHex(digest);
    const fileName = `CountFlow_${session.id}_${new Date().toISOString().slice(0,10)}.${extension}`;
    storagePath = `${session.project_id}/${session.id}/${exportId}-${fileName}`;
    const { error: uploadError } = await admin.storage.from("counting-exports").upload(storagePath,bytes,{
      contentType,upsert:false,cacheControl:"3600",
    });
    if (uploadError) throw new Error("EXPORT_UPLOAD_FAILED: "+uploadError.message);

    const expiresAt = new Date(Date.now()+7*24*60*60*1000).toISOString();
    const { error: updateError } = await admin.from("count_exports").update({
      status:"ready",storage_path:storagePath,row_count:entries.length,file_size_bytes:bytes.byteLength,
      sha256,completed_at:new Date().toISOString(),expires_at:expiresAt,
      metadata:{engine:"counting-export-session-v1",format,estimated_memory_bytes:estimatedFullExportBytes,entry_rows:entries.length,
        reconciliation_rows:lines.length,products:products.length,locations:locations.length,
        alerts:alerts.length,recounts:recounts.length,imports:imports.length,import_error_rows:importErrors.length,
        evidence_images:sessionImages.length,presence_rows:presence.length,audit_rows:auditRows.length,
        sheets:format==="xlsx"?13:1},
    }).eq("id",exportId);
    if (updateError) throw new Error("EXPORT_RECORD_UPDATE_FAILED: "+updateError.message);

    const { data: signed, error: signedError } = await admin.storage.from("counting-exports").createSignedUrl(storagePath,7*24*60*60);
    if (signedError || !signed?.signedUrl) throw new Error("EXPORT_SIGNED_URL_FAILED: "+(signedError?.message||"no url"));
    const { error: auditError } = await admin.from("count_audit_log").insert({
      project_id:session.project_id,actor_id:user.id,action:"export.ready",entity_type:"count_export",entity_id:exportId,
      details:{session_id:session.id,format,row_count:entries.length,file_size_bytes:bytes.byteLength,sha256,
        import_error_rows:importErrors.length,evidence_images:sessionImages.length,presence_rows:presence.length,audit_rows:auditRows.length}
    });
    if (auditError) throw new Error("EXPORT_AUDIT_WRITE_FAILED: "+auditError.message);

    return json({export_id:exportId,status:"ready",file_name:fileName,signed_url:signed.signedUrl,
      row_count:entries.length,file_size_bytes:bytes.byteLength,sha256,expires_at:expiresAt});
  } catch (error) {
    const message = String(error?.message || error);
    if (storagePath && admin) {
      await admin.storage.from("counting-exports").remove([storagePath]);
    }
    if (exportId && admin) {
      await admin.from("count_exports").update({status:"failed",error_message:message,completed_at:new Date().toISOString()}).eq("id",exportId);
    }
    const status = /SUPERVISOR_ACCESS_REQUIRED/.test(message) ? 403 :
      /CLIENT_BALANCE_REQUIRES_APPROVED_RECONCILIATION|CLIENT_BALANCE_REQUIRES_COMPLETED_TASK|CLIENT_BALANCE_NO_COUNTED_RESULTS/.test(message) ? 409 :
      /EXPORT_LIMIT|EXPORT_COMBINED_ROW_LIMIT|CLIENT_BALANCE_PRODUCT_LIMIT|CLIENT_BALANCE_IMPORTS_NOT_FINALIZED|CLIENT_BALANCE_COUNTED_PRODUCT_SNAPSHOT_MISMATCH|CLIENT_BALANCE_EXPORT_EXCEEDS_50MB|EXPORT_MEMORY_BUDGET_EXCEEDED/.test(message) ? 413 : 500;
    return json({error:message},status);
  }
});
```
