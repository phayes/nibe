(() => {
    "use strict";

    // The book has a single light theme. Forget any theme a reader picked
    // before the picker was removed, so later pages load in the light theme.
    try {
        localStorage.removeItem("mdbook-theme");
    } catch {
        // Storage can be unavailable, for example in private browsing.
    }

    async function copyName(name) {
        if (navigator.clipboard?.writeText) {
            try {
                await navigator.clipboard.writeText(name);
                return;
            } catch {
                // Older browsers and local previews may require the legacy API.
            }
        }
        const previousFocus = document.activeElement;
        const field = document.createElement("textarea");
        field.value = name;
        field.className = "nibe-copy-field";
        field.setAttribute("readonly", "");
        document.body.append(field);
        try {
            field.select();
            if (!document.execCommand("copy")) throw new Error("Clipboard unavailable");
        } finally {
            field.remove();
            previousFocus?.focus({ preventScroll: true });
        }
    }

    function initializeCopyButtons() {
        document.querySelectorAll(".nibe-variant[data-qualified-name]").forEach(panel => {
            const heading = panel.querySelector("h4");
            if (!heading || heading.querySelector(".nibe-copy-name")) return;
            const name = panel.dataset.qualifiedName;
            const button = document.createElement("button");
            button.type = "button";
            button.className = "nibe-copy-name";
            button.title = `Copy ${name}`;
            button.setAttribute("aria-label", button.title);
            button.innerHTML = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M10 13a5 5 0 0 0 7 0l3-3a5 5 0 0 0-7-7l-2 2M14 11a5 5 0 0 0-7 0l-3 3a5 5 0 0 0 7 7l2-2"/></svg>';
            const status = document.createElement("span");
            status.className = "nibe-copy-status";
            status.setAttribute("role", "status");
            let reset;
            button.addEventListener("click", async () => {
                clearTimeout(reset);
                status.textContent = "";
                try {
                    await copyName(name);
                    status.textContent = "Copied!";
                } catch {
                    status.textContent = `Copy unavailable: ${name}`;
                }
                reset = setTimeout(() => { status.textContent = ""; }, 5000);
            });
            // Keep the copy action separate from mdBook's heading permalink.
            heading.append(button, status);
        });
    }

    // Show each generated source link as an icon at the end of the heading it
    // follows, instead of on a line of its own.
    function initializeSourceLinks() {
        document.querySelectorAll("p.nibe-source").forEach(block => {
            const heading = block.previousElementSibling;
            const link = block.querySelector("a");
            if (!link || !/^H[1-6]$/.test(heading?.tagName)) return;
            link.className = "nibe-source-link";
            link.target = "_blank";
            link.rel = "noopener noreferrer";
            link.setAttribute("aria-label", link.title);
            link.innerHTML = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M16 18l6-6-6-6M8 6l-6 6 6 6"/></svg>';
            heading.append(link);
            block.remove();
        });
    }

    // Open Wikipedia links in a new tab so readers keep their place in the book.
    function initializeExternalLinks() {
        document.querySelectorAll("a[href]").forEach(link => {
            if (!/(^|\.)wikipedia\.org$/.test(link.hostname)) return;
            link.target = "_blank";
            link.rel = "noopener noreferrer";
        });
    }

    const MATHJAX_URL = "https://cdn.jsdelivr.net/npm/mathjax@3.2.2/es5/tex-chtml.js";

    // The parts of a number expression in TeX, such as 2^{31} - 1,
    // 1.7 \times 10^{38} or 5 \cdot 2^{-11}: an optional sign before each
    // term, the factors of a term, and the product sign between factors. A
    // factor is a power with an integer base and exponent, such as 2^{-31}, or
    // a plain number, such as 1 or 0.5.
    const NUMBER_SIGN = /\s*([+-]?)\s*/y;
    const NUMBER_FACTOR = /(\d+)\^\{(-?\d+)\}|(\d+(?:\.\d+)?)/y;
    const NUMBER_PRODUCT = /\s*\\(?:cdot|times)\s*/y;

    // Whole numbers are shown in full. Other values with at most
    // MAX_EXACT_DIGITS significant digits are shown exactly, and the rest are
    // rounded to ROUNDED_DIGITS significant digits, or to a whole number when
    // they are larger.
    const MAX_EXACT_DIGITS = 12;
    const ROUNDED_DIGITS = 10;

    // Exponents beyond this size get no hover, which keeps the arithmetic fast.
    const MAX_EXPONENT = 1024n;

    // Returns the exact value of a decimal string such as "1.7" as a fraction
    // { num, den }.
    function decimalFraction(text) {
        const [whole, fraction = ""] = text.split(".");
        return { num: BigInt(whole + fraction), den: 10n ** BigInt(fraction.length) };
    }

    function gcd(a, b) {
        while (b !== 0n) [a, b] = [b, a % b];
        return a;
    }

    // Returns the exact value of the TeX `tex` as a fraction { num, den } with
    // den > 0, when `tex` is one or more terms joined by + or -, each a
    // product of factors joined by \cdot or \times, and at least one factor
    // is a power. Returns null otherwise.
    function numberValue(tex) {
        let at = 0;
        // Returns the match of the sticky `pattern` at `at` and moves past it,
        // or returns null.
        const take = pattern => {
            pattern.lastIndex = at;
            const match = pattern.exec(tex);
            if (match) at = pattern.lastIndex;
            return match;
        };

        let num = 0n;
        let den = 1n;
        let notable = false;
        for (let first = true; first || at < tex.length; first = false) {
            // Every term after the first needs an operator.
            const sign = take(NUMBER_SIGN)[1];
            if (!first && !sign) return null;

            // Multiply the term's factors together.
            const term = { num: sign === "-" ? -1n : 1n, den: 1n };
            do {
                const factor = take(NUMBER_FACTOR);
                if (!factor) return null;
                const [, base, exponent, plain] = factor;
                if (base !== undefined) {
                    const e = BigInt(exponent);
                    const b = BigInt(base);
                    if ((b === 0n && e < 0n) || e > MAX_EXPONENT || -e > MAX_EXPONENT) return null;
                    if (e >= 0n) term.num *= b ** e;
                    else term.den *= b ** -e;
                    notable = true;
                } else {
                    const value = decimalFraction(plain);
                    term.num *= value.num;
                    term.den *= value.den;
                }
            } while (take(NUMBER_PRODUCT));

            // Add it to the running sum.
            num = num * term.den + term.num * den;
            den *= term.den;
            if (!tex.slice(at).trim()) break;
        }
        if (!notable) return null;
        const divisor = gcd(num < 0n ? -num : num, den);
        return { num: num / divisor, den: den / divisor };
    }

    // Returns `digits / 10^places` written in decimal, with commas between
    // groups of three digits before the point and thin spaces after it.
    function decimalText(digits, places) {
        const text = digits.toString().padStart(places + 1, "0");
        const whole = text.slice(0, text.length - places).replace(/\B(?=(\d{3})+$)/g, ",");
        if (places === 0) return whole;
        const fraction = text.slice(text.length - places).replace(/(\d{3})(?=\d)/g, "$1 ");
        return `${whole}.${fraction}`;
    }

    // Returns the exact fraction `value` as text for its hover: "= " and the
    // exact decimal when it is short enough, otherwise "≈ " and the value
    // rounded to ROUNDED_DIGITS significant digits.
    function formatValue({ num, den }) {
        const sign = num < 0n ? "−" : "";
        const n = num < 0n ? -num : num;
        if (n % den === 0n) return `= ${sign}${decimalText(n / den, 0)}`;

        // A fraction whose denominator has no prime factors but 2 and 5 has a
        // finite decimal expansion.
        let rest = den;
        let twos = 0;
        let fives = 0;
        while (rest % 2n === 0n) { rest /= 2n; twos++; }
        while (rest % 5n === 0n) { rest /= 5n; fives++; }
        if (rest === 1n) {
            const places = Math.max(twos, fives);
            const digits = n * 10n ** BigInt(places) / den;
            if (digits.toString().length <= MAX_EXACT_DIGITS) return `= ${sign}${decimalText(digits, places)}`;
        }

        // Round half up to ROUNDED_DIGITS significant digits, starting from
        // the decimal exponent of the leading digit.
        let exponent = n.toString().length - den.toString().length;
        const below = exponent >= 0 ? n < den * 10n ** BigInt(exponent) : n * 10n ** BigInt(-exponent) < den;
        if (below) exponent--;
        const places = Math.max(0, ROUNDED_DIGITS - 1 - exponent);
        const scale = 10n ** BigInt(places);
        const digits = (2n * n * scale + den) / (2n * den);
        return `≈ ${sign}${decimalText(digits, places)}`;
    }

    // Returns a focusable wrapper around the inline `math` element that shows
    // `text` when hovered or focused, until Escape is pressed.
    let valueCount = 0;
    function withValue(math, text) {
        const wrapper = document.createElement("span");
        wrapper.className = "nibe-number";
        wrapper.tabIndex = 0;
        const tip = document.createElement("span");
        tip.className = "nibe-number-value";
        tip.id = `nibe-number-value-${++valueCount}`;
        tip.setAttribute("role", "tooltip");
        tip.textContent = text;
        wrapper.setAttribute("aria-describedby", tip.id);
        wrapper.append(math, tip);

        // Shift the shown value left when it would run past the window's edge.
        const place = () => {
            wrapper.classList.remove("nibe-number-dismissed");
            tip.style.left = "0px";
            const rect = tip.getBoundingClientRect();
            const overflow = rect.right - (document.documentElement.clientWidth - 8);
            if (overflow > 0) tip.style.left = `${-Math.min(overflow, rect.left - 8)}px`;
        };
        wrapper.addEventListener("pointerenter", place);
        wrapper.addEventListener("focusin", place);
        wrapper.addEventListener("keydown", event => {
            if (event.key === "Escape") wrapper.classList.add("nibe-number-dismissed");
        });
        return wrapper;
    }

    // Typeset math written in GitHub's syntax: $`...`$ for inline math and a
    // ```math fenced block for display math. Pages without math load nothing.
    function initializeMath() {
        const elements = [];

        // Inline math is a code span with a "$" directly on each side.
        document.querySelectorAll("main code").forEach(code => {
            if (code.parentElement.tagName === "PRE") return;
            const before = code.previousSibling;
            const after = code.nextSibling;
            if (before?.nodeType !== Node.TEXT_NODE || !before.data.endsWith("$")) return;
            if (after?.nodeType !== Node.TEXT_NODE || !after.data.startsWith("$")) return;
            before.data = before.data.slice(0, -1);
            after.data = after.data.slice(1);
            const math = document.createElement("span");
            math.className = "nibe-math";
            math.textContent = `\\(${code.textContent}\\)`;
            const value = numberValue(code.textContent);
            code.replaceWith(value ? withValue(math, formatValue(value)) : math);
            elements.push(math);
        });

        // Display math is a fenced code block tagged "math".
        document.querySelectorAll("main pre > code.language-math").forEach(code => {
            const math = document.createElement("div");
            math.className = "nibe-math nibe-math-display";
            math.textContent = `\\[${code.textContent}\\]`;
            code.parentElement.replaceWith(math);
            elements.push(math);
        });
        if (elements.length === 0) return;

        // Load MathJax and typeset only the elements created above.
        window.MathJax = {
            tex: { inlineMath: [["\\(", "\\)"]], displayMath: [["\\[", "\\]"]] },
            // Size math so its digits match the height of the prose digits.
            // MathJax's default, matching the prose font's x-height, enlarges
            // math by about a fifth next to the book's sans-serif text.
            chtml: { matchFontHeight: false, scale: 1.08 },
            startup: {
                typeset: false,
                ready() {
                    window.MathJax.startup.defaultReady();
                    window.MathJax.typesetPromise(elements);
                },
            },
        };
        const script = document.createElement("script");
        script.src = MATHJAX_URL;
        script.async = true;
        document.head.append(script);
    }

    function initialize() {
        initializeExternalLinks();
        initializeMath();
        // Source links go before the copy buttons so the copy status text
        // cannot shift them. Print styles hide both.
        initializeSourceLinks();

        // The printable book should always contain every specialization.
        if (window.location.pathname.endsWith("/print.html")) return;

        initializeCopyButtons();

        const selectors = [];
        // The ways a family's versions can differ, with the label shown beside the tabs.
        const axisLabels = new Map([
            ["type", "Type"],
            ["dim", "Dimension"],
            ["dim type", "Dimension and type"],
        ]);
        document.querySelectorAll(".nibe-variants[data-axes]").forEach((family, familyIndex) => {
            if (family.classList.contains("nibe-tabs-ready")) return;
            // A family is labelled along one axis or two, such as "dim type".
            const axisLabel = axisLabels.get(family.dataset.axes);
            if (!axisLabel) return;
            const axes = family.dataset.axes.split(" ");
            const panels = Array.from(family.children).filter(child => child.classList.contains("nibe-variant"));
            // Each tab shows its panel's values on the family's axes, such as `vec3f`, `2d` or `2d f32`.
            const types = panels.map(panel => {
                const values = axes.map(axis => panel.dataset[axis]);
                return values.every(Boolean) ? values.join(" ") : "";
            });
            // Leave malformed or singleton families readable without controls.
            if (panels.length < 2 || types.some(type => !type) || new Set(types).size !== types.length) return;

            const row = document.createElement("div");
            row.className = "nibe-type-controls";
            const label = document.createElement("span");
            label.className = "nibe-type-label";
            label.textContent = axisLabel;
            row.append(label);
            const list = document.createElement("div");
            list.className = "nibe-type-tabs";
            list.setAttribute("role", "tablist");
            list.setAttribute("aria-label", `${family.dataset.family} ${axisLabel.toLowerCase()}`);
            row.append(list);

            const tabs = panels.map((panel, index) => {
                const tab = document.createElement("button");
                tab.type = "button";
                tab.textContent = types[index];
                tab.id = `nibe-tab-${familyIndex}-${index}`;
                panel.id ||= `nibe-panel-${familyIndex}-${index}`;
                tab.setAttribute("role", "tab");
                tab.setAttribute("aria-controls", panel.id);
                panel.setAttribute("role", "tabpanel");
                panel.setAttribute("aria-labelledby", tab.id);
                panel.tabIndex = 0;
                list.append(tab);
                return tab;
            });

            function select(index, focus = false) {
                panels.forEach((panel, i) => {
                    const selected = i === index;
                    panel.dataset.active = String(selected);
                    tabs[i].setAttribute("aria-selected", String(selected));
                    tabs[i].tabIndex = selected ? 0 : -1;
                });
                if (focus) tabs[index].focus();
            }

            tabs.forEach((tab, index) => {
                tab.addEventListener("click", () => select(index));
                tab.addEventListener("keydown", event => {
                    let next;
                    switch (event.key) {
                        case "ArrowRight": next = (index + 1) % tabs.length; break;
                        case "ArrowLeft": next = (index + tabs.length - 1) % tabs.length; break;
                        case "Home": next = 0; break;
                        case "End": next = tabs.length - 1; break;
                        default: return;
                    }
                    event.preventDefault();
                    // Keep mdBook's page-navigation shortcuts from handling tab arrows.
                    event.stopPropagation();
                    select(next, true);
                });
            });

            select(0);
            family.prepend(row);
            // CSS hides variants only after all controls and handlers exist.
            family.classList.add("nibe-tabs-ready");
            selectors.push({ panels, select });
        });

        function revealHash() {
            let id;
            try {
                id = decodeURIComponent(window.location.hash.slice(1));
            } catch {
                return;
            }
            if (!id) return;
            const target = document.getElementById(id);
            if (!target) return;
            for (const { panels, select } of selectors) {
                const index = panels.findIndex(panel => panel === target || panel.contains(target));
                if (index !== -1) {
                    select(index);
                    target.scrollIntoView();
                    break;
                }
            }
        }
        revealHash();
        window.addEventListener("hashchange", revealHash);
        // A link to the fragment already in the address bar fires no
        // hashchange, so reveal its target on click as well.
        document.addEventListener("click", event => {
            // Leave clicks that open the link elsewhere, such as in a new tab, alone.
            if (event.defaultPrevented || event.button !== 0) return;
            if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
            const link = event.target.closest?.("a[href*='#']");
            if (!link || link.hash !== window.location.hash) return;
            if (link.origin !== window.location.origin || link.pathname !== window.location.pathname) return;
            revealHash();
        });
    }

    if (document.readyState === "loading") {
        document.addEventListener("DOMContentLoaded", initialize, { once: true });
    } else {
        initialize();
    }
})();
