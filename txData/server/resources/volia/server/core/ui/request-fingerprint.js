const { createHash } = require('node:crypto');

// Store immutable, compact identities rather than retaining feature payloads
// (capture images can be megabytes and handlers may consume/mutate their input).
global.exports('fingerprintUiRequest', (encoded) => {
	if (typeof encoded !== 'string' || Buffer.byteLength(encoded) > 4 * 1024 * 1024 + 16384) throw new Error('Запит завеликий');
	const canonical = (value, depth = 0) => {
		if (depth > 32) throw new Error('Перевищено граничну глибину вкладеності запиту');
		if (value === null || typeof value !== 'object') return JSON.stringify(value);
		if (Array.isArray(value)) return `[${value.map((item) => canonical(item, depth + 1)).join(',')}]`;
		return `{${Object.keys(value)
			.sort()
			.map((key) => `${JSON.stringify(key)}:${canonical(value[key], depth + 1)}`)
			.join(',')}}`;
	};
	return createHash('sha256')
		.update(canonical(JSON.parse(encoded)))
		.digest('hex');
});
