const $ = id => document.getElementById(id);
let token = new URLSearchParams(location.search).get("t");
const QUESTS = [
  ["Walk for 5 minutes","10 seated marches, twice"],["Dance to one song","Seated dance to one song"],
  ["Stretch your calves and arms","Seated shoulder rolls and arm stretches"],["Walk to fetch water or run an errand","Ankle circles and seated leg lifts"],
  ["8 wall push-ups","8 seated arm presses"],["Gentle neck and back mobility","Seated side bends"],["Walk and call someone","Stretch while you call someone"]];
let db, state;
async function rpc(fn, args) { const { data, error } = await db.rpc(fn, args); if (error) throw error; return data; }
function run(job) { return async () => { $("msg").textContent = ""; try { await job(); await show(); } catch (e) { $("msg").textContent = e.message; } }; }
async function show() {
  state = await rpc("get_team");
  $("team").hidden = !state; $("join").hidden = !!state;
  $("switch").hidden = !(state && token && token !== state.invite);
  $("fallback").hidden = true;
  if (!state) {
    $("jt").textContent = token ? "Join your team" : "Start a team";
    $("tl").hidden = !!token;
    $("fallback").hidden = !token;
    return;
  }
  if (token && token !== state.invite) {
    $("msg").textContent = "You are already in a different team. Switch only if you want to leave it and join this invite.";
  }
  $("name").textContent = state.name;
  $("bar").max = state.target; $("bar").value = state.total;
  $("count").textContent = `${state.total} of ${state.target} check-ins this week` + (state.total >= state.target ? ". Quest complete!" : "");
  const day = Math.floor(Date.parse(state.today) / 864e5) % QUESTS.length;
  $("quest").replaceChildren(...QUESTS[day].map(q => Object.assign(document.createElement("li"), { textContent: q })));
  $("done").disabled = state.done_today; $("done").textContent = state.done_today ? "Done for today" : "Done";
  $("reset").hidden = !state.is_owner;
  $("members").replaceChildren(...state.members.map(m => {
    const li = Object.assign(document.createElement("li"), { textContent: m.nickname });
    if (state.is_owner && !m.me) { const b = Object.assign(document.createElement("button"), { textContent: "Remove", className: "alt" });
      b.onclick = run(async () => { if (confirm("Remove this member and invalidate the current invite link?")) await rpc("remove_member", { target: m.id }); }); li.append(b); }
    return li; }));
}
$("go").onclick = run(async () => {
  const nick = $("nn").value;
  if (token) await rpc("join_team", { invite: token, nick });
  else await rpc("create_team", { team_name: $("tn").value, nick, tz: Intl.DateTimeFormat().resolvedOptions().timeZone });
});
$("fallback").onclick = () => {
  token = null;
  history.replaceState({}, "", location.pathname);
  $("jt").textContent = "Start a team";
  $("tl").hidden = false;
  $("fallback").hidden = true;
  $("msg").textContent = "You can now create a new team.";
};
$("switch").onclick = run(async () => {
  if (!confirm("Leave your current team and join the team from this invite?")) return;
  const nick = state.members.find(m => m.me)?.nickname || "Member";
  await rpc("leave_team");
  try { await rpc("join_team", { invite: token, nick }); }
  catch (e) { await show(); throw e; }
});
$("done").onclick = run(() => rpc("check_in"));
$("share").onclick = () => { const link = `${location.origin}${location.pathname}?t=${state.invite}`; location.href = "https://wa.me/?text=" + encodeURIComponent("Join my movement team: " + link); };
$("reset").onclick = run(() => rpc("reset_link"));
$("leave").onclick = run(async () => { if (confirm("Leave this team?")) await rpc("leave_team"); });
$("wipe").onclick = run(async () => { if (!confirm("Delete your data?")) return; await rpc("delete_me"); await db.auth.signOut({ scope: "local" }); location.reload(); });
(async () => {
  try {
    db = supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
    const { data } = await db.auth.getSession();
    if (!data.session) { const { error } = await db.auth.signInAnonymously(); if (error) throw error; }
    await show();
  } catch (e) { $("msg").textContent = "Setup problem: " + e.message; }
})();
