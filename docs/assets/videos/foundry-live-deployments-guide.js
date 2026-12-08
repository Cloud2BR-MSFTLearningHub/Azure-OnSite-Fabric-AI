const scenarioUrl =
  "https://ai.azure.com/nextgen/r/Qw27J4BlRqS48Oghl3sCOw,rg-fabric-ai-foundry,,fa-4de67ff8b9f58,fabric-ai-4de67ff8b9f58/build/models/deployments?tid=dfabe929-db69-48f2-bcc7-159a22ab46a8";

await page.goto(scenarioUrl);
await page.waitForTimeout(8000);

const viewport = await page.evaluate(() => ({
  width: innerWidth,
  height: innerHeight,
}));
const even = (value) => Math.max(2, Math.floor(value / 2) * 2);
const scale = Math.min(1, 1280 / viewport.width);

await page.screencast.start({
  path: "docs/assets/videos/foundry-live-deployments-guide.webm",
  size: {
    width: even(viewport.width * scale),
    height: even(viewport.height * scale),
  },
});

try {
  await page.screencast.showActions();

  await page.evaluate(() => {
    document.querySelectorAll("body *").forEach((element) => {
      if (
        element.children.length === 0 &&
        typeof element.textContent === "string" &&
        element.textContent.includes("@")
      ) {
        element.textContent = "••••••••";
      }
    });
  });

  await page.screencast.showChapter("Live Foundry deployments");
  await page.waitForTimeout(2500);

  const chatDeployment = page.getByText("gpt6luna-demo", { exact: true }).first();
  await chatDeployment.waitFor({ state: "visible", timeout: 10000 });
  await chatDeployment.scrollIntoViewIfNeeded();
  await page.screencast.showChapter("GPT-6 Luna chat model");
  await page.waitForTimeout(3000);

  const embeddingDeployment = page
    .getByText("text-embedding-3-large", { exact: true })
    .first();
  await embeddingDeployment.scrollIntoViewIfNeeded();
  await page.screencast.showChapter("Text embedding model");
  await page.waitForTimeout(3000);

  await page.screencast.showChapter("Succeeded and ready");
  await page.waitForTimeout(2500);
} finally {
  await page.screencast.stop();
}
