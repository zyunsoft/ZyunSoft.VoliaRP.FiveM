const fs = require('node:fs');
const path = require('node:path');

const capturesRoot = path.resolve(GetResourcePath(GetCurrentResourceName()), 'captures');
let temporaryFileSequence = 0;
const manifestStates = new Map();
const manifestTail = Buffer.from('\n]}');

function scenarioDirectory(scenarioId) {
    if (typeof scenarioId !== 'string' || !/^[a-zA-Z]+_(?:male|female)$/.test(scenarioId)) throw new Error('Некоректний код сценарію.');
    const directory = path.resolve(capturesRoot, scenarioId);
    if (!directory.startsWith(`${capturesRoot}${path.sep}`)) throw new Error('Некоректний шлях сценарію.');
    return directory;
}
function writeAtomically(targetPath, data) {
    const temporaryPath = `${targetPath}.${process.pid}.${++temporaryFileSequence}.tmp`;
    try { fs.writeFileSync(temporaryPath, data, {flag:'wx'}); fs.renameSync(temporaryPath, targetPath); }
    finally { if (fs.existsSync(temporaryPath)) fs.unlinkSync(temporaryPath); }
}
function writeFully(fd, data, position) {
    let offset=0;
    while (offset<data.length) {
        const written=fs.writeSync(fd,data,offset,data.length-offset,position+offset);
        if (!written) throw new Error('Не вдалося дописати manifest.');
        offset+=written;
    }
}
global.exports('clearPhotoStudioScenario', (scenarioId) => {
    const directory=scenarioDirectory(scenarioId), imagesDirectory=path.join(directory,'images');
    manifestStates.delete(scenarioId);
    fs.mkdirSync(imagesDirectory,{recursive:true});
    if (fs.existsSync(imagesDirectory)) {
        for (const entry of fs.readdirSync(imagesDirectory,{withFileTypes:true})) {
            if (entry.isFile() && entry.name.endsWith('.webp')) fs.unlinkSync(path.join(imagesDirectory,entry.name));
        }
    }
    const header=Buffer.from(`{"version":1,"generatedAt":${JSON.stringify(new Date().toISOString())},"items":[`);
    writeAtomically(path.join(directory,'manifest.json'),Buffer.concat([header,manifestTail]));
    manifestStates.set(scenarioId,{position:header.length,ids:new Set()});
    return true;
});

// Append one record and a small closing tail. The manifest remains normal JSON;
// neither the Lua/JS boundary nor disk IO copies all previous records per frame.
global.exports('writePhotoStudioBatchCapture', (scenarioId,itemId,dataUrl,itemJson) => {
    const directory=scenarioDirectory(scenarioId), state=manifestStates.get(scenarioId);
    if (!state) throw new Error('Сценарій не ініціалізований.');
    if (typeof itemId!=='string' || !/^[A-Za-z0-9_-]{1,140}$/.test(itemId)) throw new Error('Некоректна назва кадру.');
    if (typeof dataUrl!=='string' || dataUrl.length>4*1024*1024) throw new Error('Некоректне зображення.');
    const match=dataUrl.match(/^data:image\/webp;base64,([A-Za-z0-9+/=]+)$/);
    if (!match) throw new Error('Знімок має бути у форматі WebP.');
    const image=Buffer.from(match[1],'base64');
    if (image.length<64 || image.length>1536*1024 || image.subarray(0,4).toString('ascii')!=='RIFF'
        || image.subarray(8,12).toString('ascii')!=='WEBP') throw new Error('Некоректний WebP кадр.');
    if (typeof itemJson!=='string' || Buffer.byteLength(itemJson)>65536) throw new Error('Некоректний запис manifest.');
    const item=JSON.parse(itemJson);
    if (!item || typeof item.id!=='string' || !item.id || item.id.length>100 || state.ids.has(item.id)
        || item.image!==`images/${itemId}.webp`) throw new Error('Некоректний або повторний варіант.');
    const imagePath=path.join(directory,item.image), manifestPath=path.join(directory,'manifest.json');
    if (fs.existsSync(imagePath)) throw new Error('Кадр уже існує.');
    const record=Buffer.from(`${state.ids.size?',':''}\n${JSON.stringify(item)}`);
    let fd;
    try {
        fd=fs.openSync(manifestPath,'r+');
        writeAtomically(imagePath,image);
        writeFully(fd,Buffer.concat([record,manifestTail]),state.position);
        fs.ftruncateSync(fd,state.position+record.length+manifestTail.length);
    } catch (error) {
        try {
            if (fd!==undefined) {
                writeFully(fd,manifestTail,state.position);
                fs.ftruncateSync(fd,state.position+manifestTail.length);
            }
        } finally { if (fs.existsSync(imagePath)) fs.unlinkSync(imagePath); }
        throw error;
    } finally { if (fd!==undefined) fs.closeSync(fd); }
    state.position+=record.length;
    state.ids.add(item.id);
    return true;
});
