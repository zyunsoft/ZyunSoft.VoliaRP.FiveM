const fs = require('node:fs');
const path = require('node:path');

const resourceRoot = path.resolve(GetResourcePath(GetCurrentResourceName()));
const scenariosRoot = path.join(resourceRoot, 'scenarios');

function scenarioDirectory(scenarioId) {
    if (typeof scenarioId !== 'string' || !/^[A-Za-z0-9_-]+$/.test(scenarioId)) {
        throw new Error('Invalid scenario id');
    }
    const directory = path.resolve(scenariosRoot, scenarioId);
    if (!directory.startsWith(`${scenariosRoot}${path.sep}`)) throw new Error('Unsafe scenario path');
    return directory;
}

global.exports('clearScenarioOutput', (scenarioId) => {
    const directory = scenarioDirectory(scenarioId);
    const imagesDirectory = path.join(directory, 'images');
    let removed = 0;

    if (fs.existsSync(imagesDirectory)) {
        for (const entry of fs.readdirSync(imagesDirectory, { withFileTypes: true })) {
            if (!entry.isFile() || !/\.(?:webp|png)$/i.test(entry.name)) continue;
            fs.unlinkSync(path.join(imagesDirectory, entry.name));
            removed += 1;
        }
    }

    const manifestPath = path.join(directory, 'manifest.json');
    if (fs.existsSync(manifestPath)) fs.unlinkSync(manifestPath);
    return removed;
});
