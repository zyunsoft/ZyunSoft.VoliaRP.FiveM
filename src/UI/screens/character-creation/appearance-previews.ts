import photographedPreviews from '../../images/appearance/index.json';

export interface AppearancePreview {
	src: string;
	crop?: { x: number; y: number; width: number; height: number; atlasWidth: number; atlasHeight: number };
}

export interface AppearancePreviewFrame {
	src: string;
	frameStyle: string;
	imageStyle: string;
}

// Реєструйте фото за статтю, каталогом і сталим кодом варіанта (наприклад gta:base:3).
// Для фото достатньо { src }; для спрайта також потрібні межі обрізання в пікселях і розміри атласу.
// Ці визначення спільні для вибраного елемента керування та карток у модальному вікні.
const photographedImages = import.meta.glob('../../images/appearance/**/*.webp', {
	eager: true,
	query: '?url',
	import: 'default',
}) as Record<string, string>;

export const appearancePreviews: Record<1 | 2, Record<string, Record<string, AppearancePreview>>> = { 1: {}, 2: {} };

for (const gender of [1, 2] as const) {
	for (const [catalog, variants] of Object.entries(photographedPreviews[String(gender) as '1' | '2'])) {
		appearancePreviews[gender][catalog] = {};
		for (const [code, file] of Object.entries(variants)) {
			const src = photographedImages[`../../images/appearance/${file}`];
			if (src !== undefined) appearancePreviews[gender][catalog][code] = { src };
		}
	}
}

export function getAppearancePreview(gender: 1 | 2, catalog: string, value: string): AppearancePreviewFrame | null {
	const preview = appearancePreviews[gender][catalog]?.[value];
	if (preview === undefined) return null;
	const crop = preview.crop;
	if (crop === undefined) {
		return { src: preview.src, frameStyle: 'width: 100%; height: 100%;', imageStyle: 'width: 100%; height: 100%; object-fit: contain;' };
	}
	return {
		src: preview.src,
		frameStyle: `width: ${Math.min(1, crop.width / crop.height) * 100}%; aspect-ratio: ${crop.width} / ${crop.height};`,
		imageStyle: `width: ${(crop.atlasWidth / crop.width) * 100}%; left: ${(-crop.x / crop.width) * 100}%; top: ${(-crop.y / crop.height) * 100}%;`,
	};
}
