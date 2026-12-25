const { defineConfig } = require("@playwright/test");

const baseURL = process.env.E2E_BASE_URL || "http://127.0.0.1:8083";
if (baseURL !== "http://127.0.0.1:8083") {
  throw new Error("Les tests E2E sont limités à la copie de validation sur http://127.0.0.1:8083.");
}

module.exports = defineConfig({
  testDir: "./tests/e2e",
  reporter: "list",
  use: {
    baseURL,
    browserName: "chromium",
    channel: "msedge",
    headless: true
  }
});
