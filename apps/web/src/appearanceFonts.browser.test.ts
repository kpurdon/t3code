import { describe, expect, it } from "vite-plus/test";

import "~/index.css";
import { applyAppearanceFontVariables } from "./appearanceFonts";

function renderedFontSize(style: (probe: HTMLElement) => void): string {
  const probe = document.createElement("div");
  style(probe);
  document.body.append(probe);
  try {
    return getComputedStyle(probe).fontSize;
  } finally {
    probe.remove();
  }
}

const composerFontSize = () =>
  renderedFontSize((probe) => {
    // The composer editor's own size class.
    probe.className = "text-(length:--font-size-prompt,var(--text-sm))";
  });

const touchComposerFontSize = () =>
  renderedFontSize((probe) => {
    probe.style.fontSize = "var(--font-size-prompt-touch)";
  });

describe("applyAppearanceFontVariables", () => {
  it("sizes the composer from the interface size until fonts are set separately", () => {
    const root = document.documentElement;
    const style = root.getAttribute("style");
    const preferences = {
      sans: "",
      code: "",
      composer: "",
      sizeInterface: 20,
      sizePrompt: 14,
      sizeCode: 13,
      sizeResponse: 14,
      responseSizing: false,
      smoothing: true,
    };
    try {
      applyAppearanceFontVariables(root, { ...preferences, separate: false });
      expect(composerFontSize()).toBe("17.5px");
      expect(touchComposerFontSize()).toBe("17.5px");

      applyAppearanceFontVariables(root, { ...preferences, separate: true });
      expect(composerFontSize()).toBe("14px");
      // iOS zooms into inputs under 16px.
      expect(touchComposerFontSize()).toBe("16px");
    } finally {
      if (style === null) root.removeAttribute("style");
      else root.setAttribute("style", style);
    }
  });

  it("widens the numbered-list gutter only when the interface font's marker would clip", () => {
    const root = document.documentElement;
    const style = root.getAttribute("style");
    const gutter = (sans: string) => {
      applyAppearanceFontVariables(root, {
        sans,
        code: "",
        composer: "",
        sizeInterface: 16,
        sizePrompt: 14,
        sizeCode: 13,
        sizeResponse: 14,
        responseSizing: false,
        smoothing: true,
        separate: false,
      });
      const markdown = document.createElement("div");
      markdown.className = "chat-markdown";
      markdown.style.fontSize = "14px";
      const list = document.createElement("ol");
      markdown.append(list);
      document.body.append(markdown);
      try {
        return Number.parseFloat(getComputedStyle(list).paddingInlineStart);
      } finally {
        markdown.remove();
      }
    };
    try {
      // `0. ` in a 14px monospace font is about 25px, past the 20px default.
      expect(gutter("monospace")).toBeGreaterThan(24);
      expect(gutter("sans-serif")).toBe(20);
    } finally {
      if (style === null) root.removeAttribute("style");
      else root.setAttribute("style", style);
    }
  });
});

it("sizes only assistant prose and headings while preserving code, prompts and interface scaling", () => {
  const root = document.documentElement;
  const savedStyle = root.getAttribute("style");
  const savedFlag = root.hasAttribute("data-response-font-sizing");
  const host = document.createElement("div");
  host.innerHTML =
    '<div class="chat-markdown assistant-response-markdown text-sm leading-relaxed"><h1>Heading</h1><p>Answer <code>inline</code></p><ul><li>Item</li></ul><table><tbody><tr><td>Table text</td></tr></tbody></table><div class="chat-markdown-codeblock"><pre><code>const code = true;</code></pre></div></div><div class="chat-markdown user-message-markdown text-sm"><p>User message</p></div>';
  document.body.append(host);
  const size = (selector: string) => getComputedStyle(host.querySelector(selector)!).fontSize;
  const preferences = {
    sans: "",
    code: "",
    composer: "",
    sizeInterface: 16,
    sizePrompt: 14,
    sizeCode: 13,
    sizeResponse: 21,
    responseSizing: false,
    smoothing: true,
    separate: true,
  };
  try {
    applyAppearanceFontVariables(root, preferences);
    expect(size(".assistant-response-markdown p")).toBe("14px");
    applyAppearanceFontVariables(root, { ...preferences, responseSizing: true });
    expect(size(".assistant-response-markdown p")).toBe("21px");
    expect(size(".assistant-response-markdown li")).toBe("21px");
    expect(size(".assistant-response-markdown td")).toBe("21px");
    expect(size(".assistant-response-markdown h1")).toBe("30px");
    expect(size(".assistant-response-markdown p code")).toBe("17.85px");
    expect(size("pre code")).toBe("13px");
    expect(getComputedStyle(host.querySelector("pre")!).marginBlock).toBe("0px");
    expect(size(".user-message-markdown p")).toBe("14px");
    expect(composerFontSize()).toBe("14px");
    applyAppearanceFontVariables(root, { ...preferences, responseSizing: true, sizeInterface: 20 });
    expect(size(".assistant-response-markdown p")).toBe("21px");
    expect(size(".assistant-response-markdown h1")).toBe("30px");
    expect(size(".user-message-markdown p")).toBe("17.5px");
    applyAppearanceFontVariables(root, {
      ...preferences,
      responseSizing: false,
      sizeInterface: 20,
    });
    expect(size(".assistant-response-markdown p")).toBe("17.5px");
    expect(size(".assistant-response-markdown h1")).toBe("25px");
    expect(root.style.getPropertyValue("--font-size-response")).toBe("");
  } finally {
    host.remove();
    if (savedStyle === null) root.removeAttribute("style");
    else root.setAttribute("style", savedStyle);
    root.toggleAttribute("data-response-font-sizing", savedFlag);
  }
});
