export interface AppearancePreview {
	src: string;
	crop?: { x: number; y: number; width: number; height: number; atlasWidth: number; atlasHeight: number };
}

export interface AppearancePreviewFrame {
	src: string;
	frameStyle: string;
	imageStyle: string;
}

// Register photos by gender, catalog and stable option code (for example gta:base:3).
// A photo uses { src }; a sprite also supplies its pixel crop and atlas dimensions.
// Both renderers use these same definitions: the selected control and the modal cards.
export const appearancePreviews: Record<1 | 2, Record<string, Record<string, AppearancePreview>>> = { 1: {}, 2: {} };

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
