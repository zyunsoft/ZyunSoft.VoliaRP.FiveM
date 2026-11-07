const assert = require('node:assert/strict');
const fs = require('node:fs');
const { stripTypeScriptTypes } = require('node:module');
const compile = (code) => stripTypeScriptTypes(code, { mode: 'transform' });
const helper = fs.readFileSync('src/UI/core/camera-controls.ts', 'utf8').replace(/^export /gm, '');
const CameraControls = new Function(compile(helper) + ';return CameraControls;')();
const source = fs.readFileSync('src/UI/screens/photo-studio/photo-studio.ts', 'utf8');
const controllerCode = source.slice(source.indexOf('class PhotoStudioController'), source.indexOf('export const photoStudioModule'));
const requests = [];
const camera = { distance: 1.25, angle: 0, elevation: 0, fov: 35, height: 0 };
const options = [
	{ value: 'first', label: 'Перший' },
	{ value: 'second', label: 'Другий' },
];
let failSubject = false;
let finishCapture;
const postNui = async (endpoint, data) => {
	requests.push({ endpoint, data });
	if (endpoint === 'photo-studio-subject')
		return failSubject
			? { ok: false, error: 'Помилка моделі' }
			: { ok: true, options, code: data.code ?? 'first', camera, textureMaximum: 3 };
	if (endpoint === 'photo-studio-camera') return { ok: true, camera: { ...camera, ...data } };
	if (endpoint === 'photo-studio-capture')
		return new Promise((resolve) => {
			finishCapture = resolve;
		});
	return { ok: true, camera };
};
const Controller = new Function('CameraControls', 'postNui', 'scenarioCatalog', compile(controllerCode) + ';return PhotoStudioController;')(
	CameraControls,
	postNui,
	JSON.parse(fs.readFileSync('txData/server/resources/volia/shared/player/photo-studio-scenarios.json', 'utf8')),
);
global.requestAnimationFrame = (callback) => {
	callback(0);
	return 1;
};
global.cancelAnimationFrame = () => {};
global.HTMLElement = class {};
(async () => {
	let cameraWrites = 0;
	const notifications = [];
	const feedback = {
		error: (message) => notifications.push(['error', message]),
		success: (message) => notifications.push(['success', message]),
	};
	const controller = new Proxy(new Controller({ post: postNui }, feedback), {
		set(target, key, value, receiver) {
			if (key === 'camera') cameraWrites++;
			return Reflect.set(target, key, value, receiver);
		},
	});
	await controller.initialize();
	assert.equal(controller.gender, 1, 'The initial preview must use the male character');
	assert.equal(controller.selectedDefinitionId, 'hair');
	assert.deepEqual(controller.scenarioDefinitions.find((item) => item.id === 'chestHair').genderOptions, [1]);
	assert.equal(
		controller.scenarioDefinitions.find((item) => item.id === 'beard').genderOptions.includes(2),
		false,
		'Beard scenarios must be restricted to male characters',
	);
	assert.equal(requests[0].data.noBlink, true, 'Eye blinking must be disabled by default for captures');
	assert.equal(controller.noBlink, true, 'Eye blinking must remain disabled for all captures');
	assert.equal(source.includes('setNoBlink'), false, 'The interface must not expose a blinking toggle');
	assert(controller.ready);
	const beforeCameraMotion = cameraWrites;
	controller.zoom({ deltaY: 100, preventDefault() {} });
	await new Promise((resolve) => setImmediate(resolve));
	assert(cameraWrites > beforeCameraMotion, 'Camera callbacks must update the reactive controller used by the UI');
	assert.equal(controller.navigate({ target: null }, 'pan-up'), true);
	await controller.flushCamera();
	assert.equal(controller.camera.height, 0.1, 'W/S camera movement must shift the frame vertically');
	assert.equal(requests.at(-1).data.height, 0.1);
	assert.equal(controller.navigate({ target: null }, 'pan-down'), true);
	await controller.flushCamera();
	assert.equal(controller.camera.height, 0);
	controller.resetCamera();
	await controller.step(1);
	assert.equal(controller.code, 'second');
	assert.equal(requests.at(-1).data.preserveCamera, true);
	await controller.chooseScenario('beard');
	assert.equal(controller.subject, 'beard');
	assert.equal(controller.gender, 1);
	await controller.chooseGender(2);
	assert.equal(controller.gender, 1, 'A scenario must reject unsupported genders');
	await controller.chooseScenario('chestHair');
	assert.equal(controller.subject, 'chestHair');
	await controller.chooseGender(2);
	assert.equal(controller.gender, 1, 'Chest hair must remain male-only');
	await controller.chooseScenario('eyebrows');
	await controller.chooseGender(2);
	assert.equal(controller.gender, 2, 'A character scenario must allow its supported gender');
	assert.equal(controller.noBlink, true);
	await controller.chooseScenario('hair');
	controller.queueCameraValue('fov', '55');
	const capture = controller.capture();
	await new Promise((resolve) => setTimeout(resolve, 200));
	assert.equal(requests.at(-2).endpoint, 'photo-studio-camera');
	assert.equal(requests.at(-1).endpoint, 'photo-studio-capture');
	assert.equal(requests.at(-1).data.noBlink, true, 'Capture metadata must contain the selected blinking mode');
	assert(controller.capturing, 'The controls must stay hidden until the screenshot response arrives');
	const beforeDuplicate = requests.length;
	await controller.capture();
	assert.equal(requests.length, beforeDuplicate, 'Repeated Enter must not start another capture');
	finishCapture({ ok: true, path: 'captures/test.webp' });
	await capture;
	assert.equal(controller.capturing, false);
	assert.equal(controller.lastPath, 'captures/test.webp');
	failSubject = true;
	await controller.chooseScenario('eyebrows');
	assert.equal(controller.ready, false, 'A failed scene must not remain eligible for capture');
	assert.equal(controller.options.length, 0);
	const beforeFailedCapture = requests.length;
	await controller.capture();
	assert.equal(requests.length, beforeFailedCapture);
	failSubject = false;
	await controller.chooseScenario('hair');
	const capturedCodes = [];
	controller.capture = async (scenarioId) => {
		assert.equal(scenarioId, 'hair_female');
		capturedCodes.push(controller.code);
		return true;
	};
	await controller.addScenario();
	assert.equal(controller.ready, true, 'The chosen scenario must be ready before it is queued');
	assert.equal(controller.batchScenarios.length, 1, 'The chosen scenario must enter the capture queue');
	await controller.captureBatch();
	assert.deepEqual(capturedCodes, ['first', 'second'], 'Batch capture must include the first and final catalog variants in order');
	assert.equal(controller.batchProgress, 2);
	assert.equal(controller.batchTotal, 2);
	const feedbackBeforeFailure = notifications.length;
	failSubject = true;
	await controller.captureBatch();
	assert.equal(controller.batchRunning, false);
	assert.equal(
		notifications.length,
		feedbackBeforeFailure,
		'An already reported NUI rejection must neither repeat the toast nor announce batch success',
	);
	failSubject = false;
	const malformed = new Controller({ post: async () => ({ ok: true }) }, feedback);
	const beforeMalformed = notifications.length;
	assert.equal(await malformed.refresh(), false);
	assert.equal(notifications.length, beforeMalformed + 1);
	malformed.ready = true;
	malformed.subject = 'hair';
	malformed.code = 'first';
	assert.equal(await malformed.capture(), false);
	assert.equal(notifications.length, beforeMalformed + 2);
	assert.equal(notifications.at(-1)[0], 'error', 'A missing saved path must not be announced as success');
	malformed.batchRunning = true;
	const guardedFeedback = notifications.length;
	assert.equal(await malformed.capture(), false, 'Enter cannot add a manual screenshot while a batch is running');
	assert.equal(notifications.length, guardedFeedback);
	await malformed.close();
	assert.equal(malformed.batchStopRequested, true, 'Escape requests a graceful stop without leaving an unfinished capture');
	malformed.destroy();
	await controller.close();
	assert.equal(requests.at(-1).endpoint, 'photo-studio-close');
	controller.destroy();
	console.log(
		'PASS: photo studio scene selection, camera flush before capture, hidden controls, duplicate capture rejection, failure recovery, and exit',
	);
})().catch((error) => {
	console.error(error);
	process.exitCode = 1;
});
