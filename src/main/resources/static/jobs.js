const make = document.getElementById("generate");
const repeat = document.getElementById("repeat");
const check = document.getElementById("checkJob");
const job = document.getElementById("job");
const balance = document.getElementById("balance");
let key;
let id;

async function readJson(url, options = {}) {
    const response = await fetch(url, { cache: "no-store", ...options });
    if (response.redirected) throw new Error("Please sign in again.");
    if (response.status === 409) throw new Error("No available credits.");
    if (!response.ok) throw new Error("HTTP " + response.status);
    return response.json();
}

async function showBalance() {
    const b = await readJson("/api/credits");
    balance.textContent = "Available " + b.available +
        " | Held " + b.held + " | Spent " + b.spent;
}

async function checkJob() {
    const data = await readJson("/api/jobs/" + id);
    job.textContent = data.id + " | " + data.state + " | Attempts " + data.attempts;
    await showBalance();
}

async function send(isRepeat) {
    if (!isRepeat) {
        key = crypto.randomUUID();
        id = null;
    }
    make.disabled = repeat.disabled = check.disabled = true;
    try {
        const csrf = await readJson("/api/csrf");
        const result = await readJson("/api/generate", {
            method: "POST",
            headers: { "Idempotency-Key": key, [csrf.headerName]: csrf.token }
        });
        id = result.jobId;
        job.textContent = "Accepted " + id;
        await checkJob();
    } catch (error) {
        job.textContent = error.message;
    } finally {
        make.disabled = false;
        repeat.disabled = !key;
        check.disabled = !id;
    }
}

make.onclick = () => send(false);
repeat.onclick = () => send(true);
check.onclick = () => checkJob().catch(error => job.textContent = error.message);
showBalance().catch(error => balance.textContent = error.message);