const services = [
  { name: "sun", slot: "sun-slot" },
  { name: "earth", slot: "earth-slot" },
  { name: "mars", slot: "mars-slot" },
  { name: "jupiter", slot: "jupiter-slot" },
];

function setStatus(name, ok) {
  const item = document.querySelector(`[data-service="${name}"]`);
  if (!item) return;
  item.classList.toggle("ok", ok);
  item.classList.toggle("fail", !ok);
  item.textContent = ok ? `${name} online` : `${name} unavailable`;
}

function loadCss(href) {
  return new Promise((resolve, reject) => {
    const link = document.createElement("link");
    link.rel = "stylesheet";
    link.href = href;
    link.onload = resolve;
    link.onerror = reject;
    document.head.appendChild(link);
  });
}

function loadJs(src) {
  return new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = src;
    script.onload = resolve;
    script.onerror = reject;
    document.body.appendChild(script);
  });
}

async function loadFragment(name) {
  const response = await fetch(`/${name}/index.html`, { cache: "no-store" });
  if (!response.ok) {
    throw new Error(`${name} returned ${response.status}`);
  }
  const html = await response.text();
  const doc = new DOMParser().parseFromString(html, "text/html");
  const fragment = doc.getElementById("celestial");
  if (!fragment) {
    throw new Error(`${name} is missing #celestial`);
  }
  return fragment;
}

async function loadService(name, slotId) {
  const slot = document.getElementById(slotId);
  try {
    await loadCss(`/${name}/style.css?t=${Date.now()}`);
    const fragment = await loadFragment(name);
    slot.replaceChildren(fragment);
    await loadJs(`/${name}/script.js?t=${Date.now()}`);
    setStatus(name, true);
    return true;
  } catch (error) {
    console.error(error);
    slot.innerHTML = "";
    setStatus(name, false);
    return false;
  }
}

async function loadMoon() {
  const moonSlot = document.getElementById("moon-slot");
  if (!moonSlot) {
    setStatus("moon", false);
    return;
  }
  try {
    await loadCss(`/moon/style.css?t=${Date.now()}`);
    const fragment = await loadFragment("moon");
    moonSlot.replaceChildren(fragment);
    await loadJs(`/moon/script.js?t=${Date.now()}`);
    setStatus("moon", true);
  } catch (error) {
    console.error(error);
    setStatus("moon", false);
  }
}

async function boot() {
  const status = document.getElementById("status");
  ["sun", "earth", "moon", "mars", "jupiter"].forEach((name) => {
    const item = document.createElement("li");
    item.dataset.service = name;
    item.textContent = `${name} loading`;
    status.appendChild(item);
  });

  await Promise.all(services.map(({ name, slot }) => loadService(name, slot)));
  await loadMoon();
}

boot();
