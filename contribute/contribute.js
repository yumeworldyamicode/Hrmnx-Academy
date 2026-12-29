(() => {
  const SUPABASE_URL = "https://bftgnubawqwvpbqkldpm.supabase.co";
  const SUPABASE_KEY = "sb_publishable_Uoky_Y8iSnzCu0wOa5_y-w_McGOJcJ4";
  const API_URL = SUPABASE_URL + "/functions/v1/academy-api";
  const client = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);
  const $ = (selector) => document.querySelector(selector);
  const state = { session: null, currentVersionId: null, currentResourceId: null, employeeVerified: false };
  const form = $("#page-form");
  const message = $("#editor-message");
  const authMessage = $("#auth-message");
  const setMessage = (node, text, type = "") => {
    node.textContent = text;
    node.className = "form-message" + (type ? " " + type : "");
  };
  const verifiedMark = '<img class="verified-badge" src="../images/verified-check.svg" alt="Verified Hrmnx employee" title="Verified Hrmnx employee">';
  const escapeHtml = (value) => String(value ?? "").replace(/[&<>"']/g, (char) => ({ "&":"&amp;", "<":"&lt;", ">":"&gt;", '"':"&quot;", "'":"&#39;" }[char]));
  const statusLabel = (status) => ({ draft:"Draft", under_review:"Under review", published:"Published", rejected:"Changes requested", archived:"Archived" }[status] || status);
  const api = async (action, payload = {}) => {
    const { data: { session } } = await client.auth.getSession();
    if (!session) throw new Error("Please sign in with your Hrmnx account first.");
    const response = await fetch(API_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json", "Authorization": "Bearer " + session.access_token, "apikey": SUPABASE_KEY },
      body: JSON.stringify({ action, ...payload })
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error || "Academy could not complete that request.");
    return result;
  };
  const showSignedOut = () => {
    $("#signed-out").hidden = false;
    $("#workspace").hidden = true;
    $("#account-strip").hidden = true;
  };
  const showWorkspace = async (session) => {
    state.session = session;
    $("#signed-out").hidden = true;
    $("#workspace").hidden = false;
    $("#account-strip").hidden = false;
    const user = session.user;
    const fallbackName = user.user_metadata?.display_name || user.user_metadata?.full_name || user.email || "Hrmnx account";
    $("#account-name").textContent = fallbackName;
    $("#account-email").textContent = user.email || "";
    $("#account-badge").innerHTML = "";
    await loadContributions();
  };
  const loadContributions = async () => {
    const data = await api("my_contributions");
    state.employeeVerified = !!data.employeeVerified;
    $("#account-badge").innerHTML = state.employeeVerified ? verifiedMark : "";
    const list = $("#contribution-list");
    const items = data.contributions || [];
    if (!items.length) {
      list.innerHTML = '<p class="empty-state">You have not created any pages yet. Your drafts and submissions will appear here.</p>';
      return;
    }
    list.innerHTML = items.map((item) => {
      const editable = item.status === "draft" || item.status === "rejected";
      return '<article class="contribution-item"><div><a href="#" class="contribution-title" data-edit="' + escapeHtml(item.versionId) + '">' + escapeHtml(item.title) + '</a><p>' + escapeHtml(item.referenceCode) + ' · ' + escapeHtml(item.language.toUpperCase()) + '</p></div><span class="status status-' + escapeHtml(item.status) + '">' + escapeHtml(statusLabel(item.status)) + '</span>' + (editable ? '<button type="button" class="text-button" data-edit="' + escapeHtml(item.versionId) + '">Continue editing</button>' : "") + (item.reviewNote ? '<p class="review-note">' + escapeHtml(item.reviewNote) + '</p>' : "") + '</article>';
    }).join("");
    list.querySelectorAll("[data-edit]").forEach((button) => button.addEventListener("click", async (event) => {
      event.preventDefault();
      const item = items.find((entry) => entry.versionId === button.dataset.edit);
      if (!item) return;
      const detail = await api("get_draft", { versionId: item.versionId });
      const draft = detail.contribution;
      state.currentVersionId = draft.versionId;
      state.currentResourceId = draft.resourceId;
      $("#resource-type").value = draft.resourceType;
      $("#language").value = draft.language;
      $("#page-title").value = draft.title;
      $("#page-summary").value = draft.summary || "";
      $("#page-body").value = draft.bodyMarkdown;
      $("#editor-heading").textContent = "Continue editing";
      $("#save-draft").textContent = "Save changes";
      $("#submit-draft").hidden = false;
      setMessage(message, "Draft loaded.");
      form.scrollIntoView({ behavior: "smooth", block: "start" });
    }));
  };
  const resetEditor = () => {
    state.currentVersionId = null;
    state.currentResourceId = null;
    form.reset();
    $("#editor-heading").textContent = "Create a page";
    $("#save-draft").textContent = "Save draft";
    $("#submit-draft").hidden = true;
    setMessage(message, "");
  };
  $("#new-page").addEventListener("click", resetEditor);
  $("#google-signin").addEventListener("click", async () => {
    setMessage(authMessage, "Opening Hrmnx sign-in…");
    const { error } = await client.auth.signInWithOAuth({
      provider: "google",
      options: { redirectTo: window.location.origin + window.location.pathname }
    });
    if (error) setMessage(authMessage, error.message, "error");
  });
  $("#email-signin").addEventListener("submit", async (event) => {
    event.preventDefault();
    const button = $("#email-signin button[type=submit]");
    button.disabled = true;
    setMessage(authMessage, "Signing in…");
    const { data, error } = await client.auth.signInWithPassword({
      email: $("#auth-email").value.trim(),
      password: $("#auth-password").value
    });
    button.disabled = false;
    if (error) return setMessage(authMessage, error.message, "error");
    if (data.session) {
      setMessage(authMessage, "Signed in. Loading your workspace…", "success");
      await showWorkspace(data.session);
    }
  });
  $("#signout").addEventListener("click", async () => {
    await client.auth.signOut();
    state.session = null;
    showSignedOut();
  });
  $("#save-draft").addEventListener("click", async () => {
    const payload = {
      title: $("#page-title").value.trim(),
      summary: $("#page-summary").value.trim(),
      bodyMarkdown: $("#page-body").value,
    };
    try {
      if (state.currentVersionId) {
        await api("save_draft", { versionId: state.currentVersionId, ...payload });
        setMessage(message, "Draft saved.");
      } else {
        const created = await api("create_page", {
          resourceType: $("#resource-type").value,
          language: $("#language").value,
          ...payload
        });
        state.currentVersionId = created.contribution.versionId;
        state.currentResourceId = created.contribution.resourceId;
        $("#editor-heading").textContent = "Continue editing";
        $("#save-draft").textContent = "Save changes";
        $("#submit-draft").hidden = false;
        setMessage(message, "Draft created: " + created.contribution.referenceCode + ". It is private until submitted and approved.", "success");
      }
      await loadContributions();
    } catch (error) { setMessage(message, error.message, "error"); }
  });
  $("#submit-draft").addEventListener("click", async () => {
    if (!state.currentVersionId) return;
    if (!window.confirm("Submit this page for editorial review? You will no longer be able to edit it while it is under review.")) return;
    try {
      await api("submit_draft", { versionId: state.currentVersionId });
      setMessage(message, "Submitted for editorial review.", "success");
      resetEditor();
      await loadContributions();
    } catch (error) { setMessage(message, error.message, "error"); }
  });
  client.auth.onAuthStateChange((_event, session) => {
    if (!session) showSignedOut();
    else if (!state.session || state.session.user.id !== session.user.id) showWorkspace(session).catch((error) => setMessage(authMessage, error.message, "error"));
  });
  client.auth.getSession().then(({ data, error }) => {
    if (error || !data.session) showSignedOut();
    else showWorkspace(data.session).catch((err) => setMessage(authMessage, err.message, "error"));
  });
  const toggle = $(".menu-toggle"), nav = $(".sidebar");
  toggle?.addEventListener("click", () => {
    const open = nav.classList.toggle("open");
    toggle.setAttribute("aria-expanded", String(open));
  });
})();