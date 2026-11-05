// 仅在浏览器里跑 `npm run dev` 时用到。
// 正式桌面壳的 frontendDist 是 https://chatgpt.com/，本目录不会被打进安装程序。
const CHATGPT_URL = "https://chatgpt.com/";

const hint = document.querySelector<HTMLElement>("#shortcut-hint");
if (hint) {
  hint.textContent =
    "桌面壳直接加载 " + CHATGPT_URL + "，安装后按 Alt+X 唤出或收起小窗（ChatGPT 需要代理可达）。";
}

const openButton = document.querySelector<HTMLButtonElement>("#open-chatgpt");
openButton?.addEventListener("click", () => {
  window.location.href = CHATGPT_URL;
});
