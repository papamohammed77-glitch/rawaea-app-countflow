# Operations — functions/counting-export-session/index.ts lines 310-375, 594-640

```typescript
// deployed Supabase Edge Function counting-export-session v19; lines 310-375
000310 |     const authorization = req.headers.get("Authorization") || "";
000311 |     if (!authorization.startsWith("Bearer ")) return json({ error: "AUTHORIZATION_REQUIRED" }, 401);
000312 | 
000313 |     const userClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
000314 |       global: { headers: { Authorization: authorization } },
000315 |       auth: { persistSession: false, autoRefreshToken: false },
000316 |     });
000317 |     const { data: userData, error: userError } = await userClient.auth.getUser();
000318 |     if (userError || !userData?.user) return json({ error: "INVALID_USER_TOKEN" }, 401);
000319 |     const user = userData.user;
000320 | 
000321 |     const body = await req.json().catch(() => ({}));
000322 |     const sessionId = String(body?.session_id || "");
000323 |     const format = String(body?.format || "xlsx").toLowerCase();
000324 |     const scope = String(body?.scope || "full").toLowerCase();
000325 |     if (!/^[0-9a-f-]{36}$/i.test(sessionId)) return json({ error: "INVALID_SESSION_ID" }, 400);
000326 |     if (!["xlsx", "csv"].includes(format)) return json({ error: "UNSUPPORTED_EXPORT_FORMAT" }, 400);
000327 |     if (!["full", "client_balance"].includes(scope)) return json({ error: "UNSUPPORTED_EXPORT_SCOPE" }, 400);
000328 |     if (scope === "client_balance" && format !== "xlsx") return json({ error: "CLIENT_BALANCE_REQUIRES_XLSX" }, 400);
000329 | 
000330 |     admin = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
000331 |       auth: { persistSession: false, autoRefreshToken: false },
000332 |     });
000333 |     const { data: ownerBinding, error: ownerBindingError } = await admin
000334 |       .from("count_platform_settings")
000335 |       .select("owner_user_id")
000336 |       .eq("id", 1)
000337 |       .maybeSingle();
000338 |     if (ownerBindingError || !ownerBinding?.owner_user_id) {
000339 |       console.error("CountFlow immutable owner binding lookup failed", ownerBindingError?.message || "missing row");
000340 |       return json({ error: "PLATFORM_OWNER_BINDING_UNAVAILABLE" }, 500);
000341 |     }
000342 |     const isPlatformOwner =
000343 |       user.id === String(ownerBinding.owner_user_id) &&
000344 |       Boolean(user.email_confirmed_at);
000345 |     if (!isPlatformOwner) return json({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
000346 | 
000347 |     const { data: session, error: sessionError } = await admin.from("count_sessions")
000348 |       .select("id,project_id,name,status,started_at,closed_at,branch_location_id,planned_start_at,schedule_timezone")
000349 |       .eq("id", sessionId).maybeSingle();
000350 |     if (sessionError || !session) return json({ error: "SESSION_NOT_FOUND" }, 404);
000351 | 
000352 |     const { data: exportRow, error: createError } = await admin.from("count_exports").insert({
000353 |       project_id: session.project_id,
000354 |       session_id: session.id,
000355 |       requested_by: user.id,
000356 |       export_format: format,
000357 |       export_scope: scope,
000358 |       status: "processing",
000359 |       metadata: { requested_at: new Date().toISOString(), engine: "counting-export-session-v1" },
000360 |     }).select("id").single();
000361 |     if (createError || !exportRow) throw new Error("EXPORT_RECORD_CREATE_FAILED: " + (createError?.message || "unknown"));
000362 |     exportId = exportRow.id;
000363 | 
000364 | 
000365 |     if (scope === "client_balance") {
000366 |       if (session.status !== "completed") throw new Error("CLIENT_BALANCE_REQUIRES_COMPLETED_TASK");
000367 | 
000368 |       const runs = await fetchAll(admin,"count_reconciliation_runs",
000369 |         "id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,created_at,computed_at,approved_at",
000370 |         [["session_id","eq",sessionId]],10000,"run_number");
000371 |       const latestRun = [...runs].sort((a:any,b:any)=>Number(b.run_number)-Number(a.run_number))[0] || null;
000372 |       if (!latestRun || latestRun.status !== "approved") throw new Error("CLIENT_BALANCE_REQUIRES_APPROVED_RECONCILIATION");
000373 | 
000374 |       const {data:engagement,error:engagementError}=await admin.from("count_projects")
000375 |         .select("id,name,code,client_id").eq("id",session.project_id).maybeSingle();

// deployed Supabase Edge Function counting-export-session v19; lines 594-640
000594 |       const contentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
000595 |       const {error:uploadError}=await admin.storage.from("counting-exports").upload(storagePath,bytes,{
000596 |         contentType,upsert:false,cacheControl:"3600",
000597 |       });
000598 |       if(uploadError)throw new Error("CLIENT_BALANCE_UPLOAD_FAILED: "+uploadError.message);
000599 | 
000600 |       const expiresAt=new Date(Date.now()+7*24*60*60*1000).toISOString();
000601 |       const metadata={
000602 |         engine:"counting-task-results-ooxml-v2",format:"xlsx",scope:"client_balance",
000603 |         reconciliation_run_id:latestRun.id,reconciliation_run_number:latestRun.run_number,
000604 |         products:clientProducts.length,counted_positions:countedLines.length,
000605 |         entry_events:entryCount,images_embedded:embeddedImages.length,embedded_image_bytes:embeddedBytes,
000606 |         scope_policy:"completed_task_and_latest_approved_reconciliation_only",
000607 |         uncounted_products_included:0,uncounted_positions_included:0,
000608 |         prior_session_balances_included:false,expected_balances_exported:false,
000609 |         value_eligible_products:clientProducts.filter((product:any)=>{
000610 |           const c:any=costMap.get(product.id)||{},warnings=Array.isArray(c.warning_codes)?c.warning_codes:[];
000611 |           const factor=c.unit_factor_to_base==null?null:decimalToScaled(c.unit_factor_to_base,6);
000612 |           const price=c.purchase_unit_cost==null?null:decimalToScaled(c.purchase_unit_cost,6);
000613 |           return !!c.currency_code&&!!c.purchase_unit&&factor!==null&&factor>0n&&price!==null&&price>=0n&&
000614 |             !warnings.some((w:string)=>["COST_DATA_INCOMPLETE","INVALID_PURCHASE_UNIT_COST","INVALID_CURRENCY_CODE","INVALID_UNIT_FACTOR","PURCHASE_UNIT_FACTOR_MISMATCH","COST_REQUIRES_OPERATION_SCOPE","CONFLICTING_COST_SNAPSHOT_IN_BATCH"].includes(w));
000615 |         }).length,
000616 |         pricing_policy:"UNKNOWN",
000617 |         pricing_basis:{status:"NOT_OWNER_APPROVED",base_unit_cost:"purchase_unit_cost / unit_factor_to_base",value:"counted_base_quantity * derived_base_unit_cost",currency_handling:"Separate per stored currency; no FX conversion",accounting_valuation:false},
000618 |         estimated_peak_bytes:preflightPeakBytes+embeddedBytes*2,
000619 |       };
000620 |       const {error:updateError}=await admin.from("count_exports").update({
000621 |         status:"ready",storage_path:storagePath,row_count:countedLines.length,file_size_bytes:bytes.byteLength,
000622 |         sha256,completed_at:new Date().toISOString(),expires_at:expiresAt,metadata,
000623 |       }).eq("id",exportId);
000624 |       if(updateError)throw new Error("CLIENT_BALANCE_RECORD_UPDATE_FAILED: "+updateError.message);
000625 |       const {data:signed,error:signedError}=await admin.storage.from("counting-exports")
000626 |         .createSignedUrl(storagePath,7*24*60*60);
000627 |       if(signedError||!signed?.signedUrl)throw new Error("CLIENT_BALANCE_SIGNED_URL_FAILED: "+(signedError?.message||"no url"));
000628 |       const {error:auditError}=await admin.from("count_audit_log").insert({
000629 |         project_id:session.project_id,actor_id:user.id,action:"export.client_balance.ready",
000630 |         entity_type:"count_export",entity_id:exportId,
000631 |         details:{session_id:session.id,scope:"client_balance",reconciliation_run_id:latestRun.id,
000632 |           products:clientProducts.length,counted_positions:countedLines.length,images_embedded:embeddedImages.length,sha256},
000633 |       });
000634 |       if(auditError)throw new Error("CLIENT_BALANCE_AUDIT_WRITE_FAILED: "+auditError.message);
000635 |       return json({
000636 |         export_id:exportId,status:"ready",scope:"client_balance",file_name:fileName,
000637 |         signed_url:signed.signedUrl,row_count:countedLines.length,file_size_bytes:bytes.byteLength,
000638 |         sha256,expires_at:expiresAt,products:clientProducts.length,
000639 |         counted_positions:countedLines.length,images_embedded:embeddedImages.length,
000640 |       });
```

