const fs = require('node:fs');
const path = require('node:path');

const capturesRoot = path.resolve(GetResourcePath(GetCurrentResourceName()), 'captures');
let temporaryFileSequence = 0;

function scenarioDirectory(scenarioId) {
    if (typeof scenarioId !== 'string' || !/^[a-zA-Z]+_(?:male|female)$/.test(scenarioId)) {
        throw new Error('Некоректний код сценарію.');
    }
    const directory = path.resolve(capturesRoot, scenarioId);
    if (!directory.startsWith(`${capturesRoot}${path.sep}`)) throw new Error('Некоректний шлях сценарію.');
    return directory;
}

function writeAtomically(targetPath, data) {
    temporaryFileSequence += 1;
    const temporaryPath = `${targetPath}.${process.pid}.${temporaryFileSequence}.tmp`;
    try {
        fs.writeFileSync(temporaryPath, data, { flag: 'wx' });
        fs.renameSync(temporaryPath, targetPath);
    } finally {
        if (fs.existsSync(temporaryPath)) fs.unlinkSync(temporaryPath);
    }
}

function writeCaptureAndManifest(imagePath, image, manifestPath, manifestJson) {
    const previousImage = fs.existsSync(imagePath) ? fs.readFileSync(imagePath) : null;
    const temporaryImage = `${imagePath}.${process.pid}.${++temporaryFileSequence}.tmp`;
    const temporaryManifest = `${manifestPath}.${process.pid}.${++temporaryFileSequence}.tmp`;
    let imageReplaced = false;
    try {
        fs.writeFileSync(temporaryImage, image, { flag: 'wx' });
        fs.writeFileSync(temporaryManifest, manifestJson, { flag: 'wx' });
        fs.renameSync(temporaryImage, imagePath);
        imageReplaced = true;
        fs.renameSync(temporaryManifest, manifestPath);
    } catch (error) {
        if (imageReplaced) {
            if (previousImage === null) fs.unlinkSync(imagePath);
            else writeAtomically(imagePath, previousImage);
        }
        throw error;
    } finally {
        if (fs.existsSync(temporaryImage)) fs.unlinkSync(temporaryImage);
        if (fs.existsSync(temporaryManifest)) fs.unlinkSync(temporaryManifest);
    }
}

global.exports('clearPhotoStudioScenario', (scenarioId) => {
    const directory = scenarioDirectory(scenarioId);
    const imagesDirectory = path.join(directory, 'images');
    if (fs.existsSync(imagesDirectory)) {
        for (const entry of fs.readdirSync(imagesDirectory, { withFileTypes: true })) {
            if (entry.isFile() && entry.name.endsWith('.webp')) fs.unlinkSync(path.join(imagesDirectory, entry.name));
        }
    }
    const manifestPath = path.join(directory, 'manifest.json');
    if (fs.existsSync(manifestPath)) fs.unlinkSync(manifestPath);
    return true;
});

global.exports('writePhotoStudioBatchCapture', (scenarioId, itemId, dataUrl, manifestJson) => {
    const directory = scenarioDirectory(scenarioId);
    if (typeof itemId !== 'string' || !/^[A-Za-z0-9_-]{1,140}$/.test(itemId)) throw new Error('Некоректна назва кадру.');
    if (typeof dataUrl !== 'string' || dataUrl.length > 4 * 1024 * 1024) throw new Error('Некоректне зображення.');
    const match = dataUrl.match(/^data:image\/webp;base64,([A-Za-z0-9+/=]+)$/);
    if (!match) throw new Error('Знімок має бути у форматі WebP.');
    const image = Buffer.from(match[1], 'base64');
    if (image.length < 64 || image.length > 1536 * 1024
        || image.subarray(0, 4).toString('ascii') !== 'RIFF'
        || image.subarray(8, 12).toString('ascii') !== 'WEBP') {
        throw new Error('Некоректний WebP кадр.');
    }
    const manifest = JSON.parse(manifestJson);
    if (!Array.isArray(manifest.items) || manifest.items.length > 1000) throw new Error('Некоректний manifest.');
    const itemIds = new Set();
    for (const item of manifest.items) {
        if (!item || typeof item.id !== 'string' || itemIds.has(item.id)
            || typeof item.image !== 'string' || !/^images\/[A-Za-z0-9_-]{1,140}\.webp$/.test(item.image)) {
            throw new Error('У manifest є некоректні або повторні варіанти.');
        }
        itemIds.add(item.id);
    }

    const imagesDirectory = path.join(directory, 'images');
    fs.mkdirSync(imagesDirectory, { recursive: true });
    if (!manifest.items.some((item) => item.image === `images/${itemId}.webp`)) {
        throw new Error('Кадр відсутній у manifest.');
    }
    writeCaptureAndManifest(
        path.join(imagesDirectory, `${itemId}.webp`),
        image,
        path.join(directory, 'manifest.json'),
        JSON.stringify(manifest),
    );
    return true;
});
