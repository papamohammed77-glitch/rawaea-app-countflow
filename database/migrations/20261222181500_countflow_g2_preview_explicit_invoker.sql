-- Explicitly preserve invoker security for the G2 live variance RPC.

ALTER FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) SECURITY INVOKER;

REVOKE ALL ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) FROM anon;

GRANT EXECUTE ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) TO authenticated;
