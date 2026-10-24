import { defineConfig } from '@playwright/test';
export default defineConfig({
	testDir: './tests/browser',
	use: { screenshot: 'only-on-failure', baseURL: 'http://127.0.0.1:5175', viewport: { width: 1920, height: 1080 } },
	webServer: { command: 'yarn ui:client:dev --host 127.0.0.1 --port 5175', url: 'http://127.0.0.1:5175', reuseExistingServer: false },
	workers: 1,
	reporter: 'line',
});
