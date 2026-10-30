const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");

if ("IntersectionObserver" in window && !reducedMotion.matches) {
  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          entry.target.classList.add("visible");
          observer.unobserve(entry.target);
        }
      }
    },
    { threshold: 0.08 },
  );
  document.querySelectorAll(".reveal").forEach((element) => {
    element.classList.add("js-reveal");
    observer.observe(element);
  });
}

// Close the mobile menu after choosing a section.
const menu = document.querySelector(".menu");
menu?.addEventListener("click", (event) => {
  if (event.target.closest("a")) menu.open = false;
});

/** Runs `play` whenever `element` is on screen and the tab is visible; aborts it otherwise. */
function whileVisible(element, play, { once = false } = {}) {
  if (!element || reducedMotion.matches || !("IntersectionObserver" in window))
    return;
  let controller;
  let inView = false;
  const stop = () => controller?.abort();
  const start = () => {
    stop();
    if (!inView || document.hidden) return;
    controller = new AbortController();
    play(controller.signal).catch(() => {});
  };
  const observer = new IntersectionObserver(
    ([entry]) => {
      inView = entry.isIntersecting;
      if (inView) {
        start();
        if (once) observer.disconnect();
      } else if (!once) stop();
    },
    { threshold: 0.35 },
  );
  observer.observe(element);
  if (!once) {
    document.addEventListener("visibilitychange", start);
    reducedMotion.addEventListener("change", stop);
  }
}

function step(signal, ms) {
  if (signal.aborted) return Promise.reject(signal.reason);
  return new Promise((resolve, reject) => {
    const timer = setTimeout(resolve, ms);
    signal.addEventListener(
      "abort",
      () => {
        clearTimeout(timer);
        reject(signal.reason);
      },
      { once: true },
    );
  });
}

// Live transcript playback: lines arrive word by word, as they do in the app.
const live = document.querySelector("[data-live-demo]");
if (live) {
  const lines = [...live.querySelectorAll(".live-line")];
  const words = lines.map((line) => {
    const text = line.querySelector(".text");
    const parts = text.textContent.trim().split(/\s+/);
    text.textContent = "";
    return parts.map((part, index) => {
      const word = document.createElement("span");
      word.className = "word";
      word.textContent = part;
      text.append(word, index < parts.length - 1 ? " " : "");
      return word;
    });
  });
  const clock = live.querySelector(".live-time");
  const bars = [...live.querySelectorAll(".pulse i")];
  let seconds = 18 * 60 + 2;
  setInterval(() => {
    if (!live.classList.contains("is-playing")) return;
    seconds += 1;
    clock.textContent = `${String(Math.floor(seconds / 60)).padStart(2, "0")}:${String(seconds % 60).padStart(2, "0")}`;
  }, 1000);

  const reset = () => {
    lines.forEach((line) => line.classList.add("is-waiting"));
    words.flat().forEach((word) => word.classList.add("is-hidden"));
    seconds = 18 * 60 + 2;
  };
  const showAll = () => {
    live.classList.remove("is-playing", "is-speaking", "is-resetting");
    lines.forEach((line) =>
      line.classList.remove("is-waiting", "is-entering", "is-current"),
    );
    words.flat().forEach((word) => word.classList.remove("is-hidden"));
  };

  whileVisible(live, async (signal) => {
    signal.addEventListener("abort", showAll, { once: true });
    live.classList.add("is-playing");
    for (;;) {
      reset();
      live.classList.remove("is-resetting");
      for (const [index, line] of lines.entries()) {
        lines.forEach((other) =>
          other.classList.toggle("is-current", other === line),
        );
        line.classList.remove("is-waiting");
        line.classList.add("is-entering");
        await step(signal, 30);
        line.classList.remove("is-entering");
        live.classList.add("is-speaking");
        for (const word of words[index]) {
          bars.forEach((bar) =>
            bar.style.setProperty("--level", String(1.5 + Math.random() * 3)),
          );
          word.classList.remove("is-hidden");
          await step(signal, 110);
        }
        live.classList.remove("is-speaking");
        await step(signal, 1100);
      }
      await step(signal, 2600);
      live.classList.add("is-resetting");
      await step(signal, 320);
    }
  });
}

// Search card: type the query, then reveal the matches.
const search = document.querySelector("[data-search-demo]");
if (search) {
  const typed = search.querySelector(".typed");
  const query = typed.textContent;
  const results = [...search.querySelectorAll(".mock-row")];
  whileVisible(
    search,
    async (signal) => {
      typed.textContent = "";
      results.forEach((row) => row.classList.add("is-hidden"));
      search.classList.add("is-typing");
      for (const char of query) {
        typed.textContent += char;
        await step(signal, 70);
      }
      await step(signal, 250);
      search.classList.remove("is-typing");
      for (const row of results) {
        row.classList.remove("is-hidden");
        await step(signal, 80);
      }
    },
    { once: true },
  );
}

// Notes card: moments appear one after another.
const notes = document.querySelector("[data-notes-demo]");
if (notes) {
  const rows = [...notes.querySelectorAll(".mock-row")];
  whileVisible(
    notes,
    async (signal) => {
      rows.forEach((row) => row.classList.add("is-hidden"));
      await step(signal, 200);
      for (const row of rows) {
        row.classList.remove("is-hidden");
        await step(signal, 140);
      }
    },
    { once: true },
  );
}
