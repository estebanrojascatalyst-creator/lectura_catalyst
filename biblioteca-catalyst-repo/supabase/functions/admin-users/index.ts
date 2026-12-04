// Edge Function: gestión de estudiantes. Usa la service role, que NUNCA va en el navegador.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
const DOMAIN = "@biblioteca-catalyst.com";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const jwt = (req.headers.get("Authorization") || "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(jwt);
  const { data: me } = await admin.from("profiles").select("role,active").eq("id", user?.id ?? "").maybeSingle();
  if (!user || me?.role !== "admin" || !me.active) return json({ error: "No autorizado" }, 403);

  const b = await req.json();
  if (b.action === "create") {
    const username = String(b.username || "").trim().toLowerCase();
    if (!/^[a-z0-9._-]{3,30}$/.test(username) || String(b.password || "").length < 6)
      return json({ error: "Usuario (3-30 letras o números) y contraseña (mínimo 6) inválidos" }, 400);
    const { data, error } = await admin.auth.admin.createUser({ email: username + DOMAIN, password: b.password, email_confirm: true });
    if (error) return json({ error: error.message }, 400);
    const { error: e2 } = await admin.from("profiles").insert({ id: data.user.id, username, full_name: b.full_name, course: b.course });
    if (e2) { await admin.auth.admin.deleteUser(data.user.id); return json({ error: e2.message }, 400); }
    return json({ ok: true });
  }
  if (b.action === "password") {
    const { error } = await admin.auth.admin.updateUserById(b.id, { password: b.password });
    return error ? json({ error: error.message }, 400) : json({ ok: true });
  }
  if (b.action === "active") {
    await admin.from("profiles").update({ active: !!b.active }).eq("id", b.id);
    await admin.auth.admin.updateUserById(b.id, { ban_duration: b.active ? "none" : "876000h" });
    return json({ ok: true });
  }
  if (b.action === "delete") {
    if (b.id === user.id) return json({ error: "No puedes borrarte a ti mismo" }, 400);
    const { error } = await admin.auth.admin.deleteUser(b.id); // borra perfil y resultados en cascada
    return error ? json({ error: error.message }, 400) : json({ ok: true });
  }
  return json({ error: "Acción desconocida" }, 400);
});
