const fs = require('node:fs');
const path = require('node:path');

const capturesRoot = path.resolve(GetResourcePath('volia'), 'captures');
const maximumImageBytes = 1536 * 1024;
let temporaryFileSequence = 0;

function scenarioDirectory(scenarioId) {
    if (typeof scenarioId !== 'string' || !/^[A-Za-z0-9_-]+$/.test(scenarioId)) {
        throw new Error('Invalid scenario id');
    }
    const directory = path.resolve(capturesRoot, scenarioId);
    if (!directory.startsWith(`${capturesRoot}${path.sep}`)) throw new Error('Unsafe scenario path');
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

global.exports('writeScenarioImage', (scenarioId, itemId, data) => {
    const directory = scenarioDirectory(scenarioId);
    const safeItemId = String(itemId);
    if (!/^[A-Za-z0-9_-]{1,80}$/.test(safeItemId)) throw new Error('Invalid item id');
    if (typeof data !== 'string') throw new Error('Invalid image payload');

    const match = data.match(/^data:image\/webp;base64,([A-Za-z0-9+/=]+)$/);
    if (!match) throw new Error('Invalid WebP payload');

    const image = Buffer.from(match[1], 'base64');
    if (image.length < 1024) throw new Error('Image is too small');
    if (image.length > maximumImageBytes) throw new Error('Image is too large');
    if (image.subarray(0, 4).toString('ascii') !== 'RIFF'
        || image.subarray(8, 12).toString('ascii') !== 'WEBP') {
        throw new Error('Decoded payload is not WebP');
    }

    const imagesDirectory = path.join(directory, 'images');
    fs.mkdirSync(imagesDirectory, { recursive: true });
    const targetPath = path.join(imagesDirectory, `${safeItemId}.webp`);
    temporaryFileSequence += 1;
    const temporaryPath = `${targetPath}.${process.pid}.${temporaryFileSequence}.tmp`;
    try {
        fs.writeFileSync(temporaryPath, image, { flag: 'wx' });
        fs.renameSync(temporaryPath, targetPath);
    } finally {
        if (fs.existsSync(temporaryPath)) fs.unlinkSync(temporaryPath);
    }
    return true;
});

global.exports('writeScenarioManifest', (scenarioId, data) => {
    const directory = scenarioDirectory(scenarioId);
    if (typeof data !== 'string' || data.length > 8 * 1024 * 1024) throw new Error('Invalid manifest');
    JSON.parse(data);
    fs.mkdirSync(directory, { recursive: true });
    const targetPath = path.join(directory, 'manifest.json');
    temporaryFileSequence += 1;
    const temporaryPath = `${targetPath}.${process.pid}.${temporaryFileSequence}.tmp`;
    try {
        fs.writeFileSync(temporaryPath, data, { encoding: 'utf8', flag: 'wx' });
        fs.renameSync(temporaryPath, targetPath);
    } finally {
        if (fs.existsSync(temporaryPath)) fs.unlinkSync(temporaryPath);
    }
    return true;
});
